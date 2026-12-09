import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import { PretermModelClient, type PublicAuthContext } from '@platform';
import { MedicalPrismaService } from '../database/prisma.service';
import { MedicalDomainService } from './medical.service';
import { DoctorIdentityGateway } from './doctor-identity.gateway';
import { EncounterPretermGateway } from './encounter-preterm.gateway';
import { patientPretermReport } from './preterm-public-report';

@Injectable()
export class EncounterPretermService {
  constructor(
    private readonly db: MedicalPrismaService,
    private readonly medical: MedicalDomainService,
    private readonly identity: DoctorIdentityGateway,
    private readonly gateway: EncounterPretermGateway,
    private readonly model: PretermModelClient,
  ) {}

  async context(id: string, auth: PublicAuthContext) {
    if (!['DOCTOR', 'PATIENT'].includes(auth.role))
      throw new ForbiddenException('CLINICAL_PRETERM_ACCESS_REQUIRED');
    await this.medical.assertReadAccess(id, auth);
    const encounter = await this.medical.get(id);
    const assessment = await this.db.encounterPretermAssessment.findFirst({
      where: { encounterId: id },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    });
    if (auth.role === 'PATIENT') {
      return {
        data: {
          assessment: assessment
            ? {
                id: assessment.id,
                createdAt: assessment.createdAt,
                report: patientPretermReport(assessment.patientReport),
              }
            : null,
        },
      };
    }
    const service = await this.gateway.serviceForEncounter(
      encounter.appointmentId,
      id,
    );
    return {
      data: {
        enabled: service.enabled,
        encounterVersion: encounter.version,
        assessment: assessment ? this.doctorView(assessment) : null,
      },
    };
  }

  async predict(id: string, auth: PublicAuthContext, body: any) {
    if (auth.role !== 'DOCTOR') throw new ForbiddenException('DOCTOR_REQUIRED');
    await this.medical.assertDoctorAssigned(id, auth.userId);
    const encounter = await this.medical.get(id);
    if (encounter.state !== 'IN_PROGRESS')
      throw new ConflictException('Chỉ đánh giá trong ca khám đang thực hiện.');
    if (
      !Number.isInteger(body?.expectedVersion) ||
      body.expectedVersion !== encounter.version
    )
      throw new ConflictException(
        'Bệnh án đã thay đổi. Vui lòng tải lại ca khám.',
      );
    if (
      typeof body.modelSha256 !== 'string' ||
      !/^[a-f0-9]{64}$/.test(body.modelSha256) ||
      !body.features ||
      Array.isArray(body.features) ||
      typeof body.features !== 'object' ||
      Object.values(body.features).some(
        (value) =>
          value !== null &&
          (typeof value !== 'number' || !Number.isFinite(value)),
      )
    )
      throw new BadRequestException('Thông tin đầu vào dự đoán không hợp lệ.');
    const service = await this.gateway.serviceForEncounter(
      encounter.appointmentId,
      id,
    );
    if (!service.enabled)
      throw new ForbiddenException(
        'Ca khám cần dịch vụ có bật dự đoán sinh non và sự đồng ý của thai phụ khi đặt lịch.',
      );
    const doctorId = await this.identity.resolve(auth.userId);
    const response: any = await this.model.predict({
      modelSha256: body.modelSha256,
      features: body.features,
    });
    const prediction = response.data;
    if (
      !prediction?.report ||
      typeof prediction.score !== 'number' ||
      !Number.isFinite(prediction.score) ||
      prediction.score < 0 ||
      prediction.score > 1 ||
      prediction.modelSha256 !== body.modelSha256 ||
      !Array.isArray(prediction.report.fields)
    )
      throw new ServiceUnavailableException(
        'Kết quả đánh giá không hợp lệ. Vui lòng thử lại.',
      );
    const publicReport = patientPretermReport(prediction.report);
    const assessment = await this.db.$transaction(async (tx) => {
      const updated = await tx.clinicalEncounter.updateMany({
        where: {
          id,
          version: body.expectedVersion,
          state: 'IN_PROGRESS',
          assignments: { some: { staffId: doctorId, status: 'ACTIVE' } },
        },
        data: { version: { increment: 1 } },
      });
      if (!updated.count)
        throw new ConflictException(
          'Ca khám đã thay đổi hoặc kết thúc. Vui lòng tải lại trước khi đánh giá.',
        );
      return tx.encounterPretermAssessment.create({
        data: {
          encounterId: id,
          doctorId,
          serviceId: service.serviceId,
          inputValues: body.features,
          prediction,
          patientReport: publicReport,
        },
      });
    });
    return {
      data: {
        assessment: this.doctorView(assessment),
        encounterVersion: body.expectedVersion + 1,
      },
    };
  }

  private doctorView(row: any) {
    return {
      id: row.id,
      createdAt: row.createdAt,
      inputValues: row.inputValues,
      prediction: row.prediction,
    };
  }
}
