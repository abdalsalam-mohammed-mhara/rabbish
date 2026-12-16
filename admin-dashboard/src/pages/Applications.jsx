import { useEffect, useRef, useState } from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router-dom'
import Leaflet from 'leaflet'
import { CheckCircle2, FileText, MessageCircle, Phone, PhoneCall, Search, Store, Truck, XCircle } from 'lucide-react'
import { api } from '../api/client'
import { useApi, useDebounced } from '../hooks'
import { useI18n } from '../i18n'
import { Card, DataTable, Drawer, PageHead, Pager, Seg, TableState, toast } from '../components/ui'
import { PaymentFields, emptyPayment, paymentBody } from '../components/payment'

/** Join requests: contact the applicant → agree on a plan → activate. */
export default function Applications() {
  const { t, L, ago } = useI18n()
  const { id } = useParams()
  const nav = useNavigate()
  const [sp, setSp] = useSearchParams()
  const status = sp.get('status') ?? 'open'
  const suffix = status === 'open' ? '' : `?status=${status}`
  const [kind, setKind] = useState('')
  const [q, setQ] = useState('')
  const dq = useDebounced(q)
  const [page, setPage] = useState(1)
  const list = useApi('/admin/applications', { status: status === 'all' ? '' : status, kind, q: dq, page, per_page: 15 }, { poll: 30000 })

  return (
    <>
      <PageHead title={t('ap.title')} sub={t('ap.sub')} />
      <div className="filters">
        <Seg value={status} onChange={(v) => { setSp(v === 'open' ? {} : { status: v }); setPage(1) }}
          options={['open', 'pending', 'contacted', 'approved', 'rejected', 'all'].map((s) => ({ value: s, label: s === 'all' ? t('common.all') : t(`ap.${s}`), count: s === 'open' ? list.meta?.open : undefined }))} />
        <Seg value={kind} onChange={(v) => { setKind(v); setPage(1) }} options={['', 'store', 'driver'].map((k) => ({ value: k, label: k ? t(`ap.kind_${k}`) : t('common.all') }))} />
        <div className="search"><Search /><input className="input" placeholder={t('common.search')} value={q} onChange={(e) => { setQ(e.target.value); setPage(1) }} /></div>
      </div>
      <Card bodyClass="table-wrap">
        <DataTable>
          <thead><tr><th>{t('ap.applicant')}</th><th>{t('ap.kind')}</th><th>{t('ap.request')}</th><th>{t('common.city')}</th><th>{t('ap.wantedPlan')}</th><th>{t('ap.since')}</th><th>{t('common.status')}</th></tr></thead>
          <TableState loading={list.loading && !list.data} error={list.error} empty={list.data?.length === 0} cols={7} />
          {list.data?.length > 0 && (
            <tbody>
              {list.data.map((a) => (
                <tr key={a.id} className="click" onClick={() => nav(`/applications/${a.id}${suffix}`)}>
                  <td className="primary-cell"><b>{a.data.applicant_name || a.user?.name}</b><span className="mono" dir="ltr">{a.user?.phone}</span></td>
                  <td><span className="tag">{a.kind === 'store' ? <Store size={13} /> : <Truck size={13} />} {t(`ap.kind_${a.kind}`)}</span></td>
                  <td>{a.kind === 'store' ? a.data.name_ar : a.data.plate_no ? `${t(`vtypes.${a.data.vehicle_type || 'car'}`)} ${a.data.vehicle_make ?? ''}` : t('ap.noVehicle')}</td>
                  <td>{a.data.city}</td>
                  <td>{a.plan ? L(a.plan, 'name') : '—'}</td>
                  <td>{ago(a.created_at)}</td>
                  <td><AppStatus status={a.status} /></td>
                </tr>
              ))}
            </tbody>
          )}
        </DataTable>
        <Pager meta={list.meta} onPage={setPage} />
      </Card>
      {id && <ApplicationDrawer key={id} id={id} onClose={() => nav(`/applications${suffix}`)} onChanged={() => list.reload(true)} />}
    </>
  )
}

function AppStatus({ status }) {
  const { t } = useI18n()
  const tone = { pending: 'warn', contacted: 'info', approved: 'good', rejected: 'bad' }[status]
  return <span className={`badge ${tone}`}>{t(`ap.${status}`)}</span>
}

function ApplicationDrawer({ id, onClose, onChanged }) {
  const { t, L, dateTime } = useI18n()
  const { data: a, error, reload } = useApi(`/admin/applications/${id}`)
  const plans = (useApi('/admin/plans').data || []).filter((p) => p.audience === a?.kind && p.is_active)
  const stores = useApi(a?.kind === 'driver' ? '/admin/stores' : null, { status: 'active', per_page: 100 }).data || []
  const [mode, setMode] = useState(null) // null | approve | reject
  const [note, setNote] = useState(null)
  const [reason, setReason] = useState('')
  const [storeId, setStoreId] = useState('')
  const defaultBp = useApi('/admin/settings').data?.['commission.default_bp'] ?? 500
  const [commission, setCommission] = useState(null)
  const [pay, setPay] = useState(emptyPayment)
  const [busy, setBusy] = useState(false)
  const [err, setErr] = useState(null)

  const startApprove = () => {
    const p = plans.find((x) => x.id === a.plan_id) || plans[0]
    setPay({ ...pay, plan_id: p?.id ?? '', amount: p ? String(p.price / 1000) : '' })
    setStoreId(String(a.data.store_id ?? ''))
    setMode('approve'); setErr(null)
  }
  const act = async (path, body) => {
    setBusy(true); setErr(null)
    try { await api.post(`/admin/applications/${id}/${path}`, body); toast(t('common.saved')); setMode(null); reload(true); onChanged() }
    catch (e) { setErr(e.message) } finally { setBusy(false) }
  }

  const open = a && ['pending', 'contacted'].includes(a.status)
  const d = a?.data || {}

  let footer = null
  if (open && mode === 'approve') {
    const extra = a.kind === 'driver' ? { store_id: +storeId } : { commission_rate_bp: commission === null ? defaultBp : Math.round(+commission * 100) }
    footer = (
      <>
        <button className="btn ghost" onClick={() => setMode(null)}>{t('common.cancel')}</button>
        <button className="btn good" disabled={busy || !pay.plan_id || (a.kind === 'driver' && !storeId)} onClick={() => act('approve', { ...paymentBody(pay), ...extra })}><CheckCircle2 />{t('ap.activate')}</button>
      </>
    )
  } else if (open && mode === 'reject') {
    footer = (
      <>
        <button className="btn ghost" onClick={() => setMode(null)}>{t('common.cancel')}</button>
        <button className="btn danger" disabled={busy || !reason.trim()} onClick={() => act('reject', { reason })}><XCircle />{t('ap.reject')}</button>
      </>
    )
  } else if (open) {
    footer = (
      <>
        <button className="btn danger" onClick={() => { setMode('reject'); setErr(null) }}><XCircle />{t('ap.reject')}</button>
        <button className="btn" disabled={busy} onClick={() => act('contacted', { note: note ?? a.admin_note })}><PhoneCall />{t(a.status === 'pending' ? 'ap.markContacted' : 'ap.saveNote')}</button>
        <button className="btn good" disabled={!plans.length} onClick={startApprove}><CheckCircle2 />{t('ap.approve')}</button>
      </>
    )
  }

  return (
    <Drawer title={a ? (a.kind === 'store' ? d.name_ar : d.applicant_name) : t('common.loading')} sub={a && `${t(`ap.kind_${a.kind}`)} · ${dateTime(a.created_at)}`}
      onClose={onClose} extra={a && <AppStatus status={a.status} />} footer={footer}>
      {error && <div className="alert">{error.message}</div>}
      {err && <div className="alert" role="alert">{err}</div>}
      {!a ? !error && <div className="loading">{t('common.loading')}</div> : (
        <>
          {mode === 'approve' && (
            <section className="card card-body stack">
              <h4 className="section-title">{t('ap.subscription')}</h4>
              <PaymentFields plans={plans} pay={pay} setPay={setPay} />
              {a.kind === 'driver' ? (
                <div className="field"><label htmlFor="ap-store">{t('ap.worksFor')}</label>
                  <select id="ap-store" className="input select" value={storeId} onChange={(e) => setStoreId(e.target.value)}>
                    <option value="">{t('ap.chooseStore')}</option>
                    {stores.map((s) => <option key={s.id} value={s.id}>{L(s, 'name')} — {s.city}</option>)}
                  </select>
                </div>
              ) : (
                <div className="field"><label htmlFor="ap-com">{t('ap.commission')}</label><input id="ap-com" className="input" type="number" min="0" max="50" step="0.5" dir="ltr" value={commission ?? defaultBp / 100} onChange={(e) => setCommission(e.target.value)} /></div>
              )}
              <p className="muted small">{t(a.kind === 'store' ? 'ap.approveHintStore' : 'ap.approveHintDriver')}</p>
            </section>
          )}
          {mode === 'reject' && (
            <section className="card card-body stack">
              <div className="field"><label htmlFor="ap-reason">{t('ap.rejectReason')}</label><textarea id="ap-reason" className="input" rows={2} value={reason} onChange={(e) => setReason(e.target.value)} /></div>
              <p className="muted small">{t('ap.rejectHint')}</p>
            </section>
          )}
          {a.status === 'rejected' && <div className="alert">{t('ap.rejectReason')}: {a.rejection_reason}</div>}
          <Contact a={a} />
          <Details a={a} />
          <Documents a={a} />
          {open ? (
            <div className="field"><label htmlFor="ap-note">{t('ap.adminNote')}</label><textarea id="ap-note" className="input" rows={3} value={note ?? a.admin_note ?? ''} placeholder={t('ap.adminNotePh')} onChange={(e) => setNote(e.target.value)} /></div>
          ) : a.reviewer && <p className="muted small">{t('ap.reviewedBy')} {a.reviewer.name} · {dateTime(a.reviewed_at)}{a.admin_note && ` — ${a.admin_note}`}</p>}
        </>
      )}
    </Drawer>
  )
}

function Contact({ a }) {
  const { t } = useI18n()
  const phone = a.user?.phone || ''
  return (
    <section>
      <h4 className="section-title">{t('ap.contact')}</h4>
      <dl className="kv">
        <dt>{t('common.name')}</dt><dd>{a.data.applicant_name || a.user?.name}</dd>
        <dt>{t('common.phone')}</dt><dd><span className="mono" dir="ltr">{phone}</span> <span className={`badge ${a.user?.phone_verified_at ? 'good' : 'warn'}`}>{t(a.user?.phone_verified_at ? 'ap.verified' : 'ap.unverified')}</span></dd>
        {a.user?.email && <><dt>{t('ap.google')}</dt><dd className="mono" dir="ltr">{a.user.email}</dd></>}
      </dl>
      <div style={{ display: 'flex', gap: 8, marginTop: 12 }}>
        <a className="btn sm" href={`tel:${phone}`}><Phone />{t('ap.call')}</a>
        <a className="btn sm" href={`https://wa.me/${phone.replace('+', '')}`} target="_blank" rel="noreferrer"><MessageCircle />{t('ap.whatsapp')}</a>
      </div>
    </section>
  )
}

function Details({ a }) {
  const { t, L, date, money } = useI18n()
  const d = a.data
  return (
    <section>
      <h4 className="section-title">{t('ap.details')}</h4>
      <dl className="kv">
        {a.kind === 'store' ? (
          <>
            <dt>{t('st.nameEn')}</dt><dd>{d.name_en || '—'}</dd>
            <dt>{t('st.address')}</dt><dd>{d.city} · {d.address}</dd>
            <dt>{t('st.cr')}</dt><dd className="mono">{d.commercial_reg_no || '—'}</dd>
          </>
        ) : (
          <>
            <dt>{t('common.city')}</dt><dd>{d.city}</dd>
            <dt>{t('ap.license')}</dt><dd><span className="mono">{d.license_no}</span> · {t('ap.until')} {date(d.license_expiry)}</dd>
            <dt>{t('or.vehicle')}</dt><dd>{d.plate_no ? `${t(`vtypes.${d.vehicle_type || 'car'}`)} ${d.vehicle_make} ${d.vehicle_model} · ${d.plate_no}` : t('ap.noVehicle')}</dd>
          </>
        )}
        <dt>{t('ap.wantedPlan')}</dt><dd>{a.plan ? `${L(a.plan, 'name')} · ${money(a.plan.price)}` : '—'}</dd>
        {d.note && <><dt>{t('ap.note')}</dt><dd>{d.note}</dd></>}
      </dl>
      {a.kind === 'store' && d.lat && <MiniMap lat={+d.lat} lng={+d.lng} />}
    </section>
  )
}

function Documents({ a }) {
  const { t, num } = useI18n()
  const names = a.document_names || []
  const open = async (i) => {
    const win = window.open('', '_blank') // opened inside the click, otherwise the browser blocks it
    try {
      const url = URL.createObjectURL(await api.blob(`/admin/applications/${a.id}/documents/${i}`))
      if (win) { win.opener = null; win.location = url }
      setTimeout(() => URL.revokeObjectURL(url), 60000)
    } catch (e) { win?.close(); toast(e.message, true) }
  }
  return (
    <section>
      <h4 className="section-title">{t('ap.documents')} ({num(names.length)})</h4>
      {names.length ? (
        <div className="stack" style={{ gap: 8 }}>{names.map((n, i) => <button key={i} className="btn" style={{ justifyContent: 'flex-start' }} onClick={() => open(i)}><FileText />{n}</button>)}</div>
      ) : <p className="muted small">{t('ap.noDocuments')}</p>}
    </section>
  )
}

function MiniMap({ lat, lng }) {
  const el = useRef(null)
  useEffect(() => {
    const map = Leaflet.map(el.current, { scrollWheelZoom: false }).setView([lat, lng], 13)
    Leaflet.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', { attribution: '© OpenStreetMap contributors', maxZoom: 19, className: 'osm-tiles' }).addTo(map)
    Leaflet.circleMarker([lat, lng], { radius: 9, color: '#fff', weight: 3, fillColor: '#e2611d', fillOpacity: 1 }).addTo(map)
    return () => map.remove()
  }, [lat, lng])
  return <div ref={el} className="mini-map" />
}
