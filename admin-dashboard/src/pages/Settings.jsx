import { useEffect, useState } from 'react'
import { Save } from 'lucide-react'
import { api } from '../api/client'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'
import { Card, PageHead, attempt } from '../components/ui'

export default function SettingsPage() {
  const { t } = useI18n()
  const { data } = useApi('/admin/settings')
  const [s, setS] = useState(null)
  const [busy, setBusy] = useState(false)
  useEffect(() => { if (data) setS(data) }, [data])
  if (!s) return <PageHead title={t('se.title')} sub={t('common.loading')} />

  const set = (k, v) => setS({ ...s, [k]: v })
  const lyd = (k) => ({ value: s[k] / 1000, onChange: (e) => set(k, Math.round(Number(e.target.value) * 1000)) })
  const n = (k) => ({ value: s[k], onChange: (e) => set(k, Number(e.target.value)) })
  const sw = (k) => ({ checked: !!s[k], onChange: (e) => set(k, e.target.checked) })
  const methods = s['payments.methods'] || []

  const save = async () => {
    setBusy(true)
    // The API takes nested keys (delivery.max_km → {delivery: {max_km}}).
    const body = {}
    Object.entries(s).forEach(([k, v]) => { const [a, b] = k.split('.'); (body[a] ??= {})[b] = v })
    await attempt(() => api.put('/admin/settings', body), t('common.saved'))
    setBusy(false)
  }

  return (
    <>
      <PageHead title={t('se.title')} sub={t('se.sub')}>
        <button className="btn primary" onClick={save} disabled={busy || !methods.length}><Save />{t('common.save')}</button>
      </PageHead>
      <div className="grid g-2" style={{ alignItems: 'start' }}>
        <div className="stack">
          <Card title={t('se.delivery')}>
            <div className="form-grid">
              <div className="field"><label>{t('se.maxKm')}</label><input className="input" type="number" dir="ltr" {...n('delivery.max_km')} /></div>
              <div className="field"><label>{t('se.attempts')}</label><input className="input" type="number" dir="ltr" min={1} max={5} {...n('delivery.max_attempts')} /></div>
              <div className="field"><label>{t('se.baseFee')}</label><input className="input" type="number" step="0.5" dir="ltr" {...lyd('delivery.default_base_fee')} /></div>
              <div className="field"><label>{t('se.perKm')}</label><input className="input" type="number" step="0.25" dir="ltr" {...lyd('delivery.default_per_km_fee')} /></div>
            </div>
          </Card>
          <Card title={t('se.orders')}>
            <div className="form-grid">
              <div className="field"><label>{t('se.reservation')}</label><input className="input" type="number" dir="ltr" {...n('orders.reservation_minutes')} /></div>
              <div className="field"><label>{t('se.commission')}</label><input className="input" type="number" step="0.5" dir="ltr" value={s['commission.default_bp'] / 100} onChange={(e) => set('commission.default_bp', Math.round(Number(e.target.value) * 100))} /></div>
              <div className="field full"><label>{t('se.methods')}</label>
                <div style={{ display: 'flex', gap: 18, flexWrap: 'wrap' }}>
                  {[['cash_on_delivery', t('or.cod')], ['card', t('se.card')], ['wallet', t('se.wallet')]].map(([m, label]) => (
                    <label key={m} className="switch"><input type="checkbox" checked={methods.includes(m)} onChange={(e) => set('payments.methods', e.target.checked ? [...methods, m] : methods.filter((x) => x !== m))} />{label}</label>
                  ))}
                </div>
              </div>
            </div>
          </Card>
          <Card title={t('se.notifications')}>
            <div className="stack" style={{ gap: 12 }}>
              <label className="switch"><input type="checkbox" {...sw('notifications.push_enabled')} />{t('se.push')}</label>
              <label className="switch"><input type="checkbox" {...sw('notifications.sms_enabled')} />{t('se.sms')}</label>
            </div>
          </Card>
        </div>
        <div className="stack">
          <Card title={t('se.policies')}>
            <div className="stack" style={{ gap: 14 }}>
              <div className="field"><label>{t('se.returnsAr')}</label><textarea className="input" rows={4} dir="rtl" value={s['policies.returns_ar'] ?? ''} onChange={(e) => set('policies.returns_ar', e.target.value)} /></div>
              <div className="field"><label>{t('se.returnsEn')}</label><textarea className="input" rows={4} dir="ltr" value={s['policies.returns_en'] ?? ''} onChange={(e) => set('policies.returns_en', e.target.value)} /></div>
            </div>
          </Card>
          <Card title={t('se.general')}>
            <div className="stack" style={{ gap: 14 }}>
              <div className="field"><label>{t('se.support')}</label><input className="input" dir="ltr" value={s['general.support_phone'] ?? ''} onChange={(e) => set('general.support_phone', e.target.value)} /></div>
              <label className="switch"><input type="checkbox" {...sw('general.maintenance_mode')} /><span>{t('se.maintenance')}<br /><span className="muted" style={{ fontSize: 12 }}>{t('se.maintenanceHint')}</span></span></label>
            </div>
          </Card>
        </div>
      </div>
    </>
  )
}
