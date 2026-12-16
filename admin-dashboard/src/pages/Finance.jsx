import { useState } from 'react'
import { Banknote, Percent, Receipt, Truck } from 'lucide-react'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'
import { BarChart } from '../components/charts'
import { Card, DataTable, Kpi, PageHead, Seg, TableState } from '../components/ui'

const iso = (d) => d.toISOString().slice(0, 10)
const RANGES = { '30d': 30, '90d': 90, '180d': 180 }

export default function Finance() {
  const { t, L, money, amount, compactMoney, num, date } = useI18n()
  const [range, setRange] = useState('180d')
  const params = { from: iso(new Date(Date.now() - RANGES[range] * 86400000)), to: iso(new Date()) }
  const { data: s } = useApi('/admin/finance/summary', params)
  const stores = useApi('/admin/finance/stores', params)
  const totalSales = stores.data?.reduce((a, r) => a + r.sales, 0) || 1

  return (
    <>
      <PageHead title={t('fi.title')} sub={t('fi.sub')}>
        <Seg value={range} onChange={setRange} options={Object.keys(RANGES).map((k) => ({ value: k, label: `${RANGES[k]} ${t('common.days')}` }))} />
      </PageHead>
      <div className="grid g-4">
        <Kpi hero icon={Receipt} label={t('fi.gmv')} value={s ? amount(s.gmv) : '…'} unit={t('common.lyd')} />
        <Kpi icon={Banknote} label={t('fi.sales')} value={s ? amount(s.sales) : '…'} unit={t('common.lyd')} />
        <Kpi icon={Truck} label={t('fi.delivery')} value={s ? amount(s.delivery_fees) : '…'} unit={t('common.lyd')} />
        <Kpi icon={Percent} label={t('fi.commission')} value={s ? amount(s.commission) : '…'} unit={t('common.lyd')}>
          {s && <div className="delta">{t('fi.aov')}: <b style={{ color: 'var(--text-1)' }}>{money(s.avg_order_value)}</b></div>}
        </Kpi>
      </div>
      <div style={{ height: 16 }} />
      <Card title={t('fi.monthly')} sub={t('fi.sales')}>
        {s && <BarChart height={240} color="var(--series-1)" label={t('fi.sales')} data={s.monthly.map((m) => ({ x: m.month, y: m.sales }))} format={(v, axis) => (axis ? compactMoney(v) : money(v))} xFormat={(x) => date(`${x}-01`, { month: 'short', year: '2-digit' })} />}
      </Card>
      <div style={{ height: 16 }} />
      <Card title={t('fi.byStore')} bodyClass="table-wrap">
        <DataTable style={{ marginTop: 12 }}>
          <thead><tr><th>{t('common.store')}</th><th>{t('common.city')}</th><th className="num">{t('st.orders')}</th><th className="num">{t('fi.sales')}</th><th className="num">{t('fi.share')}</th><th className="num">{t('fi.delivery')}</th><th className="num">{t('fi.rate')}</th><th className="num">{t('fi.commission')}</th></tr></thead>
          <TableState loading={stores.loading && !stores.data} error={stores.error} cols={8} />
          {stores.data && <tbody>
            {stores.data.map((r) => (
              <tr key={r.id}>
                <td>{L(r, 'name')}</td><td>{r.city}</td>
                <td className="num">{num(r.orders_count)}</td>
                <td className="num">{money(r.sales)}</td>
                <td className="num"><span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}><span style={{ width: 60, height: 6, background: 'var(--grid)', borderRadius: 3, display: 'inline-block' }}><span style={{ display: 'block', height: 6, borderRadius: 3, width: `${(r.sales / totalSales) * 100}%`, background: 'var(--series-1)' }} /></span>{((r.sales / totalSales) * 100).toFixed(1)}%</span></td>
                <td className="num">{money(r.delivery_fees)}</td>
                <td className="num muted">{num(r.commission_rate_bp / 100)}%</td>
                <td className="num"><b style={{ fontWeight: 600 }}>{money(r.commission)}</b></td>
              </tr>
            ))}
          </tbody>}
        </DataTable>
      </Card>
    </>
  )
}
