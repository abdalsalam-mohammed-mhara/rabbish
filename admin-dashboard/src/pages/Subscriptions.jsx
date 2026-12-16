import { useState } from 'react'
import { BadgeCheck, Banknote, CalendarClock, Pencil, Plus, RefreshCw, Trash2 } from 'lucide-react'
import { api } from '../api/client'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'
import { Card, DataTable, Kpi, Modal, PageHead, Pager, Seg, TableState, toast } from '../components/ui'
import { SubscribeModal } from '../components/payment'

export default function Subscriptions() {
  const { t, L, num, money } = useI18n()
  const [tab, setTab] = useState('subs')
  const [status, setStatus] = useState('active')
  const [audience, setAudience] = useState('')
  const [page, setPage] = useState(1)
  const list = useApi('/admin/subscriptions', { status, audience, page, per_page: 15 })
  const plans = useApi('/admin/plans')
  const [renewing, setRenewing] = useState(null)
  const [editing, setEditing] = useState(null)
  const m = list.meta || {}

  return (
    <>
      <PageHead title={t('su.title')} sub={t('su.sub')}>
        {tab === 'plans' && <button className="btn accent" onClick={() => setEditing({})}><Plus />{t('su.addPlan')}</button>}
      </PageHead>
      <div className="grid g-3" style={{ marginBottom: 16 }}>
        <Kpi icon={BadgeCheck} label={t('su.active')} value={num(m.active)} />
        <Kpi icon={CalendarClock} label={t('su.expiring')} value={num(m.expiring)} />
        <Kpi icon={Banknote} label={t('su.revenue')} value={money(m.revenue_month)} />
      </div>
      <div className="tabs">
        <button className={tab === 'subs' ? 'on' : ''} onClick={() => setTab('subs')}>{t('su.tabSubs')}</button>
        <button className={tab === 'plans' ? 'on' : ''} onClick={() => setTab('plans')}>{t('su.tabPlans')}</button>
      </div>
      {tab === 'subs' ? (
        <>
          <div className="filters">
            <Seg value={status} onChange={(v) => { setStatus(v); setPage(1) }} options={['active', 'expiring', 'expired', 'cancelled', ''].map((s) => ({ value: s, label: s ? t(`su.s_${s}`) : t('common.all') }))} />
            <Seg value={audience} onChange={(v) => { setAudience(v); setPage(1) }} options={['', 'store', 'driver'].map((k) => ({ value: k, label: k ? t(`su.${k}s`) : t('common.all') }))} />
          </div>
          <SubsTable list={list} onPage={setPage} onRenew={setRenewing} />
        </>
      ) : <PlansTable plans={plans} onEdit={setEditing} />}
      {renewing && (
        <SubscribeModal title={`${t('su.renew')} — ${renewing.store ? L(renewing.store, 'name') : renewing.driver?.user?.name}`} action={t('su.renew')} hint={t('su.renewHint')}
          audience={renewing.store ? 'store' : 'driver'} planId={renewing.plan_id}
          send={(body) => api.post('/admin/subscriptions', { ...body, ...(renewing.store ? { store_id: renewing.store_id } : { driver_id: renewing.driver_id }) })}
          onClose={() => setRenewing(null)} onDone={() => { setRenewing(null); list.reload(); toast(t('common.saved')) }} />
      )}
      {editing && <PlanModal plan={editing} onClose={() => setEditing(null)} onDone={() => { setEditing(null); plans.reload(); toast(t('common.saved')) }} />}
    </>
  )
}

function SubsTable({ list, onPage, onRenew }) {
  const { t, L, num, money, date } = useI18n()
  const cancel = async (s) => {
    if (!window.confirm(t('su.confirmCancel'))) return
    try { await api.post(`/admin/subscriptions/${s.id}/cancel`); toast(t('common.saved')); list.reload() } catch (e) { toast(e.message, true) }
  }
  return (
    <Card bodyClass="table-wrap">
      <DataTable>
        <thead><tr><th>{t('su.subscriber')}</th><th>{t('su.plan')}</th><th>{t('su.period')}</th><th className="num">{t('su.left')}</th><th className="num">{t('su.paid')}</th><th>{t('common.status')}</th><th /></tr></thead>
        <TableState loading={list.loading && !list.data} error={list.error} empty={list.data?.length === 0} cols={7} />
        {list.data?.length > 0 && (
          <tbody>
            {list.data.map((s) => {
              const ended = s.status === 'active' && new Date(s.ends_at) <= new Date()
              const state = ended ? 'expired' : s.status === 'active' && s.days_left <= 7 ? 'expiring' : s.status
              return (
                <tr key={s.id}>
                  <td className="primary-cell"><b>{s.store ? L(s.store, 'name') : s.driver?.user?.name}</b><span className="mono" dir="ltr">{s.store?.phone ?? s.driver?.user?.phone}</span></td>
                  <td>{L(s.plan, 'name')}</td>
                  <td>{date(s.starts_at)} – {date(s.ends_at)}</td>
                  <td className="num">{s.status === 'active' ? num(s.days_left) : '—'}</td>
                  <td className="num">{money(s.amount_paid)}</td>
                  <td><span className={`badge ${{ active: 'good', expiring: 'warn', expired: 'bad', cancelled: '' }[state]}`}>{t(`su.s_${state}`)}</span></td>
                  <td className="row-actions">
                    <button className="btn sm" onClick={() => onRenew(s)}><RefreshCw />{t('su.renew')}</button>
                    {s.status === 'active' && !ended && <button className="btn sm danger" onClick={() => cancel(s)}>{t('su.cancel')}</button>}
                  </td>
                </tr>
              )
            })}
          </tbody>
        )}
      </DataTable>
      <Pager meta={list.meta} onPage={onPage} />
    </Card>
  )
}

function PlansTable({ plans, onEdit }) {
  const { t, L, num, money } = useI18n()
  const remove = async (p) => {
    if (!window.confirm(t('su.confirmDelete'))) return
    try { await api.del(`/admin/plans/${p.id}`); plans.reload() } catch (e) { toast(e.message, true) }
  }
  const limit = (p, k) => (p.audience === 'driver' ? '—' : p[k] ? num(p[k]) : t('su.unlimited'))
  return (
    <Card bodyClass="table-wrap">
      <DataTable>
        <thead><tr><th>{t('su.plan')}</th><th>{t('su.for')}</th><th className="num">{t('su.price')}</th><th className="num">{t('su.duration')}</th><th className="num">{t('su.maxParts')}</th><th className="num">{t('su.maxDrivers')}</th><th>{t('common.status')}</th><th /></tr></thead>
        <TableState loading={plans.loading && !plans.data} error={plans.error} empty={plans.data?.length === 0} cols={8} />
        {plans.data?.length > 0 && (
          <tbody>
            {plans.data.map((p) => (
              <tr key={p.id}>
                <td className="primary-cell"><b>{L(p, 'name')}</b><span>{L(p, 'description')}</span></td>
                <td>{t(`ap.kind_${p.audience}`)}</td>
                <td className="num">{money(p.price)}</td>
                <td className="num">{num(p.duration_days)} {t('common.days')}</td>
                <td className="num">{limit(p, 'max_parts')}</td>
                <td className="num">{limit(p, 'max_drivers')}</td>
                <td><span className={`badge ${p.is_active ? 'good' : ''}`}>{t(p.is_active ? 'cat.active' : 'cat.inactive')}</span></td>
                <td className="row-actions">
                  <button className="btn sm" onClick={() => onEdit(p)}><Pencil />{t('common.edit')}</button>
                  <button className="btn sm ghost" aria-label={t('su.delete')} title={t('su.delete')} onClick={() => remove(p)}><Trash2 /></button>
                </td>
              </tr>
            ))}
          </tbody>
        )}
      </DataTable>
    </Card>
  )
}

function PlanModal({ plan, onClose, onDone }) {
  const { t } = useI18n()
  const isNew = !plan.id
  const [f, setF] = useState({
    audience: 'store', name_ar: '', name_en: '', description_ar: '', description_en: '', duration_days: 30, is_active: true, sort: 0, ...plan,
    price: isNew ? '' : plan.price / 1000, max_parts: plan.max_parts ?? '', max_drivers: plan.max_drivers ?? '',
  })
  const [errors, setErrors] = useState({})
  const [busy, setBusy] = useState(false)
  const up = (k) => (e) => setF({ ...f, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value })
  const limit = (v) => (f.audience === 'driver' || v === '' ? null : +v)
  const submit = async () => {
    setBusy(true)
    const body = {
      name_ar: f.name_ar, name_en: f.name_en, description_ar: f.description_ar || null, description_en: f.description_en || null,
      price: Math.round(+f.price * 1000), duration_days: +f.duration_days, max_parts: limit(f.max_parts), max_drivers: limit(f.max_drivers), is_active: f.is_active, sort: +f.sort,
    }
    try {
      await (isNew ? api.post('/admin/plans', { ...body, audience: f.audience }) : api.put(`/admin/plans/${plan.id}`, body))
      onDone()
    } catch (e) { setErrors(e.errors || { name_ar: [e.message] }) } finally { setBusy(false) }
  }
  const field = (k, label, { full, ...rest } = {}) => (
    <div className={`field ${full ? 'full' : ''}`}><label htmlFor={`p-${k}`}>{label}</label><input id={`p-${k}`} className="input" value={f[k] ?? ''} onChange={up(k)} {...rest} />{errors[k] && <span className="err">{errors[k][0]}</span>}</div>
  )
  const number = { type: 'number', min: 1, dir: 'ltr' }
  return (
    <Modal title={isNew ? t('su.addPlan') : f.name_ar} onClose={onClose}
      footer={<><button className="btn ghost" onClick={onClose}>{t('common.cancel')}</button><button className="btn primary" disabled={busy || !f.name_ar || !f.name_en || f.price === ''} onClick={submit}>{t('common.save')}</button></>}>
      <div className="form-grid">
        {isNew && <div className="field full"><label htmlFor="p-aud">{t('su.for')}</label><select id="p-aud" className="input select" value={f.audience} onChange={up('audience')}><option value="store">{t('ap.kind_store')}</option><option value="driver">{t('ap.kind_driver')}</option></select></div>}
        {field('name_ar', t('st.nameAr'))}
        {field('name_en', t('st.nameEn'), { dir: 'ltr' })}
        {field('description_ar', t('su.descAr'), { full: true })}
        {field('description_en', t('su.descEn'), { full: true, dir: 'ltr' })}
        {field('price', `${t('su.price')} (${t('common.lyd')})`, { ...number, min: 0 })}
        {field('duration_days', `${t('su.duration')} (${t('common.days')})`, number)}
        {f.audience === 'store' && field('max_parts', t('su.maxParts'), { ...number, placeholder: t('su.unlimited') })}
        {f.audience === 'store' && field('max_drivers', t('su.maxDrivers'), { ...number, placeholder: t('su.unlimited') })}
        <label className="switch full"><input type="checkbox" checked={f.is_active} onChange={up('is_active')} />{t('su.planActive')}</label>
      </div>
    </Modal>
  )
}
