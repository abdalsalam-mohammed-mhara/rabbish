import { useEffect, useRef, useState } from 'react'
import { ArrowDownRight, ArrowUpRight, ChevronLeft, ChevronRight, X } from 'lucide-react'
import { useI18n } from '../i18n'

const TONE = {
  completed: 'good', delivered: 'good', active: 'good', available: 'good',
  accepted: 'info', preparing: 'info', ready_for_delivery: 'info', assigned: 'info', acknowledged: 'info', in_use: 'info',
  out_for_delivery: 'accent', on_delivery: 'accent', picked_up: 'accent', on_the_way: 'accent',
  pending: 'warn', maintenance: 'warn',
  rejected: 'bad', cancelled: 'bad', suspended: 'bad', failed: 'bad', returned: 'bad', out_of_service: 'bad',
}
export const toneOf = (s) => TONE[s] || ''

export function StatusBadge({ status }) {
  const { t } = useI18n()
  return <span className={`badge ${toneOf(status)}`}>{t(`status.${status}`)}</span>
}

export function PageHead({ title, sub, children }) {
  return (
    <div className="page-head">
      <div className="grow"><h1>{title}</h1>{sub && <p>{sub}</p>}</div>
      {children}
    </div>
  )
}

export function Card({ title, sub, actions, children, bodyClass = 'card-body', className = '' }) {
  return (
    <section className={`card ${className}`}>
      {(title || actions) && (
        <div className="card-head">
          <div><h3>{title}</h3>{sub && <div className="sub">{sub}</div>}</div>
          <div className="grow" />
          {actions}
        </div>
      )}
      <div className={bodyClass}>{children}</div>
    </section>
  )
}

/** Table that becomes labelled cards on narrow screens: each cell takes its label from the column header. */
export function DataTable({ children, ...props }) {
  const ref = useRef(null)
  useEffect(() => {
    const labels = [...ref.current.querySelectorAll('thead th')].map((th) => th.textContent.trim())
    ref.current.querySelectorAll('tbody tr').forEach((tr) => [...tr.cells].forEach((td, i) => {
      if (td.colSpan === 1 && labels[i]) td.dataset.label = labels[i]
      else delete td.dataset.label
    }))
  })
  return <table className="t as-cards" ref={ref} {...props}>{children}</table>
}

export function Kpi({ icon: Icon, label, value, unit, delta, deltaLabel, hero, children }) {
  return (
    <div className={`card kpi ${hero ? 'hero' : ''}`}>
      <div className="label">{Icon && <Icon />}{label}</div>
      <div className="value">{value}{unit && <small>{unit}</small>}</div>
      {delta != null && Number.isFinite(delta) && (
        <div className="delta">
          <b className={delta >= 0 ? 'up' : 'down'}>{delta >= 0 ? <ArrowUpRight size={14} /> : <ArrowDownRight size={14} />}{Math.abs(delta).toFixed(1)}%</b>
          {deltaLabel}
        </div>
      )}
      {children}
    </div>
  )
}

export function Seg({ value, onChange, options }) {
  return (
    <div className="seg" role="tablist">
      {options.map((o) => (
        <button key={o.value} role="tab" aria-selected={value === o.value} className={value === o.value ? 'on' : ''} onClick={() => onChange(o.value)}>
          {o.label}{o.count != null && <span className="n">{o.count}</span>}
        </button>
      ))}
    </div>
  )
}

export function Pager({ meta, onPage }) {
  const { t, num, dir } = useI18n()
  if (!meta || meta.last_page <= 1) return meta ? <div className="pager">{num(meta.total)} {t('common.total')}</div> : null
  const Prev = dir === 'rtl' ? ChevronRight : ChevronLeft
  const Next = dir === 'rtl' ? ChevronLeft : ChevronRight
  const from = (meta.page - 1) * meta.per_page + 1
  const to = Math.min(meta.total, meta.page * meta.per_page)
  return (
    <div className="pager">
      <span className="tabular">{num(from)}–{num(to)} {t('common.of')} {num(meta.total)}</span>
      <div className="grow" />
      <button className="btn sm" disabled={meta.page <= 1} onClick={() => onPage(meta.page - 1)}><Prev />{t('common.prev')}</button>
      <button className="btn sm" disabled={meta.page >= meta.last_page} onClick={() => onPage(meta.page + 1)}>{t('common.next')}<Next /></button>
    </div>
  )
}

export function TableState({ loading, error, empty, cols }) {
  const { t } = useI18n()
  if (loading) return <tbody>{[0, 1, 2, 3, 4].map((i) => <tr key={i}>{Array.from({ length: cols }, (_, j) => <td key={j}><div className="skeleton" style={{ width: `${40 + ((i * 7 + j * 13) % 50)}%` }} /></td>)}</tr>)}</tbody>
  if (error) return <tbody><tr><td colSpan={cols}><div className="empty">{error.message}</div></td></tr></tbody>
  if (empty) return <tbody><tr><td colSpan={cols}><div className="empty">{t('common.empty')}</div></td></tr></tbody>
  return null
}

function useEsc(onClose) {
  useEffect(() => {
    const h = (e) => e.key === 'Escape' && onClose()
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [onClose])
}

export function Drawer({ title, sub, onClose, children, footer, extra }) {
  useEsc(onClose)
  return (
    <>
      <div className="scrim" onClick={onClose} />
      <aside className="drawer" role="dialog" aria-modal="true" aria-label={typeof title === 'string' ? title : undefined}>
        <div className="drawer-head">
          <div className="grow"><h2>{title}</h2>{sub && <p>{sub}</p>}</div>
          {extra}
          <button className="icon-btn" onClick={onClose} aria-label="close"><X size={18} /></button>
        </div>
        <div className="drawer-body">{children}</div>
        {footer && <div className="drawer-foot">{footer}</div>}
      </aside>
    </>
  )
}

export function Modal({ title, onClose, children, footer }) {
  useEsc(onClose)
  return (
    <>
      <div className="scrim" onClick={onClose} />
      <div className="modal" role="dialog" aria-modal="true">
        <div className="drawer-head"><div className="grow"><h2>{title}</h2></div><button className="icon-btn" onClick={onClose} aria-label="close"><X size={18} /></button></div>
        <div className="drawer-body">{children}</div>
        {footer && <div className="drawer-foot">{footer}</div>}
      </div>
    </>
  )
}

let pushToast = () => {}
export const toast = (msg, bad) => pushToast({ msg, bad })
/** Runs a save and tells the admin how it went; true when it worked. */
export async function attempt(run, saved) {
  try { await run(); if (saved) toast(saved); return true } catch (e) { toast(Object.values(e.errors || {})[0]?.[0] || e.message, true); return false }
}
export function Toaster() {
  const [msg, setMsg] = useState(null)
  useEffect(() => {
    pushToast = (m) => { setMsg(m); clearTimeout(pushToast.h); pushToast.h = setTimeout(() => setMsg(null), m.bad ? 6000 : 2600) }
  }, [])
  return msg ? <div className={`toast ${msg.bad ? 'bad' : ''}`} role={msg.bad ? 'alert' : 'status'}>{msg.msg}</div> : null
}

export const initials = (name = '') => name.trim().split(/\s+/).slice(0, 2).map((w) => w[0]).join('')
