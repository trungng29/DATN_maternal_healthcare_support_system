import { INestApplication, ValidationPipe } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { Test } from '@nestjs/testing';
import { generateKeyPairSync } from 'node:crypto';
import { createServer, Server } from 'node:http';
import jwt from 'jsonwebtoken';
import request from 'supertest';
import { DoctorAuthModule } from '../auth/auth.module';
import { DoctorExceptionFilter } from '../common/http-exception.filter';
import { PredictionModule } from './prediction.module';

describe('doctor prediction HTTP authorization and worker integration', () => {
  let app: INestApplication;
  let worker: Server;
  let privateKey: string;
  let workerStatus = 200;
  let workerPayload: unknown = { data: { ready: false, status: 'needs_training_adapter' } };
  let received: { token?: string; body?: unknown; path?: string };
  const path = '/doctors/me/preterm-prediction';
  const body = { modelSha256: 'a'.repeat(64), features: { mager: 30 } };

  function accessToken(role: string, overrides = {}) {
    return jwt.sign({ sub: 'doctor-test', role, jti: 'test-token-id', ...overrides }, privateKey, {
      algorithm: 'RS256', issuer: 'prediction-test', audience: 'prediction-test', expiresIn: '1h',
    });
  }

  beforeAll(async () => {
    const keys = generateKeyPairSync('rsa', {
      modulusLength: 2048,
      publicKeyEncoding: { type: 'spki', format: 'pem' },
      privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
    });
    privateKey = keys.privateKey;
    worker = createServer(async (req, res) => {
      let raw = '';
      for await (const chunk of req) raw += chunk;
      received = { token: req.headers['x-prediction-token'] as string, path: req.url, body: raw ? JSON.parse(raw) : undefined };
      res.writeHead(workerStatus, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify(workerPayload));
    });
    await new Promise<void>((resolve) => worker.listen(0, '127.0.0.1', resolve));
    const port = (worker.address() as { port: number }).port;
    const module = await Test.createTestingModule({
      imports: [ConfigModule.forRoot({ isGlobal: true, ignoreEnvFile: true, ignoreEnvVars: true,
        load: [() => ({ AUTH_JWT_PUBLIC_KEY: keys.publicKey, AUTH_JWT_ISSUER: 'prediction-test',
          AUTH_JWT_AUDIENCE: 'prediction-test', PREDICTION_INTERNAL_TOKEN: 'test-worker-token',
          PREDICTION_WORKER_URL: `http://127.0.0.1:${port}` })],
      }), DoctorAuthModule, PredictionModule],
    }).compile();
    app = module.createNestApplication();
    app.useGlobalPipes(new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }));
    app.useGlobalFilters(new DoctorExceptionFilter());
    await app.init();
  });

  beforeEach(() => {
    workerStatus = 200;
    workerPayload = { data: { ready: false, status: 'needs_training_adapter' } };
    received = {};
  });

  afterAll(async () => {
    await app?.close();
    worker?.closeAllConnections();
    await new Promise<void>((resolve) => worker?.close(() => resolve()));
  });

  it('requires a signed doctor session', async () => {
    await request(app.getHttpServer()).get(`${path}/model`).expect(401);
    await request(app.getHttpServer()).get(`${path}/model`).set('Authorization', 'Bearer invalid').expect(401);
    expect(received).toEqual({});
  });

  it.each(['PATIENT', 'NURSE', 'RECEPTIONIST', 'ADMIN', 'CLINIC_MANAGER'])(
    'rejects %s before contacting the model worker', async (role) => {
      await request(app.getHttpServer()).get(`${path}/model`).set('Authorization', `Bearer ${accessToken(role)}`).expect(403);
      expect(received).toEqual({});
    },
  );

  it('allows the doctor and uses an internal credential for metadata', async () => {
    const response = await request(app.getHttpServer()).get(`${path}/model`).set('Authorization', `Bearer ${accessToken('DOCTOR')}`).expect(200);
    expect(response.body.data.status).toBe('needs_training_adapter');
    expect(response.headers['cache-control']).toBe('no-store');
    expect(received).toEqual({ path: '/model', token: 'test-worker-token', body: undefined });
  });

  it('does not expose inference outside an encounter', async () => {
    await request(app.getHttpServer()).post(`${path}/predict`).set('Authorization', `Bearer ${accessToken('DOCTOR')}`).send(body).expect(404);
    expect(received).toEqual({});
  });

  it.each([409, 422, 503])('preserves worker status %s', async (status) => {
    workerStatus = status;
    workerPayload = { detail: { message: 'Dữ liệu chưa thể xử lý.' } };
    const response = await request(app.getHttpServer()).get(`${path}/model`).set('Authorization', `Bearer ${accessToken('DOCTOR')}`).expect(status);
    expect(response.body.error.message).toBe('Dữ liệu chưa thể xử lý.');
  });

  it('maps internal credential failures to 503 without expiring the doctor session', async () => {
    workerStatus = 401;
    workerPayload = { detail: { message: 'Private worker information' } };
    const response = await request(app.getHttpServer()).get(`${path}/model`).set('Authorization', `Bearer ${accessToken('DOCTOR')}`).expect(503);
    expect(response.text).not.toContain('Private worker information');
  });

  const liveTest = process.env.PREDICTION_TEST_WORKER_URL ? it : it.skip;
  liveTest('reads real checkpoint metadata through the authenticated doctor endpoint', async () => {
    const config = app.get(ConfigService);
    const previousUrl = config.get<string>('PREDICTION_WORKER_URL');
    const previousToken = config.get<string>('PREDICTION_INTERNAL_TOKEN');
    config.set('PREDICTION_WORKER_URL', process.env.PREDICTION_TEST_WORKER_URL);
    config.set('PREDICTION_INTERNAL_TOKEN', process.env.PREDICTION_TEST_INTERNAL_TOKEN);
    try {
      const auth = `Bearer ${accessToken('DOCTOR')}`;
      const metadata = await request(app.getHttpServer()).get(`${path}/model`).set('Authorization', auth).expect(200);
      const model = metadata.body.data;
      expect(model.ready).toBe(true);
      expect(model.features).toHaveLength(32);
      expect(model.modelSha256).toMatch(/^[a-f0-9]{64}$/);
    } finally {
      config.set('PREDICTION_WORKER_URL', previousUrl);
      config.set('PREDICTION_INTERNAL_TOKEN', previousToken);
    }
  });
});
