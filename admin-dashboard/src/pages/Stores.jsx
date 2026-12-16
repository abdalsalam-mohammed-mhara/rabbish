import { useState } from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { Ban, CheckCircle2, MapPin, Plus, Power, RefreshCw, Search } from 'lucide-react'
import { api } from '../api/client'
import { useApi, useDebounced } from '../hooks'
import { useI18n } from '../i18n'
import { AreaChart } from '../components/charts'
import { attempt, Card, DataTable, Drawer, Modal, PageHead, Pager, Seg, StatusBadge, TableState, toast } from '../components/ui'
import { emptyPayment, PaymentFields, paymentBody, SubscribeModal } from '../components/payment'

export default function Stores() {
  const { t, L, num, date } = useI18n()
  const { id } = useParams()
  const nav = useNavigate()
  const [sp, setSp] = useSearchParams()
  const status = sp.get('status') || ''
  const [q, setQ] = useState('')
  const dq = useDebounced(q)
  const [page, setPage] = useState(1)
  const [creating, setCreating] = useState(false)
  const list = useApi('/admin/stores', { status, q: dq, page, per_page: 15 })
  const counts = useApi('/admin/stores', { per_page: 100 }).data
  const count = (s) => counts?.filter((x) => !s || x.status === s).length

  return (
    <>
      <PageHead title={t('st.title')} sub={t('st.sub')}>
        <button className="btn accent" onClick={() => setCreating(true)}><Plus />{t('st.add')}</button>
      </PageHead>
      <div className="filters">
        <Seg value={status} onChange={(v) => { setSp(v ? { status: v } : {}); setPage(1) }} options={['', 'active', 'pending', 'suspended'].map((s) => ({ value: s, label: s ? t(`status.${s}`) : t('common.all'), count: count(s) }))} />
        <div className="search"><Search /><input className="input" placeholder={t('common.search')} value={q} onChange={(e) => setQ(e.target.value)} /></div>
      </div>
      <Card bodyClass="table-wrap">
        <DataTable>
          <thead><tr><th>{t('common.store')}</th><th>{t('common.city')}</th><th>{t('st.owner')}</th><th className="num">{t('st.parts')}</th><th className="num">{t('st.drivers')}</th><th className="num">{t('st.vehicles')}</th><th className="num">{t('st.orders')}</th><th>{t('common.status')}</th></tr></thead>
          <TableState loading={list.loading && !list.data} error={list.error} empty={list.data?.length === 0} cols={8} />
          {list.data?.length > 0 && (
            <tbody>
              {list.data.map((s) => (
                <tr key={s.id} className="click" onClick={() => nav(`/stores/${s.id}${status ? `?status=${status}` : ''}`)}>
                  <td className="primary-cell"><b>{L(s, 'name')}</b><span><bdi>{s.commercial_reg_no}</bdi> · <bdi>{date(s.created_at)}</bdi></span></td>
                  <td>{s.city}</td>
                  <td className="primary-cell"><b>{s.owner?.name}</b><span className="mono">{s.owner?.phone}</span></td>
                  <td className="num">{num(s.parts_count)}</td>
                  <td className="num">{num(s.drivers_count)}</td>
                  <td className="num">{num(s.vehicles_count)}</td>
                  <td className="num">{num(s.orders_count)}</td>
                  <td><StatusBadge status={s.status} /></td>
                </tr>
              ))}
            </tbody>
          )}
        </DataTable>
        <Pager meta={list.meta} onPage={setPage} />
      </Card>
      {id && <StoreDrawer id={id} onClose={() => nav(`/stores${status ? `?status=${status}` : ''}`)} onChanged={list.reload} />}
      {creating && <CreateStore onClose={() => setCreating(false)} onCreated={() => { setCreating(false); list.reload(); toast(t('common.saved')) }} />}
    </>
  )
}

function StoreDrawer({ id, onClose, onChanged }) {
  const { t, L, num, money, compactMoney, date } = useI18n()
  const { data: s, reload } = useApi(`/admin/stores/${id}`)
  const perf = useApi(`/admin/stores/${id}/performance`).data
  const [suspending, setSuspending] = useState(false)
  const [reason, setReason] = useState('')
  const [subscribing, setSubscribing] = useState(false)

  const act = async (action, body) => {
    if (await attempt(() => api.post(`/admin/stores/${id}/${action}`, body), t('common.saved'))) { reload(true); onChanged(); setSuspending(false); setReason('') }
  }

  const footer = s && (
    <>
      {s.status === 'pending' && <button className="btn good" onClick={() => setSubscribing(true)}><CheckCircle2 />{t('st.approve')}</button>}
      {s.status !== 'pending' && <button className="btn" onClick={() => setSubscribing(true)}><RefreshCw />{t(s.subscription_ends_at ? 'su.renew' : 'st.setSub')}</button>}
      {s.status === 'active' && <button className="btn danger" onClick={() => setSuspending(true)}><Ban />{t('st.suspend')}</button>}
      {s.status === 'suspended' && <button className="btn good" onClick={() => act('activate')}><Power />{t('st.activate')}</button>}
    </>
  )

  return (
    <Drawer title={s ? L(s, 'name') : t('common.loading')} sub={s && `${s.city} · ${s.commercial_reg_no ?? ''}`} onClose={onClose} footer={footer} extra={s && <StatusBadge status={s.status} />}>
      {!s ? <div className="loading">{t('common.loading')}</div> : (
        <>
          {subscribing && (
            <SubscribeModal audience="store" title={`${t(s.status === 'pending' ? 'st.approve' : s.subscription_ends_at ? 'su.renew' : 'st.setSub')} — ${L(s, 'name')}`}
              action={t(s.status === 'pending' ? 'st.approve' : 'common.save')} hint={t(s.status === 'pending' ? 'ap.approveHintStore' : 'su.renewHint')}
              send={(body) => (s.status === 'pending' ? api.post(`/admin/stores/${id}/approve`, body) : api.post('/admin/subscriptions', { ...body, store_id: s.id }))}
              onClose={() => setSubscribing(false)} onDone={() => { setSubscribing(false); toast(t('common.saved')); reload(true); onChanged() }} />
          )}
          {s.status === 'suspended' && s.suspension_reason && <div className="alert">{t('st.suspendedBecause')} {s.suspension_reason}</div>}
          {suspending && (
            <div className="card card-body stack">
              <div className="field"><label>{t('st.reason')}</label><textarea className="input" rows={2} value={reason} onChange={(e) => setReason(e.target.value)} /></div>
              <div style={{ display: 'flex', gap: 8 }}><button className="btn danger" disabled={!reason.trim()} onClick={() => act('suspend', { reason })}>{t('st.suspend')}</button><button className="btn ghost" onClick={() => setSuspending(false)}>{t('common.cancel')}</button></div>
            </div>
          )}
          {perf && s.status !== 'pending' && (
            <section>
              <h4 className="section-title">{t('st.perf')}</h4>
              <div className="grid g-2" style={{ gap: 10, marginBottom: 12 }}>
                <Mini label={t('ov.revenue30')} value={money(perf.revenue_30d)} />
                <Mini label={t('ov.orders30')} value={num(perf.orders_30d)} />
                <Mini label={t('st.acceptance')} value={`${num(perf.acceptance_rate)}%`} />
                <Mini label={t('st.deliverySuccess')} value={`${num(perf.delivery_success_rate)}%`} />
              </div>
              <AreaChart height={150} label={t('fi.sales')} data={perf.daily.map((d) => ({ x: d.day, y: d.revenue }))} format={(v, axis) => (axis ? compactMoney(v) : money(v))} />
            </section>
          )}
          <section>
            <h4 className="section-title">{t('st.info')}</h4>
            <dl className="kv">
              <dt>{t('st.nameEn')}</dt><dd>{s.name_en}</dd>
              <dt>{t('st.nameAr')}</dt><dd>{s.name_ar}</dd>
              <dt>{t('st.address')}</dt><dd><MapPin size={13} style={{ verticalAlign: -2 }} /> {s.address}</dd>
              <dt>{t('common.phone')}</dt><dd className="mono">{s.phone}</dd>
              <dt>{t('ap.subscription')}</dt><dd>{s.subscription_ends_at ? `${t('ap.until')} ${date(s.subscription_ends_at)}` : s.status === 'pending' ? '—' : <span className="badge warn">{t('st.noSub')}</span>}</dd>
              <dt>{t('st.commission')}</dt><dd>{num(s.commission_rate_bp / 100)}%</dd>
              <dt>{t('st.parts')}</dt><dd>{num(s.parts_count)} · {t('st.drivers')} {num(s.drivers_count)} · {t('st.vehicles')} {num(s.vehicles_count)}</dd>
              <dt>{t('common.date')}</dt><dd>{date(s.created_at)}{s.approved_at && ` → ${date(s.approved_at)}`}</dd>
            </dl>
          </section>
          <section>
            <h4 className="section-title">{t('st.staff')}</h4>
            <div className="line-items">
              {s.staff?.map((m) => <div key={m.user.id}><span>{m.user.name}<br /><span className="mono muted">{m.user.phone}</span></span><span className="tag">{t(`roles.${m.role}`)}</span></div>)}
            </div>
          </section>
        </>
      )}
    </Drawer>
  )
}

const Mini = ({ label, value }) => <div style={{ background: 'var(--surface-2)', borderRadius: 8, padding: '10px 12px' }}><div className="muted" style={{ fontSize: 12 }}>{label}</div><b className="tabular" style={{ fontSize: 17 }}>{value}</b></div>

function CreateStore({ onClose, onCreated }) {
  const { t } = useI18n()
  const [f, setF] = useState({ name_ar: '', name_en: '', city: 'طرابلس', phone: '', address: '', lat: '32.8872', lng: '13.1913', commercial_reg_no: '', commission: '', owner_name: '', owner_phone: '+2189', owner_password: '', activate: true })
  const defaultBp = useApi('/admin/settings').data?.['commission.default_bp'] ?? 500
  const plans = (useApi('/admin/plans').data || []).filter((p) => p.audience === 'store' && p.is_active)
  const [pay, setPay] = useState(emptyPayment)
  const paid = pay.plan_id ? pay : { ...pay, plan_id: plans[0]?.id ?? '', amount: plans[0] ? String(plans[0].price / 1000) : '' }
  const [errors, setErrors] = useState({})
  const [busy, setBusy] = useState(false)
  const up = (k) => (e) => setF({ ...f, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value })
  const submit = async () => {
    setBusy(true); setErrors({})
    const { commission, ...rest } = f
    const body = { ...rest, commission_rate_bp: commission === '' ? defaultBp : Math.round(+commission * 100), ...(f.activate ? paymentBody(paid) : {}) }
    try { await api.post('/admin/stores', body); onCreated() } catch (e) { setErrors(e.errors || { name_ar: [e.message] }) } finally { setBusy(false) }
  }
  const F = ({ k, label, type = 'text', full, ltr, placeholder }) => (
    <div className={`field ${full ? 'full' : ''}`}>
      <label htmlFor={k}>{label}</label>
      <input id={k} className="input" dir={ltr ? 'ltr' : undefined} type={type} placeholder={placeholder} value={f[k]} onChange={up(k)} />
      {errors[k] && <span className="err">{errors[k][0]}</span>}
    </div>
  )
  return (
    <Modal title={t('st.add')} onClose={onClose} footer={<><button className="btn ghost" onClick={onClose}>{t('common.cancel')}</button><button className="btn primary" disabled={busy || (f.activate && !paid.plan_id) || !f.name_ar || !f.owner_name || f.owner_password.length < 8} onClick={submit}>{t('common.create')}</button></>}>
      <div className="form-grid">
        {F({ k: 'name_ar', label: t('st.nameAr') })}
        {F({ k: 'name_en', label: t('st.nameEn'), ltr: true })}
        <div className="field"><label htmlFor="city">{t('common.city')}</label><select id="city" className="input select" value={f.city} onChange={up('city')}>{['طرابلس', 'بنغازي', 'مصراتة', 'الزاوية', 'سبها', 'زليتن', 'الخمس', 'البيضاء', 'طبرق', 'سرت'].map((c) => <option key={c}>{c}</option>)}</select></div>
        {F({ k: 'phone', label: t('common.phone'), ltr: true })}
        {F({ k: 'address', label: t('st.address'), full: true })}
        {F({ k: 'lat', label: t('st.lat'), ltr: true })}
        {F({ k: 'lng', label: t('st.lng'), ltr: true })}
        {F({ k: 'commercial_reg_no', label: t('st.cr'), ltr: true })}
        {F({ k: 'commission', label: `${t('st.commission')} (%)`, type: 'number', ltr: true, placeholder: String(defaultBp / 100) })}
        <div className="full" style={{ borderTop: '1px solid var(--line)', paddingTop: 14 }}><span className="muted" style={{ fontSize: 12.5 }}>{t('st.ownerNote')}</span></div>
        {F({ k: 'owner_name', label: t('st.ownerName') })}
        {F({ k: 'owner_phone', label: t('st.ownerPhone'), ltr: true })}
        {F({ k: 'owner_password', label: t('st.ownerPassword'), type: 'password' })}
        <label className="switch" style={{ alignSelf: 'end', height: 36 }}><input type="checkbox" checked={f.activate} onChange={up('activate')} />{t('st.activateNow')}</label>
      </div>
      {f.activate && <div style={{ borderTop: '1px solid var(--line)', marginTop: 16, paddingTop: 14 }}><h4 className="section-title">{t('ap.subscription')}</h4><PaymentFields plans={plans} pay={paid} setPay={setPay} /></div>}
    </Modal>
  )
}
