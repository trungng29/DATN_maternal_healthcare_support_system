export function presentAppointment(x: any) {
  const roomCode = x.roomCode ?? null;
  const roomName = x.roomNameSnapshot ?? x.roomName ?? null;
  const roomId = x.roomId ?? null;
  return {
    id: x.id,
    appointmentCode: x.appointmentCode,
    patientId: x.patientId,
    reasonForVisit: x.reasonForVisit ?? null,
    pretermResearchConsentAt: x.pretermResearchConsentAt ?? null,
    serviceId: x.serviceId,
    channel: x.channel,
    selectionMode: x.selectionMode,
    requestedDoctorId: x.requestedDoctorId,
    requestedRankCode: x.requestedRankCode,
    assignedDoctorId: x.assignedDoctorId,
    assignedRankCode: x.assignedRankCode,
    specialtyId: x.specialtyId,
    roomId,
    roomCode,
    roomName,
    room: roomCode ? { id: roomId, code: roomCode, name: roomName } : null,
    availabilityVersion: Number(x.availabilityVersion),
    startAt: x.startAt,
    endAt: x.endAt,
    status: x.status,
    pricing: {
      serviceName: x.serviceNameSnapshot,
      serviceVersion: x.serviceVersion,
      basePriceId: x.basePriceId,
      baseAmountMinor: Number(x.baseAmountMinor),
      rankSurchargePriceId: x.rankSurchargePriceId,
      rankSurchargeAmountMinor: Number(x.rankSurchargeAmountMinor),
      estimatedTotalMinor: Number(x.estimatedTotalMinor),
      currency: x.currency,
    },
    queueEstimateMinutes: x.queueEstimateMinutes,
    receptionCaseId: x.receptionCaseId,
    encounterId: x.encounterId,
    checkedInAt: x.checkedInAt,
    clinicalStartedAt: x.clinicalStartedAt,
    completedAt: x.completedAt,
    cancellationReason: x.cancellationReason,
    rescheduleCount: x.rescheduleCount,
    version: x.version,
    createdAt: x.createdAt,
    updatedAt: x.updatedAt,
  };
}
export function presentHold(x: any) {
  const roomCode = x.roomCode ?? null;
  const roomName = x.roomName ?? null;
  const roomId = x.roomId ?? null;
  return {
    id: x.id,
    patientId: x.patientId,
    serviceId: x.serviceId,
    doctorId: x.doctorId,
    rankCode: x.rankCode,
    selectionMode: x.selectionMode,
    roomId,
    roomCode,
    roomName,
    room: roomCode ? { id: roomId, code: roomCode, name: roomName } : null,
    startAt: x.startAt,
    endAt: x.endAt,
    status: x.status,
    expiresAt: x.expiresAt,
    createdAt: x.createdAt,
  };
}
