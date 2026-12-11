import { API_BASE_URL } from './apiUrls';

interface ErrorPayload {
  message?: string | string[];
  error?: string | { code?: string; message?: string; requestId?: string };
  statusCode?: number;
}

export class ApiError extends Error {
  constructor(
    message: string,
    public readonly statusCode: number,
    public readonly code?: string,
    public readonly requestId?: string,
  ) {
    super(message);
    this.name = 'ApiError';
  }
}

export async function apiRequest<T>(
  path: string,
  init: RequestInit = {},
  accessToken?: string,
): Promise<T> {
  const method = init.method?.toUpperCase() ?? 'GET';
  const isAuthRequest = /^\/auth\/(?:me|login|refresh)(?:\?|$)/.test(path);
  const timeout = isAuthRequest || method === 'GET' || method === 'HEAD'
    ? AbortSignal.timeout(isAuthRequest ? 8000 : 15000)
    : undefined;
  const signal = timeout && init.signal
    ? AbortSignal.any([init.signal, timeout])
    : timeout ?? init.signal;

  let response: Response;
  let payload: ErrorPayload | T | Blob | string | null;
  try {
    response = await fetch(`${API_BASE_URL}${path}`, {
      ...init,
      signal,
      headers: {
        ...(init.body && !(typeof FormData !== 'undefined' && init.body instanceof FormData)
          ? { 'Content-Type': 'application/json' }
          : {}),
        ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
        ...(init.headers ?? {}),
      },
    });

    if (response.status === 204) return undefined as T;
    const contentType = response.headers.get('content-type') ?? '';
    payload = response.ok && contentType.includes('application/pdf')
      ? await response.blob()
      : contentType.includes('text/') || contentType.includes('csv')
      ? await response.text()
      : await response.json().catch((error) => {
          if (signal?.aborted) throw error;
          return null;
        });
  } catch (error) {
    if (timeout?.aborted && signal?.reason === timeout.reason) {
      throw new ApiError(
        'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
        504,
        'REQUEST_TIMEOUT',
      );
    }
    throw error;
  }

  if (!response.ok) {
    const body = payload as ErrorPayload | null;
    const nested = typeof body?.error === 'object' ? body.error : undefined;
    const rawMessage = nested?.message ?? body?.message;
    const details = (nested as any)?.details;
    let message = Array.isArray(rawMessage)
      ? rawMessage.join('; ')
      : rawMessage;
    if (Array.isArray(details) && details.length > 0) {
      message = details.join('; ');
    }
    throw new ApiError(
      message || 'Không thể xử lý yêu cầu. Vui lòng thử lại.',
      response.status,
      nested?.code ??
        (typeof body?.error === 'string' ? body.error : undefined),
      nested?.requestId,
    );
  }
  return payload as T;
}
