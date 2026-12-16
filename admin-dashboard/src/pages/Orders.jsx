import { useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { Download, MapPin, Phone, Search, Truck, X } from 'lucide-react'
import { useApi, useDebounced } from '../hooks'
import { useI18n } from '../i18n'
import { Card, DataTable, Drawer, PageHead, Pager, StatusBadge, TableState } from '../components/ui'
import { api } from '../api/client'

const STATUSES = ['pending', 'accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed', 'cancelled', 'rejected', 'returned']

export default function Orders() {
  const { t, L, money, dateTime, num } = useI18n()
  const [sp, setSp] = useSearchParams()
  const [q, setQ] = useState('')
  const dq = useDebounced(q)
  const f = { status: sp.get('status') || '', store_id: sp.get('store_id') || '', driver_id: sp.get('driver_id') || '', from: sp.get('from') || '', to: sp.get('to') || '' }
  const [page, setPage] = useState(1)
  const params = { ...f, q: dq, page, per_page: 15 }
  const { data, meta, loading, error } = useApi('/admin/orders', params)
  const stores = useApi('/admin/stores', { per_page: 100 }).data || []
  const drivers = useApi('/admin/fleet/drivers', { per_page: 200, store_id: f.store_id }).data || []
  const openId = sp.get('open')

  const set = (k, v) => { const n = new URLSearchParams(sp); v ? n.set(k, v) : n.delete(k); if (k === 'store_id') n.delete('driver_id'); setSp(n); setPage(1) }
  const anyFilter = Object.values(f).some(Boolean) || q

  const exportCsv = async () => {
    const res = await api.get('/admin/orders', { ...params, page: 1, per_page: 5000 })
    const rows = [['number', 'store', 'customer', 'phone', 'status', 'subtotal_lyd', 'delivery_fee_lyd', 'total_lyd', 'placed_at'],
      ...res.data.map((o) => [o.number, o.store.name_en, o.customer.name, o.customer.phone, o.status, o.subtotal / 1000, o.delivery_fee / 1000, o.total / 1000, o.placed_at])]
    const blob = new Blob(['﻿' + rows.map((r) => r.map((c) => `"${String(c).replace(/"/g, '""')}"`).join(',')).join('\n')], { type: 'text/csv;charset=utf-8' })
    const a = Object.assign(document.createElement('a'), { href: URL.createObjectURL(blob), download: `rabbish-orders-${new Date().toISOString().slice(0, 10)}.csv` })
    a.click(); URL.revokeObjectURL(a.href)
  }

  return (
    <>
      <PageHead title={t('or.title')} sub={t('or.sub')}>
        <button className="btn" onClick={exportCsv}><Download />{t('or.export')}</button>
      </PageHead>

      <div className="filters">
        <div className="search"><Search /><input className="input" placeholder={`${t('or.number')}، ${t('or.customer')}…`} value={q} onChange={(e) => { setQ(e.target.value); setPage(1) }} /></div>
        <select className="select input" value={f.status} onChange={(e) => set('status', e.target.value)} aria-label={t('common.status')}>
          <option value="">{t('common.status')}: {t('common.all')}</option>
          {STATUSES.map((s) => <option key={s} value={s}>{t(`status.${s}`)}</option>)}
        </select>
        <select className="select input" value={f.store_id} onChange={(e) => set('store_id', e.target.value)} aria-label={t('common.store')}>
          <option value="">{t('common.store')}: {t('common.all')}</option>
          {stores.map((s) => <option key={s.id} value={s.id}>{L(s, 'name')}</option>)}
        </select>
        <select className="select input" value={f.driver_id} onChange={(e) => set('driver_id', e.target.value)} aria-label={t('or.driver')}>
          <option value="">{t('or.driver')}: {t('common.all')}</option>
          {drivers.map((d) => <option key={d.id} value={d.id}>{d.user.name}</option>)}
        </select>
        <input className="input" type="date" value={f.from} onChange={(e) => set('from', e.target.value)} aria-label={t('common.from')} />
        <input className="input" type="date" value={f.to} onChange={(e) => set('to', e.target.value)} aria-label={t('common.to')} />
        {anyFilter && <button className="btn ghost sm" onClick={() => { setSp({}); setQ('') }}><X />{t('common.reset')}</button>}
      </div>

      <Card bodyClass="table-wrap">
        <DataTable>
          <thead><tr><th>{t('or.number')}</th><th>{t('common.store')}</th><th>{t('or.customer')}</th><th>{t('or.items')}</th><th>{t('common.status')}</th><th>{t('or.driver')}</th><th className="num">{t('common.total')}</th><th>{t('or.placed')}</th></tr></thead>
          <TableState loading={loading && !data} error={error} empty={data?.length === 0} cols={8} />
          {data?.length > 0 && (
            <tbody>
              {data.map((o) => (
                <tr key={o.id} className="click" onClick={() => set('open', o.id)}>
                  <td><span className="mono">{o.number}</span></td>
                  <td>{L(o.store, 'name')}</td>
                  <td className="primary-cell"><b>{o.customer.name}</b><span className="mono">{o.customer.phone}</span></td>
                  <td className="muted">{num(o.items?.length ?? 1)}</td>
                  <td><StatusBadge status={o.status} /></td>
                  <td>{o.delivery?.driver?.user?.name ?? <span className="muted">—</span>}</td>
                  <td className="num">{money(o.total)}</td>
                  <td className="muted tabular">{dateTime(o.placed_at)}</td>
                </tr>
              ))}
            </tbody>
          )}
        </DataTable>
        <Pager meta={meta} onPage={setPage} />
      </Card>

      {openId && <OrderDrawer id={openId} onClose={() => set('open', '')} />}
    </>
  )
}

function OrderDrawer({ id, onClose }) {
  const { t, L, money, dateTime, num } = useI18n()
  const { data: o } = useApi(`/admin/orders/${id}`)

  return (
    <Drawer title={o ? <span className="mono" style={{ fontSize: 16 }}>{o.number}</span> : t('common.loading')} sub={o && `${L(o.store, 'name')} · ${dateTime(o.placed_at)}`} onClose={onClose} extra={o && <StatusBadge status={o.status} />}>
      {!o ? <div className="loading">{t('common.loading')}</div> : (
        <>
          {(o.cancel_reason || o.reject_reason) && <div className="alert">{t('or.reason')}: {o.cancel_reason || o.reject_reason}</div>}
          <section>
            <h4 className="section-title">{t('or.items')}</h4>
            <div className="line-items">
              {o.items.map((it, i) => <div key={i}><span>{L(it, 'title')} <span className="muted">× {num(it.quantity)}</span></span><span className="tabular">{money(it.line_total)}</span></div>)}
              <div><span className="muted">{t('or.subtotal')}</span><span className="tabular">{money(o.subtotal)}</span></div>
              <div><span className="muted">{t('or.fee')} · {num(o.delivery_distance_km)} {t('common.km')}</span><span className="tabular">{money(o.delivery_fee)}</span></div>
              <div className="sum"><span>{t('common.total')}</span><span className="tabular">{money(o.total)}</span></div>
            </div>
          </section>
          <section>
            <h4 className="section-title">{t('or.customer')}</h4>
            <dl className="kv">
              <dt>{t('common.name')}</dt><dd>{o.customer.name}</dd>
              <dt>{t('common.phone')}</dt><dd><a className="mono" href={`tel:${o.customer.phone}`}><Phone size={12} /> {o.customer.phone}</a></dd>
              <dt>{t('or.address')}</dt><dd><MapPin size={13} style={{ verticalAlign: -2 }} /> {o.address.city}، {o.address.district}</dd>
              <dt>{t('or.payment')}</dt><dd>{t('or.cod')} · <span className={`badge ${o.payment_status === 'paid' ? 'good' : 'warn'}`}>{t(`or.${o.payment_status}`)}</span></dd>
            </dl>
          </section>
          <section>
            <h4 className="section-title">{t('or.delivery')}</h4>
            {o.delivery ? (
              <dl className="kv">
                <dt>{t('or.driver')}</dt><dd><Truck size={13} style={{ verticalAlign: -2 }} /> {o.delivery.driver.user.name}</dd>
                <dt>{t('or.vehicle')}</dt><dd><span className="plate">{o.delivery.vehicle?.plate_no}</span></dd>
                <dt>{t('common.status')}</dt><dd><StatusBadge status={o.delivery.status} /></dd>
              </dl>
            ) : <p className="muted" style={{ margin: 0 }}>{t('or.noDelivery')}</p>}
          </section>
          <section>
            <h4 className="section-title">{t('or.timeline')}</h4>
            <ol className="timeline">
              {o.history.map((h) => <li key={h.id}><span className="dot" /><span>{t(`status.${h.to_status}`)}</span><time>{dateTime(h.created_at)}</time></li>)}
            </ol>
          </section>
        </>
      )}
    </Drawer>
  )
}
