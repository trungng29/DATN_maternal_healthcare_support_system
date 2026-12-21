import { ForbiddenException, INestApplication } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { Test } from '@nestjs/testing';
import { generateKeyPairSync } from 'node:crypto';
import jwt from 'jsonwebtoken';
import request from 'supertest';
import { EncounterPretermController } from './encounter-preterm.controller';
import { EncounterPretermService } from './encounter-preterm.service';
import { MedicalDomainService } from './medical.service';
import { patientPretermReport } from './preterm-public-report';

const id = '8a996f94-d950-41b0-91ab-46054c83d956';
const sha = 'a'.repeat(64);
const prediction = {
  score: 0.723456,
  threshold: 0.48,
  classification: 'ABOVE_THRESHOLD',
  modelSha256: sha,
  report: {
    score: 0.723456,
    explanationMethod: 'private ablation',
    groupEffects: [{ scoreWhenHidden: 0.55, delta: 0.17 }],
    referencePopulation: 'Training population',
    referenceMethod: 'Median and IQR',
    summary: {
      knownCount: 2,
      totalCount: 3,
      outlierCount: 1,
      aboveMedianCount: 1,
      qualityIssueCount: 1,
      score: 0.723456,
    },
    fields: [
      {
        key: 'mager',
        label: 'Tuổi mẹ',
        value: 42,
        displayValue: '42 tuổi',
        status: 'outlier',
        reference: { median: 30, iqr: 7, score: 0.723456 },
        comparisonNote: 'Trên trung vị',
        reviewHint: 'Đối chiếu tuổi mẹ',
        effect: { scoreWhenHidden: 0.6, delta: 0.123456 },
      },
      {
        key: 'rd',
        label: 'Tiền sử',
        value: 1,
        displayValue: 'Có',
        status: 'not_comparable',
        reference: null,
        effect: { scoreWhenHidden: 0.6 },
      },
      {
        key: 'bmi',
        label: 'BMI',
        value: null,
        displayValue: 'Chưa biết',
        status: 'missing',
      },
    ],
    qualityFindings: [
      {
        code: 'CHECK_AGE',
        featureKeys: ['mager'],
        message: 'Kiểm tra tuổi mẹ',
        score: 0.723456,
      },
    ],
    clinicalObservations: [
      {
        featureKeys: ['mager'],
        observation: 'Thông tin cần đối chiếu',
        review: 'Đối chiếu hồ sơ',
        sourceTitle: 'Nguồn',
        sourceUrl: 'https://example.org',
        classification: 'ABOVE_THRESHOLD',
      },
    ],
  },
};

describe('patient preterm response contract', () => {
  it('allowlists all nested levels while preserving real binary input values', () => {
    const result = patientPretermReport(prediction.report);
    expect(result.fields[1].value).toBe(1);
    expect(result.fields[0].reference?.median).toBe(30);
    expect(result.summary.outlierCount).toBe(1);
    const keys = (value: any): string[] =>
      value && typeof value === 'object'
        ? Object.entries(value).flatMap(([key, entry]) => [key, ...keys(entry)])
        : [];
    for (const forbidden of [
      'score',
      'threshold',
      'classification',
      'effect',
      'groupEffects',
      'scoreWhenHidden',
      'delta',
      'explanationMethod',
      'prediction',
    ])
      expect(keys(result)).not.toContain(forbidden);
    expect(JSON.stringify(result)).not.toContain('0.723456');
  });
  it('handles missing and malformed historical report values without forwarding arbitrary JSON', () => {
    expect(patientPretermReport(null).fields).toEqual([]);
    expect(
      patientPretermReport({
        fields: [
          {
            value: Infinity,
            status: 'ABOVE_THRESHOLD',
            reference: { median: NaN },
            extra: 'secret',
          },
        ],
      }).fields[0],
    ).toMatchObject({
      value: null,
      status: 'not_comparable',
      reference: { median: null },
    });
  });
});

describe('encounter preterm HTTP access, persistence and privacy', () => {
  let app: INestApplication;
  let privateKey: string;
  let saved: any;
  let encounter: any;
  let assigned: boolean;
  let enabled: boolean;
  const identity = { resolve: jest.fn(), patientForAccount: jest.fn() };
  const model = { predict: jest.fn() };
  const gateway = { serviceForEncounter: jest.fn() };
  const tx = {
    clinicalEncounter: { updateMany: jest.fn() },
    encounterPretermAssessment: { create: jest.fn() },
  };
  const db = {
    clinicalEncounter: { findUnique: jest.fn(), findFirst: jest.fn().mockResolvedValue(null) },
    encounterAssignment: { findFirst: jest.fn() },
    encounterPretermAssessment: { findFirst: jest.fn() },
    $transaction: jest.fn(),
  };
  function token(
    role: string,
    userId = role === 'PATIENT' ? 'owner' : 'doctor-account',
  ) {
    return jwt.sign({ sub: userId, role }, privateKey, {
      algorithm: 'RS256',
      issuer: 'preterm-test',
      audience: 'preterm-test',
      expiresIn: '1h',
    });
  }
  const path = `/encounters/${id}/preterm-assessment`;
  const body = {
    expectedVersion: 4,
    modelSha256: sha,
    features: { mager: 42, rd: 1, bmi: null },
  };
  beforeAll(async () => {
    const keys = generateKeyPairSync('rsa', {
      modulusLength: 2048,
      publicKeyEncoding: { type: 'spki', format: 'pem' },
      privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
    });
    privateKey = keys.privateKey;
    const medical = new MedicalDomainService(db as any, identity as any);
    const service = new EncounterPretermService(
      db as any,
      medical,
      identity as any,
      gateway as any,
      model as any,
    );
    const module = await Test.createTestingModule({
      imports: [
        ConfigModule.forRoot({
          isGlobal: true,
          ignoreEnvFile: true,
          ignoreEnvVars: true,
          load: [
            () => ({
              AUTH_JWT_PUBLIC_KEY: keys.publicKey,
              AUTH_JWT_ISSUER: 'preterm-test',
              AUTH_JWT_AUDIENCE: 'preterm-test',
            }),
          ],
        }),
      ],
      controllers: [EncounterPretermController],
      providers: [{ provide: EncounterPretermService, useValue: service }],
    }).compile();
    app = module.createNestApplication();
    await app.init();
  });
  afterAll(async () => {
    await app?.close();
  });
  beforeEach(() => {
    jest.clearAllMocks();
    assigned = true;
    enabled = true;
    encounter = {
      id,
      appointmentId: 'appointment-1',
      patientId: 'patient-1',
      state: 'IN_PROGRESS',
      version: 4,
    };
    saved = {
      id: 'saved-1',
      createdAt: new Date(),
      inputValues: body.features,
      prediction,
      patientReport: { ...prediction.report, score: prediction.score },
    };
    identity.resolve.mockResolvedValue('doctor-1');
    identity.patientForAccount.mockImplementation(async (account) =>
      account === 'owner' ? 'patient-1' : 'other-patient',
    );
    db.clinicalEncounter.findUnique.mockImplementation(async () => encounter);
    db.encounterAssignment.findFirst.mockImplementation(async () =>
      assigned ? { staffId: 'doctor-1' } : null,
    );
    db.encounterPretermAssessment.findFirst.mockImplementation(
      async () => saved,
    );
    gateway.serviceForEncounter.mockImplementation(async () => ({
      enabled,
      serviceId: 'service-1',
    }));
    model.predict.mockResolvedValue({ data: prediction });
    tx.clinicalEncounter.updateMany.mockResolvedValue({ count: 1 });
    tx.encounterPretermAssessment.create.mockImplementation(
      async ({ data }) => ({
        ...data,
        id: 'new-assessment',
        createdAt: new Date(),
      }),
    );
    db.$transaction.mockImplementation(async (operation) => operation(tx));
  });
  it('requires a valid JWT for reading and writing', async () => {
    await request(app.getHttpServer()).get(path).expect(401);
    await request(app.getHttpServer()).post(path).send(body).expect(401);
    expect(model.predict).not.toHaveBeenCalled();
  });
  it('returns a sanitized report for the owner and never contacts catalog or model', async () => {
    const res = await request(app.getHttpServer())
      .get(path)
      .set('Authorization', `Bearer ${token('PATIENT')}`)
      .expect(200);
    expect(res.headers['cache-control']).toBe('no-store');
    expect(res.body.data.assessment.report.fields[0].value).toBe(42);
    expect(res.body.data.assessment.report.fields[1].value).toBe(1);
    expect(res.body.data.assessment.prediction).toBeUndefined();
    expect(JSON.stringify(res.body)).not.toContain('0.723456');
    expect(JSON.stringify(res.body)).not.toMatch(
      /score|threshold|classification|effect|delta/i,
    );
    expect(gateway.serviceForEncounter).not.toHaveBeenCalled();
    expect(model.predict).not.toHaveBeenCalled();
  });
  it('returns no report before an assessment is saved', async () => {
    saved = null;
    const res = await request(app.getHttpServer())
      .get(path)
      .set('Authorization', `Bearer ${token('PATIENT')}`)
      .expect(200);
    expect(res.body).toEqual({ data: { assessment: null } });
  });
  it('denies another patient before reading the saved private result', async () => {
    await request(app.getHttpServer())
      .get(path)
      .set('Authorization', `Bearer ${token('PATIENT', 'other')}`)
      .expect(403);
    expect(db.encounterPretermAssessment.findFirst).not.toHaveBeenCalled();
  });
  it('denies patient prediction requests before inference', async () => {
    await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('PATIENT')}`)
      .send(body)
      .expect(403);
    expect(model.predict).not.toHaveBeenCalled();
  });
  it.each(['ADMIN', 'CLINIC_MANAGER', 'RECEPTIONIST', 'NURSE'])(
    'denies %s access to the private prediction',
    async (role) => {
      await request(app.getHttpServer())
        .get(path)
        .set('Authorization', `Bearer ${token(role)}`)
        .expect(403);
      await request(app.getHttpServer())
        .post(path)
        .set('Authorization', `Bearer ${token(role)}`)
        .send(body)
        .expect(403);
    },
  );
  it('denies an unassigned doctor for both methods', async () => {
    assigned = false;
    await request(app.getHttpServer())
      .get(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .expect(403);
    await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .send(body)
      .expect(403);
    expect(model.predict).not.toHaveBeenCalled();
  });
  it('enables the first assessment for the assigned doctor on an eligible visit', async () => {
    saved = null;
    const res = await request(app.getHttpServer())
      .get(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .expect(200);
    expect(gateway.serviceForEncounter).toHaveBeenCalledWith(encounter.appointmentId, id);
    expect(res.body.data).toMatchObject({ enabled: true, assessment: null });
    expect(model.predict).not.toHaveBeenCalled();
  });
  it('returns the full result only to an assigned doctor, including historical results after disabling the option', async () => {
    enabled = false;
    const res = await request(app.getHttpServer())
      .get(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .expect(200);
    expect(res.body.data.enabled).toBe(false);
    expect(res.body.data.assessment.prediction.score).toBe(prediction.score);
    expect(res.body.data.assessment.inputValues).toEqual(body.features);
  });
  it('rejects inference when the service option is disabled', async () => {
    enabled = false;
    await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .send(body)
      .expect(403);
    expect(model.predict).not.toHaveBeenCalled();
    expect(db.$transaction).not.toHaveBeenCalled();
  });
  it.each(['DRAFT', 'AWAITING_RESULTS', 'READY_FOR_REVIEW', 'FINALIZED'])(
    'rejects changes in %s encounters',
    async (state) => {
      encounter.state = state;
      await request(app.getHttpServer())
        .post(path)
        .set('Authorization', `Bearer ${token('DOCTOR')}`)
        .send(body)
        .expect(409);
      expect(model.predict).not.toHaveBeenCalled();
    },
  );
  it('rejects a stale version before inference', async () => {
    await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .send({ ...body, expectedVersion: 3 })
      .expect(409);
    expect(model.predict).not.toHaveBeenCalled();
  });
  it('computes on the server, atomically increments the encounter version and saves separate public/private snapshots', async () => {
    const res = await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .send({ ...body, score: 0.01, prediction: { score: 0.01 } })
      .expect(200);
    expect(model.predict).toHaveBeenCalledWith({
      modelSha256: sha,
      features: body.features,
    });
    expect(tx.clinicalEncounter.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          id,
          version: 4,
          state: 'IN_PROGRESS',
          assignments: { some: { staffId: 'doctor-1', status: 'ACTIVE' } },
        }),
      }),
    );
    const data = tx.encounterPretermAssessment.create.mock.calls[0][0].data;
    expect(data.prediction.score).toBe(prediction.score);
    expect(JSON.stringify(data.patientReport)).not.toMatch(
      /score|threshold|classification|effect|delta/i,
    );
    expect(res.body.data.encounterVersion).toBe(5);
    expect(res.body.data.assessment.prediction.score).toBe(prediction.score);
  });
  it('does not save if the encounter closes or is reassigned while inference is running', async () => {
    tx.clinicalEncounter.updateMany.mockResolvedValue({ count: 0 });
    await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .send(body)
      .expect(409);
    expect(tx.encounterPretermAssessment.create).not.toHaveBeenCalled();
  });
  it('does not save invalid worker output', async () => {
    model.predict.mockResolvedValue({ data: { ...prediction, score: 5 } });
    await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .send(body)
      .expect(503);
    expect(db.$transaction).not.toHaveBeenCalled();
  });
  it('fails closed when the service configuration cannot be read', async () => {
    gateway.serviceForEncounter.mockRejectedValue(new ForbiddenException());
    await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token('DOCTOR')}`)
      .send(body)
      .expect(403);
    expect(model.predict).not.toHaveBeenCalled();
  });
});
