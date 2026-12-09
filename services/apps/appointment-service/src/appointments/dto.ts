import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsDateString,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Max,
  Min,
} from 'class-validator';
import {
  BookingChannel,
  SelectionMode,
  AppointmentStatus,
} from '../../../../generated/appointment-client';
export class SlotQueryDto {
  @IsUUID() serviceId!: string;
  @IsEnum(SelectionMode) selectionMode!: SelectionMode;
  @IsOptional() @IsUUID() doctorId?: string;
  @IsOptional() @IsUUID() requestedDoctorId?: string;
  @IsOptional() @IsString() @Length(1, 50) rankCode?: string;
  @IsOptional() @IsString() @Length(1, 50) requestedRankCode?: string;
  @IsDateString() from!: string;
  @IsDateString() to!: string;
  @IsOptional() @IsInt() @Min(1) @Max(100) @Type(() => Number) limit?: number;
}
export class CreateHoldDto {
  @IsOptional() @IsUUID() patientId?: string;
  @IsUUID() serviceId!: string;
  @IsEnum(SelectionMode) selectionMode!: SelectionMode;
  @IsOptional() @IsUUID() requestedDoctorId?: string;
  @IsOptional() @IsString() @Length(1, 50) requestedRankCode?: string;
  @IsDateString() startAt!: string;
  @IsDateString() endAt!: string;
}
export class CreateAppointmentDto {
  @IsUUID() holdId!: string;
  @IsEnum(BookingChannel) channel!: BookingChannel;
  @IsOptional() @IsString() @Length(0, 2000) reasonForVisit?: string;
  @IsOptional() @IsBoolean() pretermResearchConsent?: boolean;
}
export class ReasonVersionDto {
  @IsString() @Length(3, 500) reason!: string;
  @IsOptional() @IsString() @Length(1, 50) reasonCode?: string;
  @IsInt() @Min(1) expectedVersion!: number;
}
export class RescheduleDto extends ReasonVersionDto {
  @IsUUID() newHoldId!: string;
}
export class ReassignDto extends ReasonVersionDto {
  @IsUUID() doctorId!: string;
  @IsString() @Length(1, 500) confirmationEvidence!: string;
}
export class AppointmentListDto {
  @IsOptional() @IsUUID() patientId?: string;
  @IsOptional() @IsUUID() doctorId?: string;
  @IsOptional() @IsUUID() roomId?: string;
  @IsOptional() @IsString() @Length(1, 50) roomCode?: string;
  @IsOptional() @IsEnum(AppointmentStatus) status?: string;
  @IsOptional() @IsDateString() from?: string;
  @IsDateString() @IsOptional() to?: string;
  @IsOptional() @IsInt() @Min(1) @Max(100) @Type(() => Number) limit?: number;
  @IsOptional() @IsUUID() cursor?: string;
  @IsOptional() @IsString() appointmentCode?: string;
  @IsOptional() @IsString() code?: string;
}
export class PatientHistoryDto {
  @IsUUID() patientId!: string;
  @IsUUID() contextAppointmentId!: string;
  @IsOptional() @IsUUID() cursor?: string;
  @IsOptional() @IsInt() @Min(1) @Max(100) @Type(() => Number) limit?: number;
}
export class DoctorOccupancyDto {
  @IsDateString() from!: string;
  @IsDateString() to!: string;
}
