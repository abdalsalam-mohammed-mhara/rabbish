import { useEffect, useState } from 'react'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'
import { Modal } from './ui'

/** Plan + payment fields shared by "approve application" and "renew subscription". */
export const emptyPayment = { plan_id: '', amount: '', payment_method: 'cash', payment_reference: '', note: '' }

export const paymentBody = (p) => ({
  plan_id: +p.plan_id,
  amount_paid: p.payment_method === 'free' ? 0 : Math.round(+p.amount * 1000),
  payment_method: p.payment_method,
  payment_reference: p.payment_reference || null,
  note: p.note || null,
})

export function PaymentFields({ plans, pay, setPay }) {
  const { t, L, money, num } = useI18n()
  const set = (k) => (e) => setPay({ ...pay, [k]: e.target.value })
  const plan = plans.find((p) => p.id === +pay.plan_id)
  const free = pay.payment_method === 'free'
  const pick = (e) => {
    const p = plans.find((x) => x.id === +e.target.value)
    setPay({ ...pay, plan_id: e.target.value, amount: p ? String(p.price / 1000) : '' })
  }
  return (
    <div className="form-grid">
      <div className="field full"><label htmlFor="pay-plan">{t('su.plan')}</label>
        <select id="pay-plan" className="input select" value={pay.plan_id} onChange={pick}>
          {!plan && <option value="">—</option>}
          {plans.map((p) => <option key={p.id} value={p.id}>{L(p, 'name')} — {money(p.price)} / {num(p.duration_days)} {t('common.days')}</option>)}
        </select>
        {plan && <span className="hint">{L(plan, 'description')}</span>}
      </div>
      <div className="field"><label htmlFor="pay-method">{t('su.method')}</label>
        <select id="pay-method" className="input select" value={pay.payment_method} onChange={set('payment_method')}>
          {['cash', 'bank_transfer', 'wallet', 'free'].map((m) => <option key={m} value={m}>{t(`su.m_${m}`)}</option>)}
        </select>
      </div>
      <div className="field"><label htmlFor="pay-amount">{t('su.amount')}</label><input id="pay-amount" className="input" type="number" min="0" dir="ltr" disabled={free} value={free ? '0' : pay.amount} onChange={set('amount')} /></div>
      <div className="field full"><label htmlFor="pay-ref">{t('su.reference')}</label><input id="pay-ref" className="input" dir="ltr" value={pay.payment_reference} onChange={set('payment_reference')} /></div>
    </div>
  )
}

/** Plan + payment dialog: approve a store, start a subscription or renew one. `send(body)` does the request. */
export function SubscribeModal({ title, action, audience, planId, hint, send, onClose, onDone }) {
  const { t, money } = useI18n()
  const { data, error } = useApi('/admin/plans')
  const [pay, setPay] = useState(emptyPayment)
  const [err, setErr] = useState(null)
  const [busy, setBusy] = useState(false)
  const plans = (data || []).filter((p) => p.audience === audience && p.is_active)
  // The list arrives after the dialog opens, so the first choice is made then.
  useEffect(() => {
    const p = plans.find((x) => x.id === planId) || plans[0]
    if (p) setPay((old) => (old.plan_id ? old : { ...old, plan_id: p.id, amount: String(p.price / 1000) }))
  }, [data]) // eslint-disable-line react-hooks/exhaustive-deps
  const submit = async () => {
    setBusy(true); setErr(null)
    try { await send(paymentBody(pay)); onDone() } catch (e) { setErr(e.message) } finally { setBusy(false) }
  }
  return (
    <Modal title={title} onClose={onClose}
      footer={<><button className="btn ghost" onClick={onClose}>{t('common.cancel')}</button><button className="btn primary" disabled={busy || !pay.plan_id} onClick={submit}>{action} · {money(paymentBody(pay).amount_paid)}</button></>}>
      {(err || error) && <div className="alert" role="alert">{err || error.message}</div>}
      <PaymentFields plans={plans} pay={pay} setPay={setPay} />
      {hint && <p className="muted small">{hint}</p>}
    </Modal>
  )
}
