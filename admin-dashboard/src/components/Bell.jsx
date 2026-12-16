import { useEffect, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Bell as BellIcon } from 'lucide-react'
import { api } from '../api/client'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'

/** Admin inbox: new join requests, account deletion requests… */
export default function Bell() {
  const { t, ago } = useI18n()
  const nav = useNavigate()
  const { data, meta, reload } = useApi('/admin/notifications', { per_page: 12 }, { poll: 30000 })
  const [open, setOpen] = useState(false)
  const box = useRef(null)
  const items = data || []
  const unread = meta?.unread ?? items.filter((n) => !n.read_at).length

  useEffect(() => {
    const close = (e) => { if (!box.current?.contains(e.target)) setOpen(false) }
    document.addEventListener('mousedown', close)
    return () => document.removeEventListener('mousedown', close)
  }, [])

  const pick = async (n) => {
    setOpen(false)
    if (n.data?.application_id) nav(`/applications/${n.data.application_id}`)
    if (!n.read_at) { await api.post(`/admin/notifications/${n.id}/read`).catch(() => {}); reload(true) }
  }
  return (
    <div className="bell" ref={box}>
      <button className="icon-btn" aria-label={t('common.notifications')} aria-expanded={open} onClick={() => setOpen(!open)}>
        <BellIcon size={18} />{unread > 0 && <i>{unread > 9 ? '9+' : unread}</i>}
      </button>
      {open && (
        <div className="bell-menu">
          <b className="bell-title">{t('common.notifications')}</b>
          {items.length === 0 && <div className="empty">{t('common.empty')}</div>}
          {items.map((n) => (
            <button key={n.id} className={n.read_at ? '' : 'new'} onClick={() => pick(n)}><b>{n.title}</b><span>{n.body}</span><time>{ago(n.created_at)}</time></button>
          ))}
        </div>
      )}
    </div>
  )
}
