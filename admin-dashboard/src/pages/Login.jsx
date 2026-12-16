import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { LogIn } from 'lucide-react'
import { api, auth, isMock } from '../api/client'
import { useI18n } from '../i18n'

export default function Login() {
  const { t, lang, setLang } = useI18n()
  const nav = useNavigate()
  const [form, setForm] = useState({ login: isMock ? 'admin@rabbish.ly' : '', password: isMock ? 'password' : '' })
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)

  const submit = async (e) => {
    e.preventDefault()
    setBusy(true); setError(null)
    try {
      const res = await api.post('/auth/login', { ...form, app: 'admin', device_name: 'admin-dashboard' })
      auth.set(res.data.token)
      nav('/', { replace: true })
    } catch (err) {
      setError(err.errors?.login?.[0] || err.message)
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="login">
      <div className="login-art">
        <div className="brand"><img src="/logo.svg" alt="" /><div><b>{t('brand')}</b><span>{t('brandSub')}</span></div></div>
        <h2>{t('login.tagline')}</h2>
        <div className="stats">
          <div><b>5</b>{t('ov.stores')}</div>
          <div><b>1,058</b>{t('ov.parts')}</div>
          <div><b>14</b>{t('ov.drivers')}</div>
        </div>
        <img className="gear" src="/logo.svg" alt="" />
      </div>
      <div className="login-form">
        <form onSubmit={submit}>
          <div className="lang-toggle" style={{ alignSelf: 'flex-end' }}>
            <button type="button" className={lang === 'ar' ? 'on' : ''} onClick={() => setLang('ar')}>العربية</button>
            <button type="button" className={lang === 'en' ? 'on' : ''} onClick={() => setLang('en')}>English</button>
          </div>
          <div>
            <h1>{t('login.title')}</h1>
            <p className="muted" style={{ margin: '6px 0 0' }}>{t('login.sub')}</p>
          </div>
          {error && <div className="alert" role="alert">{error}</div>}
          <div className="field">
            <label htmlFor="login">{t('login.email')}</label>
            <input id="login" className="input ltr" style={{ display: 'block' }} type="email" autoComplete="username" required value={form.login} onChange={(e) => setForm({ ...form, login: e.target.value })} />
          </div>
          <div className="field">
            <label htmlFor="password">{t('login.password')}</label>
            <input id="password" className="input" type="password" autoComplete="current-password" required value={form.password} onChange={(e) => setForm({ ...form, password: e.target.value })} />
          </div>
          <button className="btn primary" style={{ height: 42 }} disabled={busy}><LogIn />{t('login.submit')}</button>
          {isMock && <div className="hint-box">{t('login.hint')}</div>}
        </form>
      </div>
    </div>
  )
}
