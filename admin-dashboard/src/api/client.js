// Thin client for the Rabbish Laravel API (/api/v1/admin/*).
// Set VITE_API_URL (e.g. http://localhost:8000/api/v1) to talk to the real backend;
// otherwise requests are served by the in-browser mock with the same response shapes.
import { mockRequest } from './mock'

const BASE = import.meta.env.VITE_API_URL
export const isMock = !BASE
const TOKEN_KEY = 'rabbish.admin.token'

export const auth = {
  token: () => localStorage.getItem(TOKEN_KEY),
  set: (t) => localStorage.setItem(TOKEN_KEY, t),
  clear: () => localStorage.removeItem(TOKEN_KEY),
}

export class ApiError extends Error {
  constructor(status, body) {
    super(body?.message || `HTTP ${status}`)
    this.status = status
    this.errors = body?.errors
  }
}

async function request(method, path, { params, body } = {}) {
  const qs = params ? '?' + new URLSearchParams(Object.entries(params).filter(([, v]) => v !== '' && v != null)).toString() : ''
  if (isMock) return mockRequest(method, path, params || {}, body)

  const res = await fetch(BASE + path + qs, {
    method,
    headers: {
      Accept: 'application/json',
      'Content-Type': 'application/json',
      'Accept-Language': document.documentElement.lang || 'ar',
      ...(auth.token() ? { Authorization: `Bearer ${auth.token()}` } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  })
  const json = await res.json().catch(() => ({}))
  if (res.status === 401) { auth.clear(); window.location.assign('/login') }
  if (!res.ok) throw new ApiError(res.status, json)
  return json
}

/** Private files (identity papers) need the bearer token, so they cannot be plain links. */
async function blob(path) {
  if (isMock) return new Blob([`<!doctype html><meta charset="utf-8"><body style="font:16px sans-serif;padding:40px">${document.documentElement.lang === 'en' ? 'Sample document (demo mode)' : 'مستند تجريبي (وضع العرض)'}</body>`], { type: 'text/html' })
  const res = await fetch(BASE + path, { headers: { Authorization: `Bearer ${auth.token()}` } })
  if (!res.ok) throw new ApiError(res.status, await res.json().catch(() => ({})))
  return res.blob()
}

export const api = {
  blob,
  get: (p, params) => request('GET', p, { params }),
  post: (p, body) => request('POST', p, { body }),
  put: (p, body) => request('PUT', p, { body }),
  del: (p) => request('DELETE', p),
}
