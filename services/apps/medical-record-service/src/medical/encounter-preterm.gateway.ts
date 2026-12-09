import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { GrpcClientFactory } from '@platform';
import { randomUUID } from 'node:crypto';

@Injectable()
export class EncounterPretermGateway {
  constructor(
    private readonly config: ConfigService,
    private readonly grpc: GrpcClientFactory,
  ) {}
  async serviceForEncounter(appointmentId: string, encounterId: string) {
    try {
      const context = { requestId: randomUUID() };
      const appointments = this.grpc.client({
        key: 'appointment',
        target:
          this.config.get<string>('APPOINTMENT_GRPC_TARGET') ??
          'appointment-service:6008',
        proto: 'appointment/v1/appointment_internal.proto',
        package: 'maternal.appointment.v1',
        service: 'AppointmentInternalService',
      });
      const result = await this.grpc.unary<any, any>(
        appointments,
        'getAppointment',
        { context, appointmentId },
        this.grpc.metadata(
          'appointment-service',
          ['appointment:internal:read'],
          context,
        ),
      );
      const appointment = result.appointment;
      if (!appointment?.serviceId || appointment.encounterId !== encounterId)
        throw new Error('ENCOUNTER_APPOINTMENT_MISMATCH');
      if (appointment.hasPretermResearchConsent !== true)
        return { serviceId: appointment.serviceId as string, enabled: false };
      const catalog = this.grpc.client({
        key: 'catalog',
        target:
          this.config.get<string>('CATALOG_GRPC_TARGET') ??
          'service-catalog-service:6007',
        proto: 'catalog/v1/catalog_internal.proto',
        package: 'maternal.catalog.v1',
        service: 'CatalogInternalService',
      });
      const capability = await this.grpc.unary<any, any>(
        catalog,
        'getServiceCapabilities',
        { context, serviceId: appointment.serviceId },
        this.grpc.metadata(
          'service-catalog-service',
          ['catalog:resolve'],
          context,
        ),
      );
      return {
        serviceId: appointment.serviceId as string,
        enabled:
          capability.serviceId === appointment.serviceId &&
          capability.pretermPredictionEnabled === true,
      };
    } catch {
      throw new ServiceUnavailableException(
        'Chưa xác định được chức năng của dịch vụ khám. Vui lòng thử lại.',
      );
    }
  }
}
