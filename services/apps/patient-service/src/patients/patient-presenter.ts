import type { EmergencyContact, Patient } from '@prisma/patient-client';
import { NationalIdCryptoService } from '../security/national-id-crypto.service';
type PatientWithContacts = Patient & { emergencyContacts: EmergencyContact[] };

export const presentContact = (contact: EmergencyContact) => ({
  id: contact.id,
  fullName: contact.fullName,
  relationship: contact.relationship,
  phoneNumber: contact.phoneNumber,
  isPrimary: contact.isPrimary,
  priority: contact.priority,
});

export const presentPatient = (
  patient: PatientWithContacts,
  crypto: NationalIdCryptoService,
) => ({
  id: patient.id,
  authAccountId: patient.authAccountId,
  fullName: patient.fullName,
  dateOfBirth: patient.dateOfBirth.toISOString().slice(0, 10),
  phoneNumber: patient.phoneNumber,
  nationalIdMasked: crypto.maskCiphertext(patient.nationalIdCiphertext),
  nationalId: patient.nationalIdCiphertext
    ? crypto.decrypt(patient.nationalIdCiphertext)
    : null,
  address: patient.address,
  profileStatus: 'COMPLETE' as const,
  version: patient.version,
  emergencyContacts: [...patient.emergencyContacts]
    .sort(
      (left, right) =>
        left.priority - right.priority ||
        left.createdAt.getTime() - right.createdAt.getTime() ||
        left.id.localeCompare(right.id),
    )
    .map(presentContact),
});

type PatientSummary = Pick<
  Patient,
  'id' | 'authAccountId' | 'fullName' | 'phoneNumber' | 'nationalIdCiphertext'
>;

export const presentPatientSummary = (
  patient: PatientSummary,
  crypto: NationalIdCryptoService,
) => ({
  id: patient.id,
  authAccountId: patient.authAccountId,
  fullName: patient.fullName,
  phoneNumberMasked:
    '*'.repeat(Math.max(0, patient.phoneNumber.length - 4)) +
    patient.phoneNumber.slice(-4),
  nationalIdMasked: crypto.maskCiphertext(patient.nationalIdCiphertext),
});

export const presentSearchPatient = (
  patient: PatientSummary & Pick<Patient, 'dateOfBirth'>,
  crypto: NationalIdCryptoService,
) => ({
  ...presentPatientSummary(patient, crypto),
  dateOfBirth: patient.dateOfBirth.toISOString().slice(0, 10),
  phoneNumber: patient.phoneNumber,
  nationalId: patient.nationalIdCiphertext
    ? crypto.decrypt(patient.nationalIdCiphertext)
    : null,
});
