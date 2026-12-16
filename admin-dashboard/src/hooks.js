import { useCallback, useEffect, useRef, useState } from 'react'
import { api } from './api/client'

/** GET with params; refetches when params change. Returns {data, meta, loading, error, reload}. */
export function useApi(path, params = {}, { poll } = {}) {
  const key = JSON.stringify(params)
  const [state, setState] = useState({ data: null, meta: null, loading: true, error: null })
  const seq = useRef(0)

  const load = useCallback(async (silent = false) => {
    if (!path) return
    const id = ++seq.current
    if (!silent) setState((s) => ({ ...s, loading: true, error: null }))
    try {
      const res = await api.get(path, JSON.parse(key))
      if (id === seq.current) setState({ data: res.data, meta: res.meta ?? null, loading: false, error: null })
    } catch (e) {
      if (id === seq.current) setState((s) => ({ ...s, loading: false, error: e }))
    }
  }, [path, key])

  useEffect(() => { load() }, [load])
  useEffect(() => {
    if (!poll) return
    const h = setInterval(() => load(true), poll)
    return () => clearInterval(h)
  }, [poll, load])

  return { ...state, reload: load }
}

export function useDebounced(value, ms = 300) {
  const [v, setV] = useState(value)
  useEffect(() => { const h = setTimeout(() => setV(value), ms); return () => clearTimeout(h) }, [value, ms])
  return v
}
