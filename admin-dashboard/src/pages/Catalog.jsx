import { useState } from 'react'
import { Pencil, Plus } from 'lucide-react'
import { api } from '../api/client'
import { useApi } from '../hooks'
import { useI18n } from '../i18n'
import { attempt, Card, DataTable, Modal, PageHead, TableState, toast } from '../components/ui'

export default function Catalog() {
  const { t } = useI18n()
  const [tab, setTab] = useState('categories')
  const [editing, setEditing] = useState(null) // {resource, record}
  const res = useApi(`/admin/catalog/${tab}`)
  const makes = useApi('/admin/catalog/makes').data || []
  const cats = tab === 'categories' ? res.data || [] : []

  return (
    <>
      <PageHead title={t('cat.title')} sub={t('cat.sub')}>
        <button className="btn accent" onClick={() => setEditing({ resource: tab, record: {} })}><Plus />{t('cat.add')}</button>
      </PageHead>
      <div className="tabs" role="tablist">
        {['categories', 'makes', 'models'].map((k) => <button key={k} role="tab" className={tab === k ? 'on' : ''} onClick={() => setTab(k)}>{t(`cat.${k}`)}</button>)}
      </div>
      <Card bodyClass="table-wrap">
        <DataTable>
          {tab === 'categories' && <>
            <thead><tr><th>{t('st.nameAr')}</th><th>{t('st.nameEn')}</th><th className="num">{t('cat.count')}</th><th>{t('common.status')}</th><th /></tr></thead>
            <TableState loading={res.loading && !res.data} error={res.error} cols={5} />
            {res.data && <tbody>{cats.filter((c) => !c.parent_id).flatMap((p) => [p, ...cats.filter((c) => c.parent_id === p.id)]).map((c) => (
              <tr key={c.id} className={c.parent_id ? 'tree-child' : ''}>
                <td>{c.parent_id ? <span className="muted">└ </span> : null}<span style={{ fontWeight: c.parent_id ? 400 : 600 }}>{c.name_ar}</span></td>
                <td>{c.name_en}</td>
                <td className="num muted">{c.parent_id ? '' : c.children_count}</td>
                <td><span className={`badge ${c.is_active ? 'good' : ''}`}>{c.is_active ? t('cat.active') : t('cat.inactive')}</span></td>
                <td style={{ textAlign: 'end' }}><button className="btn sm ghost" onClick={() => setEditing({ resource: 'categories', record: c })}><Pencil />{t('common.edit')}</button></td>
              </tr>))}</tbody>}
          </>}
          {tab === 'makes' && <>
            <thead><tr><th>{t('st.nameEn')}</th><th>{t('st.nameAr')}</th><th>{t('cat.country')}</th><th className="num">{t('cat.models')}</th><th>{t('common.status')}</th><th /></tr></thead>
            <TableState loading={res.loading && !res.data} error={res.error} cols={6} />
            {res.data && <tbody>{res.data.map((m) => (
              <tr key={m.id}><td><b style={{ fontWeight: 600 }}>{m.name_en}</b></td><td>{m.name_ar}</td><td>{m.country}</td><td className="num">{m.models_count}</td>
                <td><span className={`badge ${m.is_active ? 'good' : ''}`}>{m.is_active ? t('cat.active') : t('cat.inactive')}</span></td>
                <td style={{ textAlign: 'end' }}><button className="btn sm ghost" onClick={() => setEditing({ resource: 'makes', record: m })}><Pencil />{t('common.edit')}</button></td></tr>))}</tbody>}
          </>}
          {tab === 'models' && <>
            <thead><tr><th>{t('cat.make')}</th><th>{t('st.nameEn')}</th><th>{t('st.nameAr')}</th><th>{t('cat.body')}</th><th className="num">{t('cat.yearFrom')}</th><th /></tr></thead>
            <TableState loading={res.loading && !res.data} error={res.error} cols={6} />
            {res.data && <tbody>{res.data.map((m) => (
              <tr key={m.id}><td>{m.make?.name_en}</td><td><b style={{ fontWeight: 500 }}>{m.name_en}</b></td><td>{m.name_ar}</td><td><span className="tag">{m.body_type}</span></td><td className="num">{m.year_from}</td>
                <td style={{ textAlign: 'end' }}><button className="btn sm ghost" onClick={() => setEditing({ resource: 'models', record: m })}><Pencil />{t('common.edit')}</button></td></tr>))}</tbody>}
          </>}
        </DataTable>
      </Card>
      {editing && <Editor {...editing} makes={makes} parents={cats.filter((c) => !c.parent_id)} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); res.reload(); toast(t('common.saved')) }} />}
    </>
  )
}

function Editor({ resource, record, makes, parents, onClose, onSaved }) {
  const { t } = useI18n()
  const [f, setF] = useState({ name_ar: '', name_en: '', is_active: true, parent_id: '', country: '', make_id: makes[0]?.id ?? '', body_type: 'sedan', year_from: 2010, ...record })
  const up = (k) => (e) => setF({ ...f, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value })
  const [busy, setBusy] = useState(false)
  const save = async () => {
    setBusy(true)
    const fields = { categories: ['name_ar', 'name_en', 'parent_id', 'is_active'], makes: ['name_ar', 'name_en', 'country', 'is_active'], models: ['make_id', 'name_ar', 'name_en', 'body_type', 'year_from'] }[resource]
    const body = Object.fromEntries(fields.map((k) => [k, f[k] === '' ? null : f[k]]))
    const ok = await attempt(() => (record.id ? api.put(`/admin/catalog/${resource}/${record.id}`, body) : api.post(`/admin/catalog/${resource}`, body)))
    setBusy(false)
    if (ok) onSaved()
  }
  return (
    <Modal title={`${record.id ? t('common.edit') : t('cat.add')} · ${t(`cat.${resource}`)}`} onClose={onClose} footer={<><button className="btn ghost" onClick={onClose}>{t('common.cancel')}</button><button className="btn primary" disabled={busy || !f.name_ar || !f.name_en} onClick={save}>{t('common.save')}</button></>}>
      <div className="form-grid">
        {resource === 'models' && <div className="field full"><label>{t('cat.make')}</label><select className="input select" value={f.make_id} onChange={up('make_id')}>{makes.map((m) => <option key={m.id} value={m.id}>{m.name_en} · {m.name_ar}</option>)}</select></div>}
        <div className="field"><label>{t('st.nameAr')}</label><input className="input" value={f.name_ar} onChange={up('name_ar')} /></div>
        <div className="field"><label>{t('st.nameEn')}</label><input className="input" dir="ltr" value={f.name_en} onChange={up('name_en')} /></div>
        {resource === 'categories' && <div className="field full"><label>{t('cat.parent')}</label><select className="input select" value={f.parent_id ?? ''} onChange={up('parent_id')}><option value="">{t('cat.none')}</option>{parents.filter((p) => p.id !== record.id).map((p) => <option key={p.id} value={p.id}>{p.name_ar} · {p.name_en}</option>)}</select></div>}
        {resource === 'makes' && <div className="field"><label>{t('cat.country')}</label><input className="input" dir="ltr" value={f.country ?? ''} onChange={up('country')} /></div>}
        {resource === 'models' && <>
          <div className="field"><label>{t('cat.body')}</label><select className="input select" value={f.body_type} onChange={up('body_type')}>{['sedan', 'suv', 'pickup', 'hatchback', 'van', 'coupe'].map((b) => <option key={b}>{b}</option>)}</select></div>
          <div className="field"><label>{t('cat.yearFrom')}</label><input className="input" type="number" dir="ltr" value={f.year_from} onChange={up('year_from')} /></div>
        </>}
        {resource !== 'models' && <label className="switch" style={{ alignSelf: 'end', height: 36 }}><input type="checkbox" checked={!!f.is_active} onChange={up('is_active')} />{t('cat.active')}</label>}
      </div>
    </Modal>
  )
}
