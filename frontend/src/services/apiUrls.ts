export const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL ?? 'http://127.0.0.1:8080'
).replace(/\/+$/, '');

const REALTIME_BASE_URL = (
  import.meta.env.VITE_REALTIME_BASE_URL || API_BASE_URL
).replace(/\/+$/, '');

export function resolveStreamUrl(pathname: string) {
  const path = pathname.startsWith('/') ? pathname : `/${pathname}`;
  const base = /(?:\/|-)stream(?:\?|$)/.test(path) ? REALTIME_BASE_URL : API_BASE_URL;
  return `${base}${path}`;
}
