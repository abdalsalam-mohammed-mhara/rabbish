import { Link, useNavigate } from 'react-router-dom'
import { Banknote, Package, Percent, Truck } from 'lucide-react'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'
import { AreaChart, BarChart, HBars } from '../components/charts'
import { Card, DataTable, Kpi, PageHead, StatusBadge } from '../components/ui'

const STATUS_ORDER = ['pending', 'accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed', 'cancelled', 'rejected', 'returned']
const STATUS_COLOR = { pending: '#c98a12', accepted: '#5b8fd9', preparing: '#3f77c9', ready_for_delivery: '#2a62b8', out_for_delivery: '#e2611d', delivered: '#2ea37a', completed: '#12805c', cancelled: '#c9c6bf', rejected: '#d96b6b', returned: '#a63a3a' }
const pct = (a, b) => (b ? ((a - b) / b) * 100 : null)

export default function Overview() {
  const { t, num, money, amount, compactMoney, L, ago, date } = useI18n()
  const nav = useNavigate()
  const { data, loading } = useApi('/admin/overview')

  if (loading || !data) return <><PageHead title={t('ov.title')} sub={t('ov.sub')} /><div className="grid g-4">{[0, 1, 2, 3].map((i) => <div key={i} className="card kpi"><div className="skeleton" style={{ width: '50%' }} /><div className="skeleton" style={{ width: '70%', height: 26 }} /></div>)}</div></>

  const T = data.totals
  const statusTotal = Object.values(data.orders_by_status).reduce((a, b) => a + b, 0)

  return (
    <>
      <PageHead title={t('ov.title')} sub={t('ov.sub')} />

      <div className="grid g-4">
        <Kpi hero icon={Banknote} label={t('ov.revenue30')} value={amount(T.revenue_30d ?? T.revenue)} unit={t('common.lyd')} delta={pct(T.revenue_30d, T.revenue_prev_30d)} deltaLabel={t('ov.vsPrev')} />
        <Kpi icon={Package} label={t('ov.orders30')} value={num(T.orders_30d ?? T.orders)} delta={pct(T.orders_30d, T.orders_prev_30d)} deltaLabel={t('ov.vsPrev')} />
        <Kpi icon={Percent} label={t('ov.commission')} value={amount(T.commission)} unit={t('common.lyd')} />
        <Kpi icon={Truck} label={t('ov.activeDeliveries')} value={num(T.active_deliveries)}>
          <Link to="/fleet" className="delta" style={{ color: 'var(--accent-ink)' }}>{t('fl.live')} ←</Link>
        </Kpi>
      </div>

      <div className="card mini-stats" style={{ marginTop: 16 }}>
        <div><span>{t('ov.stores')}</span><b>{num(T.stores)}</b>{T.stores_pending > 0 && <Link to="/stores?status=pending"><em>{num(T.stores_pending)} {t('ov.pending')}</em></Link>}</div>
        <div><span>{t('nav.applications')}</span><b>{num(T.applications_open)}</b>{T.applications_open > 0 && <Link to="/applications"><em>{t('ov.reviewPending')}</em></Link>}</div>
        <div><span>{t('ov.customers')}</span><b>{num(T.customers)}</b></div>
        <div><span>{t('ov.drivers')}</span><b>{num(T.drivers)}</b></div>
        <div><span>{t('ov.vehicles')}</span><b>{num(T.vehicles)}</b></div>
        <div><span>{t('ov.parts')}</span><b>{num(T.parts)}</b></div>
      </div>

      <div className="grid g-main" style={{ marginTop: 16 }}>
        <Card title={t('ov.revenueTrend')} sub={t('ov.sub')}>
          <AreaChart label={t('fi.sales')} data={data.daily.map((d) => ({ x: d.day, y: d.revenue }))} format={(v, axis) => (axis ? compactMoney(v) : money(v))} />
        </Card>
        <Card title={t('ov.byStatus')} sub={`${num(statusTotal)} ${t('nav.orders')}`}>
          <div className="statusbar" role="img" aria-label={t('ov.byStatus')}>
            {STATUS_ORDER.filter((s) => data.orders_by_status[s]).map((s) => (
              <div key={s} title={`${t(`status.${s}`)}: ${num(data.orders_by_status[s])}`} style={{ flex: data.orders_by_status[s], background: STATUS_COLOR[s] }} />
            ))}
          </div>
          <div className="legend" style={{ flexDirection: 'column', gap: 8 }}>
            {STATUS_ORDER.filter((s) => data.orders_by_status[s]).map((s) => (
              <Link key={s} to={`/orders?status=${s}`} style={{ display: 'flex', justifyContent: 'space-between' }}>
                <span><i style={{ background: STATUS_COLOR[s] }} />{t(`status.${s}`)}</span>
                <span>{num(data.orders_by_status[s])} <span className="muted">· {((data.orders_by_status[s] / statusTotal) * 100).toFixed(1)}%</span></span>
              </Link>
            ))}
          </div>
        </Card>
      </div>

      <div className="grid g-2" style={{ marginTop: 16 }}>
        <Card title={t('ov.ordersTrend')}>
          <BarChart label={t('nav.orders')} data={data.daily.map((d) => ({ x: d.day, y: d.orders }))} format={(v) => num(Math.round(v))} xFormat={(x) => date(x, { day: 'numeric', month: 'numeric' })} />
        </Card>
        <Card title={t('ov.topStores')} sub={t('ov.revenue30')}>
          <HBars rows={data.top_stores.map((s) => ({ key: s.id, name: L(s, 'name'), value: s.revenue }))} format={(v) => money(v)} />
        </Card>
      </div>

      <Card title={t('ov.recent')} className="" bodyClass="table-wrap" actions={<Link className="btn sm" to="/orders">{t('common.view')}</Link>}>
        <DataTable style={{ marginTop: 12 }}>
          <thead><tr><th>{t('or.number')}</th><th>{t('common.store')}</th><th>{t('or.customer')}</th><th>{t('common.status')}</th><th className="num">{t('common.total')}</th><th>{t('or.placed')}</th></tr></thead>
          <tbody>
            {data.recent_orders.map((o) => (
              <tr key={o.id} className="click" onClick={() => nav(`/orders?open=${o.id}`)}>
                <td><span className="mono">{o.number}</span></td>
                <td>{L(o.store, 'name')}</td>
                <td>{o.customer.name}</td>
                <td><StatusBadge status={o.status} /></td>
                <td className="num">{money(o.total)}</td>
                <td className="muted">{ago(o.placed_at)}</td>
              </tr>
            ))}
          </tbody>
        </DataTable>
      </Card>
    </>
  )
}
