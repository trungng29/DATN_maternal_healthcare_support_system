import { afterEach, expect, it, vi } from 'vitest';
import { apiRequest } from './api';

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

function mockPendingFetch() {
  vi.stubGlobal('fetch', vi.fn((_url: string, { signal }: RequestInit) =>
    new Promise<Response>((_resolve, reject) => {
      signal?.addEventListener('abort', () => reject(signal.reason), { once: true });
    }),
  ));
}

it('returns an actionable timeout for a stalled data request', async () => {
  const deadline = new AbortController();
  vi.spyOn(AbortSignal, 'timeout').mockReturnValue(deadline.signal);
  mockPendingFetch();

  const pending = apiRequest('/api/catalog/services');
  deadline.abort(new DOMException('Deadline reached', 'TimeoutError'));

  await expect(pending).rejects.toMatchObject({
    statusCode: 504,
    code: 'REQUEST_TIMEOUT',
  });
});

it('preserves cancellation from the caller', async () => {
  const controller = new AbortController();
  mockPendingFetch();

  const pending = apiRequest('/api/catalog/services', { signal: controller.signal });
  controller.abort();

  await expect(pending).rejects.toMatchObject({ name: 'AbortError' });
});
