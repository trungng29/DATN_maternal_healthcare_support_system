const CHATBOT_BASE_URL =
  import.meta.env.VITE_CHATBOT_BASE_URL ?? 'http://127.0.0.1:8000';
const CHATBOT_TIMEOUT_MS = 90_000;

export type ChatbotResponseType =
  | 'answer'
  | 'clarification'
  | 'safety_alert'
  | 'retrieval_empty'
  | 'below_threshold'
  | 'provider_incomplete'
  | 'incomplete_evidence'
  | 'missing_context'
  | 'generator_refusal'
  | 'out_of_scope'
  | 'authentication_error'
  | 'session_error'
  | 'rate_limited'
  | 'validation_error'
  | 'service_error';

export interface ChatbotResponse {
  answer: string;
  response_type?: ChatbotResponseType;
  request_id?: string;
  conversation_id?: string;
  turn_id?: string;
  guest_session_token?: string;
  insufficient_evidence?: boolean;
  safety_level?: string | null;
}

export interface ChatbotMessage {
  id: string;
  role: 'user' | 'assistant';
  text: string;
  insufficient?: boolean;
  responseType?: ChatbotResponseType;
  safetyLevel?: string | null;
  requestId?: string;
  timestamp: Date;
}

export interface ChatSessionHandle {
  conversationId: string;
  guestSessionToken?: string;
}

export interface ChatRequestOptions {
  accessToken?: string | null;
  refreshAccessToken?: () => Promise<string | null>;
  session?: ChatSessionHandle | null;
  signal?: AbortSignal;
}

export class ChatbotRequestError extends Error {
  constructor(
    message: string,
    public readonly code: string,
    public readonly requestId?: string,
    public readonly statusCode?: number,
  ) {
    super(message);
    this.name = 'ChatbotRequestError';
  }
}

function requestId(): string {
  return globalThis.crypto?.randomUUID?.() ?? `chat-${Date.now()}-${Math.random().toString(16).slice(2)}`;
}

export function getChatSessionStorageKey(userId?: string | null): string {
  return `an-tam-chat:${userId || 'guest'}`;
}

export function readChatSession(userId?: string | null): ChatSessionHandle | null {
  try {
    const raw = globalThis.sessionStorage?.getItem(getChatSessionStorageKey(userId));
    if (!raw) return null;
    const value = JSON.parse(raw) as Partial<ChatSessionHandle>;
    return typeof value.conversationId === 'string' ? value as ChatSessionHandle : null;
  } catch {
    return null;
  }
}

export function saveChatSession(userId: string | null | undefined, session: ChatSessionHandle): void {
  try { globalThis.sessionStorage?.setItem(getChatSessionStorageKey(userId), JSON.stringify(session)); } catch { /* storage unavailable */ }
}

export async function revokeChatSession(userId?: string | null, accessToken?: string | null): Promise<void> {
  const session = readChatSession(userId);
  try { globalThis.sessionStorage?.removeItem(getChatSessionStorageKey(userId)); } catch { /* storage unavailable */ }
  if (!session) return;
  const headers: Record<string, string> = {};
  if (accessToken) headers.Authorization = `Bearer ${accessToken}`;
  if (session.guestSessionToken) headers['X-Guest-Session-Token'] = session.guestSessionToken;
  try {
    await fetch(`${CHATBOT_BASE_URL}/api/chat/sessions/${encodeURIComponent(session.conversationId)}`, {
      method: 'DELETE', headers, keepalive: true,
    });
  } catch { /* the server TTL remains the fallback if logout occurs offline */ }
}

export async function sendChatMessage(message: string, options: ChatRequestOptions = {}): Promise<ChatbotResponse> {
  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), CHATBOT_TIMEOUT_MS);
  const clientRequestId = requestId();
  const externalAbort = () => controller.abort();
  options.signal?.addEventListener('abort', externalAbort, { once: true });
  const payload = {
    message,
    ...(options.session ? { conversation_id: options.session.conversationId } : {}),
    client_request_id: clientRequestId,
  };
  const headers: Record<string, string> = { 'Content-Type': 'application/json', 'X-Request-ID': clientRequestId };
  if (options.accessToken) headers.Authorization = `Bearer ${options.accessToken}`;
  if (options.session?.guestSessionToken) headers['X-Guest-Session-Token'] = options.session.guestSessionToken;

  try {
    let response = await fetch(`${CHATBOT_BASE_URL}/api/chat`, {
      method: 'POST', headers, body: JSON.stringify(payload), signal: controller.signal,
    });
    if (response.status === 401 && options.accessToken && options.refreshAccessToken && !controller.signal.aborted) {
      const refreshed = await options.refreshAccessToken();
      if (refreshed) {
        headers.Authorization = `Bearer ${refreshed}`;
        response = await fetch(`${CHATBOT_BASE_URL}/api/chat`, {
          method: 'POST', headers, body: JSON.stringify(payload), signal: controller.signal,
        });
      }
    }
    const body = (await response.json().catch(() => null)) as
      | (Partial<ChatbotResponse> & {
          error?: { code?: string; message?: string; request_id?: string };
          detail?: string;
        })
      | null;
    const responseId = response.headers.get('x-request-id') ?? body?.request_id ?? body?.error?.request_id ?? clientRequestId;

    if (!response.ok) {
      const messageText = body?.error?.message ?? body?.detail ??
        (response.status === 503
          ? 'Trợ lý đang tạm thời không khả dụng. Vui lòng thử lại sau.'
          : `Không thể xử lý yêu cầu (HTTP ${response.status}).`);
      throw new ChatbotRequestError(
        messageText,
        body?.error?.code ?? (response.status === 503 ? 'assistant_unavailable' : 'http_error'),
        responseId,
        response.status,
      );
    }
    if (!body || typeof body.answer !== 'string') {
      throw new ChatbotRequestError('Phản hồi từ trợ lý không đúng định dạng.', 'invalid_response', responseId, response.status);
    }
    return { ...body, request_id: responseId } as ChatbotResponse;
  } catch (err: unknown) {
    if (err instanceof ChatbotRequestError) throw err;
    if (err instanceof DOMException && err.name === 'AbortError') {
      throw new ChatbotRequestError(
        `Yêu cầu đã quá thời gian chờ ${CHATBOT_TIMEOUT_MS / 1000} giây. Bạn có thể thử lại.`,
        'timeout', clientRequestId,
      );
    }
    throw new ChatbotRequestError('Không thể kết nối đến trợ lý. Vui lòng kiểm tra kết nối rồi thử lại.', 'network_error', clientRequestId);
  } finally {
    clearTimeout(timeoutId);
    options.signal?.removeEventListener('abort', externalAbort);
  }
}

export async function checkChatbotHealth(): Promise<boolean> {
  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), 5000);
  try {
    const res = await fetch(`${CHATBOT_BASE_URL}/api/health`, { signal: controller.signal });
    if (!res.ok) return false;
    const health = await res.json().catch(() => null) as { ready?: boolean } | null;
    return health?.ready === true;
  } catch {
    return false;
  } finally {
    clearTimeout(timeoutId);
  }
}
