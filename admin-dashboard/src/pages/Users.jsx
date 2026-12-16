import { useState } from 'react'
import { Check, Minus, Search } from 'lucide-react'
import { api } from '../api/client'
import { useApi, useDebounced } from '../hooks'
import { useI18n } from '../i18n'
import { attempt, Card, DataTable, PageHead, Pager, Seg, StatusBadge, TableState } from '../components/ui'

// Mirrors backend/config/rabbish.php → store_permissions
const MATRIX = {
  owner: ['*'],
  manager: ['dashboard.view', 'inventory.view', 'inventory.manage', 'orders.view', 'orders.manage', 'deliveries.assign', 'fleet.view', 'fleet.manage', 'finance.view', 'staff.manage', 'support.reply'],
  inventory: ['dashboard.view', 'inventory.view', 'inventory.manage', 'orders.view'],
  sales: ['dashboard.view', 'inventory.view', 'orders.view', 'orders.manage', 'deliveries.assign', 'fleet.view', 'support.reply'],
}
const PERMS = ['dashboard.view', 'inventory.view', 'inventory.manage', 'orders.view', 'orders.manage', 'deliveries.assign', 'fleet.view', 'fleet.manage', 'finance.view', 'staff.manage', 'store.settings', 'support.reply']

export default function Users() {
  const { t, L, num, ago } = useI18n()
  const [type, setType] = useState('customer')
  const [q, setQ] = useState('')
  const dq = useDebounced(q)
  const [page, setPage] = useState(1)
  const { data, meta, loading, error, reload } = useApi(type === 'perms' ? null : '/admin/users', { type, q: dq, page, per_page: 15 })

  const toggle = async (u) => {
    if (await attempt(() => api.put(`/admin/users/${u.id}/status`, { status: u.status === 'active' ? 'suspended' : 'active' }), t('common.saved'))) reload()
  }

  return (
    <>
      <PageHead title={t('us.title')} sub={t('us.sub')} />
      <div className="filters">
        <Seg value={type} onChange={(v) => { setType(v); setPage(1) }} options={[{ value: 'customer', label: t('us.customers') }, { value: 'store_staff', label: t('us.staff') }, { value: 'driver', label: t('us.drivers') }, { value: 'perms', label: t('us.perms') }]} />
        {type !== 'perms' && <div className="search"><Search /><input className="input" placeholder={t('common.search')} value={q} onChange={(e) => { setQ(e.target.value); setPage(1) }} /></div>}
      </div>

      {type === 'perms' ? (
        <Card title={t('us.perms')} sub={t('us.permsSub')} bodyClass="table-wrap">
          <table className="t matrix" style={{ marginTop: 12 }}>
            <thead><tr><th /> {Object.keys(MATRIX).map((r) => <th key={r} className="c">{t(`roles.${r}`)}</th>)}</tr></thead>
            <tbody>{PERMS.map((p) => (
              <tr key={p}><td>{t(`perms.${p}`)} <span className="mono muted">{p}</span></td>
                {Object.entries(MATRIX).map(([r, ps]) => { const y = ps.includes('*') || ps.includes(p); return <td key={r} className={`c ${y ? 'yes' : 'no'}`} aria-label={y ? t('common.yes') : t('common.no')}>{y ? <Check size={16} /> : <Minus size={16} />}</td> })}
              </tr>))}</tbody>
          </table>
        </Card>
      ) : (
        <Card bodyClass="table-wrap">
          <DataTable>
            <thead><tr><th>{t('common.name')}</th><th>{t('common.phone')}</th>{type !== 'customer' && <th>{t('common.store')}</th>}{type === 'store_staff' && <th>{t('us.role')}</th>}{type === 'customer' && <th className="num">{t('us.ordersCount')}</th>}<th>{t('us.lastLogin')}</th><th>{t('common.status')}</th><th /></tr></thead>
            <TableState loading={loading && !data} error={error} empty={data?.length === 0} cols={7} />
            {data?.length > 0 && <tbody>{data.map((u) => (
              <tr key={`${u.type}-${u.id}`}>
                <td><b style={{ fontWeight: 500 }}>{u.name}</b></td>
                <td className="mono">{u.phone}</td>
                {type !== 'customer' && <td>{L(u.staff?.store ?? u.driver?.store, 'name')}</td>}
                {type === 'store_staff' && <td><span className="tag">{t(`roles.${u.staff.role}`)}</span></td>}
                {type === 'customer' && <td className="num">{num(u.orders_count)}</td>}
                <td className="muted">{u.last_login_at ? ago(u.last_login_at) : '—'}</td>
                <td><StatusBadge status={u.status} /></td>
                <td style={{ textAlign: 'end' }}>{u.staff?.role !== 'owner' && <button className={`btn sm ${u.status === 'active' ? 'danger' : 'good'}`} onClick={() => toggle(u)}>{u.status === 'active' ? t('us.suspend') : t('us.activate')}</button>}</td>
              </tr>))}</tbody>}
          </DataTable>
          <Pager meta={meta} onPage={setPage} />
        </Card>
      )}
    </>
  )
}
