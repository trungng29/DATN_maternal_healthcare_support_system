import { Controller, UseGuards } from '@nestjs/common';
import { GrpcMethod } from '@nestjs/microservices';
import { ProfileImageStorage, ServiceCallers, ServiceJwtGuard, ServiceScopes } from '@platform';
import { PatientsService } from '../patients/patients.service';

@Controller()
@UseGuards(ServiceJwtGuard)
export class PatientGrpcController {
  constructor(
    private readonly patients: PatientsService,
    private readonly images: ProfileImageStorage,
  ) {}

  @GrpcMethod('PatientInternalService', 'ResolveNotificationAccount')
  @ServiceCallers('notification-service')
  @ServiceScopes('patient:notification-account:read')
  async resolveNotificationAccount(request: { patientId?: string }) {
    const patient = await this.patients.notificationAccount(request.patientId ?? '');
    return { found: Boolean(patient?.authAccountId), accountId: patient?.authAccountId ?? '', patientName: patient?.fullName ?? '', dateOfBirth: patient?.dateOfBirth?.toISOString().slice(0, 10) ?? '', address: patient?.address ?? '' };
  }

  @GrpcMethod('PatientInternalService', 'GetPatientEligibility')
  @ServiceCallers(
    'appointment-service',
    'consultation-service',
    'queue-service',
    'medical-record-service',
    'prescription-service',
    'treatment-plan-service',
    'document-service',
    'billing-service',
  )
  @ServiceScopes('patient:eligibility:read')
  async getPatientEligibility(request: any) {
    let patientId = request?.patientId ?? request?.patient_id;
    const actorAccountId =
      request?.context?.actorAccountId ?? request?.context?.actor_account_id;
    if (!patientId && actorAccountId) {
      const p = await this.patients.getPatientByAuthAccountId(actorAccountId);
      if (p) patientId = p.id;
    }
    if (!patientId) {
      return {
        patientId: '',
        active: false,
        profileComplete: false,
        profileVersion: 0,
        callerOwnsPatient: false,
        eligibleForBooking: false,
      };
    }
    const res = await this.patients.getEligibility(patientId, actorAccountId);
    return {
      patientId: res.patientId,
      active: res.active,
      profileComplete: res.profileComplete,
      profileVersion: res.profileVersion,
      callerOwnsPatient: res.callerOwnsPatient,
      eligibleForBooking:
        res.eligibleForBooking ?? (res.active && res.profileComplete),
    };
  }

  @GrpcMethod('PatientInternalService', 'GetPatientIdentity')
  @ServiceCallers(
    'receptionist-service',
    'medical-record-service',
    'appointment-service',
    'document-service',
  )
  @ServiceScopes('patient:identity:read')
  async getPatientIdentity(request: { patientId: string; purpose?: string }) {
    return {
      patient: await this.patients.getInternalIdentity(
        request.patientId,
        request.purpose ?? 'CLINICAL',
      ),
    };
  }

  @GrpcMethod('PatientInternalService', 'ReadPatientAvatar')
  @ServiceCallers('appointment-service')
  @ServiceScopes('patient:avatar:read')
  async readPatientAvatar(request: { patientId: string }) {
    const ownerId = await this.patients.getAvatarOwnerId(request.patientId);
    if (!ownerId) return {};
    const content = await this.images.read(this.images.fixedKey('patients', ownerId));
    return content ? { content } : {};
  }

  @GrpcMethod('PatientInternalService', 'SearchPatients')
  @ServiceCallers('receptionist-service')
  @ServiceScopes('patient:search')
  searchPatients(request: {
    normalizedPhone?: string;
    page?: { pageSize?: number; pageToken?: string };
  }) {
    return this.patients.searchInternal(
      request.normalizedPhone,
      request.page?.pageSize,
      request.page?.pageToken,
    );
  }
}
