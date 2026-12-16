import { useEffect, useState } from 'react'
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom'
import { BadgeCheck, BarChart3, Boxes, FlaskConical, LayoutDashboard, LogOut, Menu, Package, Settings, Store, Truck, UserPlus, Users } from 'lucide-react'
import { useI18n } from '../i18n'
import { auth, isMock } from '../api/client'
import { useApi } from '../hooks'
import { Toaster } from './ui'
import Bell from './Bell'

export default function Layout() {
  const { t, lang, setLang } = useI18n()
  const [open, setOpen] = useState(false)
  const nav = useNavigate()
  const loc = useLocation()
  const pending = useApi('/admin/stores', { status: 'pending', per_page: 1 }).meta?.total

  const { meta: joinMeta, reload: reloadJoining } = useApi('/admin/applications', { status: 'open', per_page: 1 }, { poll: 60000 })
  const joining = joinMeta?.total
  useEffect(() => { reloadJoining(true) }, [loc.pathname, reloadJoining])

  const groups = [
    { label: null, items: [['/', LayoutDashboard, 'overview']] },
    { label: t('navGroups.ops'), items: [['/orders', Package, 'orders'], ['/fleet', Truck, 'fleet'], ['/stores', Store, 'stores', pending]] },
    { label: t('navGroups.platform'), items: [['/applications', UserPlus, 'applications', joining], ['/subscriptions', BadgeCheck, 'subscriptions'], ['/users', Users, 'users'], ['/catalog', Boxes, 'catalog'], ['/finance', BarChart3, 'finance'], ['/settings', Settings, 'settings']] },
  ]
  const current = groups.flatMap((g) => g.items).find(([p]) => (p === '/' ? loc.pathname === '/' : loc.pathname.startsWith(p)))

  return (
    <div className={`shell ${open ? 'nav-open' : ''}`}>
      <aside className="sidebar">
        <div className="brand">
          <img src="/logo.svg" alt="" />
          <div><b>{t('brand')}</b><span>{t('brandSub')}</span></div>
        </div>
        <nav className="nav" onClick={() => setOpen(false)}>
          {groups.map((g, gi) => (
            <div key={gi} style={{ display: 'contents' }}>
              {g.label && <div className="nav-group">{g.label}</div>}
              {g.items.map(([path, Icon, key, badge]) => (
                <NavLink key={path} to={path} end={path === '/'}>
                  <Icon />{t(`nav.${key}`)}{badge ? <span className="pill">{badge}</span> : null}
                </NavLink>
              ))}
            </div>
          ))}
        </nav>
        <div className="side-foot">
          <div className="avatar">ر</div>
          <div className="who"><b>إدارة منصة رابش</b><span className="mono">admin@rabbish.ly</span></div>
          <button className="icon-btn" title={t('common.logout')} aria-label={t('common.logout')} onClick={() => { auth.clear(); nav('/login') }}><LogOut size={17} /></button>
        </div>
      </aside>
      <div className="main">
        <header className="topbar">
          <button className="icon-btn mobile-bar" onClick={() => setOpen((o) => !o)} aria-label="menu"><Menu size={20} /></button>
          <span className="crumbs">{t('brand')} / {current ? t(`nav.${current[2]}`) : ''}</span>
          <div className="spacer" />
          {isMock && <span className="demo-chip"><FlaskConical size={14} />{t('common.demo')}</span>}
          <Bell />
          <div className="lang-toggle" role="group" aria-label="language">
            <button className={lang === 'ar' ? 'on' : ''} onClick={() => setLang('ar')}>العربية</button>
            <button className={lang === 'en' ? 'on' : ''} onClick={() => setLang('en')}>English</button>
          </div>
        </header>
        <main className="content"><Outlet /></main>
      </div>
      <Toaster />
    </div>
  )
}
