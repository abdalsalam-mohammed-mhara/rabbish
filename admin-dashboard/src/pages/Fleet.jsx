import { useEffect, useRef, useState } from 'react'
import L from 'leaflet'
import { Info, RefreshCw } from 'lucide-react'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'
import { Card, DataTable, initials, PageHead, Pager, Seg, StatusBadge, TableState } from '../components/ui'

const truckSvg = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M14 18V6a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2v11a1 1 0 0 0 1 1h2"/><path d="M15 18H9"/><path d="M19 18h2a1 1 0 0 0 1-1v-3.65a1 1 0 0 0-.22-.62l-3.48-4.35A1 1 0 0 0 17.52 8H14"/><circle cx="17" cy="18" r="2"/><circle cx="7" cy="18" r="2"/></svg>'
const storeSvg = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4"><path d="M3 9l1-5h16l1 5M4 9v11h16V9M9 20v-6h6v6"/></svg>'

export default function Fleet() {
  const { t } = useI18n()
  const [tab, setTab] = useState('live')
  return (
    <>
      <PageHead title={t('fl.title')} sub={t('fl.sub')}>
        <Seg value={tab} onChange={setTab} options={[{ value: 'live', label: t('fl.live') }, { value: 'vehicles', label: t('fl.vehicles') }, { value: 'drivers', label: t('fl.drivers') }]} />
      </PageHead>
      {tab === 'live' && <LiveMap />}
      {tab === 'vehicles' && <Vehicles />}
      {tab === 'drivers' && <Drivers />}
    </>
  )
}

function LiveMap() {
  const { t, L: loc, ago } = useI18n()
  const { data, reload } = useApi('/admin/fleet/live', {}, { poll: 15000 })
  const stores = useApi('/admin/stores', { status: 'active', per_page: 100 }).data
  const el = useRef(null)
  const map = useRef(null)
  const layer = useRef(null)
  const markers = useRef({})
  const [sel, setSel] = useState(null)

  useEffect(() => {
    map.current = L.map(el.current, { zoomControl: true, attributionControl: true }).setView([32.6, 15.5], 7)
    // Swap for Google Maps / Mapbox tiles in production (set the key in .env).
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', { attribution: '© OpenStreetMap contributors', maxZoom: 19, className: 'osm-tiles' }).addTo(map.current)
    layer.current = L.layerGroup().addTo(map.current)
    return () => map.current.remove()
  }, [])

  useEffect(() => {
    if (!stores || !map.current) return
    stores.forEach((s) => L.marker([s.lat, s.lng], { icon: L.divIcon({ className: '', html: `<div class="map-pin store">${storeSvg}</div>`, iconSize: [30, 30], iconAnchor: [15, 15] }) })
      .bindPopup(`<b>${loc(s, 'name')}</b><br>${s.city}`).addTo(map.current))
    if (stores.length) map.current.fitBounds(stores.map((s) => [s.lat, s.lng]), { padding: [40, 40] })
  }, [stores, loc])

  useEffect(() => {
    if (!data) return
    const seen = new Set()
    data.forEach((d) => {
      seen.add(d.id)
      const icon = L.divIcon({ className: '', html: `<div class="map-pin ${d.status}">${truckSvg}</div>`, iconSize: [30, 30], iconAnchor: [15, 30] })
      const html = `<b>${d.user.name}</b><br>${loc(d.store, 'name')}<br><span style="font-family:monospace">${d.vehicle?.plate_no ?? ''}</span>${d.deliveries?.length ? `<br>#${d.deliveries[0].order.number}` : ''}`
      if (markers.current[d.id]) markers.current[d.id].setLatLng([d.last_lat, d.last_lng]).setIcon(icon).setPopupContent(html)
      else markers.current[d.id] = L.marker([d.last_lat, d.last_lng], { icon }).bindPopup(html).addTo(layer.current)
    })
    Object.keys(markers.current).forEach((id) => { if (!seen.has(+id)) { layer.current.removeLayer(markers.current[id]); delete markers.current[id] } })
  }, [data, loc])

  const focus = (d) => { setSel(d.id); map.current.flyTo([d.last_lat, d.last_lng], 14, { duration: 0.8 }); markers.current[d.id]?.openPopup() }
  const onDelivery = data?.filter((d) => d.status === 'on_delivery').length ?? 0

  return (
    <div className="grid g-main" style={{ gridTemplateColumns: 'minmax(0, 2.4fr) minmax(280px, 1fr)' }}>
      <Card title={t('fl.live')} sub={t('fl.autoRefresh')} bodyClass="" actions={
        <div className="legend"><span><i style={{ background: 'var(--accent)', borderRadius: '50%' }} />{t('fl.onDelivery')}</span><span><i style={{ background: 'var(--good)', borderRadius: '50%' }} />{t('fl.available')}</span><span><i style={{ background: 'var(--ink-800)' }} />{t('common.store')}</span></div>
      }>
        <div style={{ height: 12 }} />
        <div ref={el} className="map" />
      </Card>
      <Card title={`${t('fl.activeNow')} · ${data?.length ?? 0}`} sub={`${onDelivery} ${t('fl.onDelivery')}`} bodyClass="" actions={<button className="icon-btn" style={{ color: 'var(--text-2)' }} onClick={() => reload()} aria-label={t('common.refresh')}><RefreshCw size={16} /></button>}>
        <div style={{ display: 'flex', gap: 8, padding: '10px 16px', fontSize: 12, color: 'var(--text-3)', borderBottom: '1px solid var(--line)', marginTop: 12 }}><Info size={14} style={{ flex: 'none', marginTop: 2 }} />{t('fl.note')}</div>
        <div className="driver-list">
          {data?.sort((a, b) => (a.status === 'on_delivery' ? -1 : 1) - (b.status === 'on_delivery' ? -1 : 1)).map((d) => (
            <div key={d.id} className={`driver-row ${sel === d.id ? 'sel' : ''}`} onClick={() => focus(d)}>
              <div className="avatar" style={{ background: d.status === 'on_delivery' ? 'var(--accent)' : 'var(--ink-600)' }}>{initials(d.user.name)}</div>
              <div className="meta"><b>{d.user.name}</b>{loc(d.store, 'name')} · {ago(d.last_seen_at)}{d.deliveries?.[0] && <> · <span className="mono">{d.deliveries[0].order.number}</span></>}</div>
              <span className="plate">{d.vehicle?.plate_no}</span>
            </div>
          ))}
        </div>
      </Card>
    </div>
  )
}

function useStoreFilter() {
  const { t, L } = useI18n()
  const [storeId, setStoreId] = useState('')
  const stores = useApi('/admin/stores', { per_page: 100 }).data || []
  const el = (
    <select className="input select" value={storeId} onChange={(e) => setStoreId(e.target.value)} aria-label={t('common.store')}>
      <option value="">{t('common.store')}: {t('common.all')}</option>
      {stores.filter((s) => s.status !== 'pending').map((s) => <option key={s.id} value={s.id}>{L(s, 'name')}</option>)}
    </select>
  )
  return [storeId, el]
}

function Vehicles() {
  const { t, L, num, date } = useI18n()
  const [storeId, storeSelect] = useStoreFilter()
  const [status, setStatus] = useState('')
  const [page, setPage] = useState(1)
  const { data, meta, loading, error } = useApi('/admin/fleet/vehicles', { store_id: storeId, status, page, per_page: 15 })
  const today = new Date().toISOString().slice(0, 10)
  return (
    <>
      <div className="filters">
        {storeSelect}
        <Seg value={status} onChange={(v) => { setStatus(v); setPage(1) }} options={['', 'available', 'in_use', 'maintenance', 'out_of_service'].map((s) => ({ value: s, label: s ? t(`status.${s}`) : t('common.all') }))} />
      </div>
      <Card bodyClass="table-wrap">
        <DataTable>
          <thead><tr><th>{t('fl.plate')}</th><th>{t('fl.model')}</th><th>{t('fl.type')}</th><th>{t('common.store')}</th><th>{t('or.driver')}</th><th className="num">{t('fl.odometer')}</th><th>{t('fl.regExpiry')}</th><th className="num">{t('fl.issues')}</th><th>{t('common.status')}</th></tr></thead>
          <TableState loading={loading && !data} error={error} empty={data?.length === 0} cols={9} />
          {data?.length > 0 && <tbody>{data.map((v) => (
            <tr key={v.id}>
              <td><span className="plate">{v.plate_no}</span></td>
              <td className="primary-cell"><b>{v.make} {v.model}</b><span>{v.year} · {v.color}</span></td>
              <td>{t(`vtypes.${v.type}`)}</td>
              <td>{L(v.store, 'name')}</td>
              <td>{v.driver?.user?.name ?? <span className="muted">—</span>}</td>
              <td className="num">{num(v.odometer_km)} {t('common.km')}</td>
              <td>{v.registration_expiry < today ? <span className="badge bad">{t('fl.expired')}</span> : <span className="tabular">{date(v.registration_expiry)}</span>}</td>
              <td className="num">{v.open_issues_count ? <span className="badge warn">{num(v.open_issues_count)}</span> : <span className="muted">0</span>}</td>
              <td><StatusBadge status={v.status} /></td>
            </tr>))}</tbody>}
        </DataTable>
        <Pager meta={meta} onPage={setPage} />
      </Card>
    </>
  )
}

function Drivers() {
  const { t, L, num, ago } = useI18n()
  const [storeId, storeSelect] = useStoreFilter()
  const [page, setPage] = useState(1)
  const { data, meta, loading, error } = useApi('/admin/fleet/drivers', { store_id: storeId, page, per_page: 15 })
  return (
    <>
      <div className="filters">{storeSelect}</div>
      <Card bodyClass="table-wrap">
        <DataTable>
          <thead><tr><th>{t('common.name')}</th><th>{t('common.store')}</th><th>{t('fl.current')}</th><th className="num">{t('fl.delivered')}</th><th>{t('fl.lastSeen')}</th><th>{t('common.status')}</th></tr></thead>
          <TableState loading={loading && !data} error={error} empty={data?.length === 0} cols={6} />
          {data?.length > 0 && <tbody>{data.map((d) => (
            <tr key={d.id}>
              <td className="primary-cell"><b>{d.user.name}</b><span className="mono">{d.user.phone}</span></td>
              <td>{L(d.store, 'name')}</td>
              <td>{d.vehicle ? <span className="plate">{d.vehicle.plate_no}</span> : '—'}</td>
              <td className="num">{num(d.delivered_count)}</td>
              <td className="muted">{ago(d.last_seen_at)}</td>
              <td><StatusBadge status={d.status} /></td>
            </tr>))}</tbody>}
        </DataTable>
        <Pager meta={meta} onPage={setPage} />
      </Card>
    </>
  )
}
