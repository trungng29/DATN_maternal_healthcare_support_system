import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { GrpcClientFactory, timestampToDate, type PublicAuthContext } from '@platform';
import { randomUUID } from 'node:crypto';

type Timestamp = Parameters<typeof timestampToDate>[0];

interface ReportEncounter {
  appointmentId: string;
  patientId: string;
  primaryDoctorId: string;
  startedAt?: Timestamp;
  finalizedAt?: Timestamp;
}

interface ReportAppointment {
  appointmentId: string;
  appointmentCode: string;
  patientId: string;
  startAt?: Timestamp;
  roomCode?: string;
  roomName?: string;
}

interface ReportPatient {
  patientId: string;
  fullName: string;
  dateOfBirth?: Timestamp;
  phoneNumber?: string;
  nationalId?: string;
  address?: string;
  emergencyContact?: string;
}

const clinicDate = new Intl.DateTimeFormat('en-GB', {
  timeZone: 'Asia/Ho_Chi_Minh', day: '2-digit', month: '2-digit', year: 'numeric',
});
const clinicTime = new Intl.DateTimeFormat('en-GB', {
  timeZone: 'Asia/Ho_Chi_Minh', hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
});

@Injectable()
export class ReportHeaderService {
  constructor(
    private readonly config: ConfigService,
    private readonly grpc: GrpcClientFactory,
  ) {}

  async resolve(encounter: ReportEncounter, auth: PublicAuthContext) {
    const context = {
      requestId: randomUUID(), correlationId: randomUUID(),
      actorAccountId: auth.userId, actorRole: auth.role,
    };
    const appointmentClient = this.grpc.client({
      key: 'report-appointment',
      target: this.config.get<string>('APPOINTMENT_GRPC_TARGET') ?? 'appointment-service:6008',
      proto: 'appointment/v1/appointment_internal.proto',
      package: 'maternal.appointment.v1',
      service: 'AppointmentInternalService',
    });
    const patientClient = this.grpc.client({
      key: 'report-patient',
      target: this.config.get<string>('PATIENT_GRPC_TARGET') ?? 'patient-service:6004',
      proto: 'patient/v1/patient_internal.proto',
      package: 'maternal.patient.v1',
      service: 'PatientInternalService',
    });
    const doctorClient = this.grpc.client({
      key: 'report-doctor',
      target: this.config.get<string>('DOCTOR_GRPC_TARGET') ?? 'doctor-service:6005',
      proto: 'doctor/v1/doctor_internal.proto',
      package: 'maternal.doctor.v1',
      service: 'DoctorInternalService',
    });

    const [{ appointment }, { patient }, { doctor }] = await Promise.all([
      this.grpc.unary<unknown, { appointment?: ReportAppointment }>(
        appointmentClient, 'getAppointment', { context, appointmentId: encounter.appointmentId },
        this.grpc.metadata('appointment-service', ['appointment:internal:read'], context),
      ),
      this.grpc.unary<unknown, { patient?: ReportPatient }>(
        patientClient, 'getPatientIdentity', { context, patientId: encounter.patientId, purpose: 'CLINICAL' },
        this.grpc.metadata('patient-service', ['patient:identity:read'], context),
      ),
      this.grpc.unary<unknown, { doctor?: { doctorId: string; displayName: string } }>(
        doctorClient, 'getDoctorEligibility', { context, doctorId: encounter.primaryDoctorId },
        this.grpc.metadata('doctor-service', ['doctor:internal:read'], context),
      ),
    ]).catch(() => { throw new ServiceUnavailableException('REPORT_HEADER_UNAVAILABLE'); });

    const examinationAt = timestampToDate(encounter.startedAt) ?? timestampToDate(appointment?.startAt);
    if (
      !appointment?.appointmentCode?.trim() || appointment.appointmentId !== encounter.appointmentId ||
      appointment.patientId !== encounter.patientId ||
      !patient?.fullName?.trim() || patient.patientId !== encounter.patientId ||
      !doctor?.displayName?.trim() || doctor.doctorId !== encounter.primaryDoctorId ||
      !examinationAt || !Number.isFinite(examinationAt.getTime())
    ) throw new ServiceUnavailableException('REPORT_HEADER_UNAVAILABLE');

    return {
      appointmentCode: appointment.appointmentCode,
      roomCode: appointment.roomCode || undefined,
      roomName: appointment.roomName || undefined,
      examinationDate: clinicDate.format(examinationAt),
      examinationTime: clinicTime.format(examinationAt),
      patientName: patient.fullName,
      patientDob: timestampToDate(patient.dateOfBirth)?.toISOString().slice(0, 10),
      patientPhone: patient.phoneNumber || undefined,
      patientNationalId: patient.nationalId || undefined,
      patientAddress: patient.address || undefined,
      emergencyContact: patient.emergencyContact || undefined,
      doctorName: doctor.displayName,
      finalizedAt: timestampToDate(encounter.finalizedAt)?.toISOString(),
    };
  }
}
