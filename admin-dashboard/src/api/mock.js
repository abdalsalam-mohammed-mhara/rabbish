// In-browser implementation of the admin endpoints in backend/routes/api.php.
import * as db from './mockData'
import { ApiError } from './client'

const SOLD = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed']
const ACTIVE_DELIVERY = ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way']
const DAY = 86400000
const sum = (a, f) => a.reduce((s, x) => s + f(x), 0)
const dayKey = (iso) => iso.slice(0, 10)
const wait = () => new Promise((r) => setTimeout(r, 120 + Math.random() * 180))

function paginate(rows, params) {
  const per = Number(params.per_page || 20), page = Number(params.page || 1)
  return { data: rows.slice((page - 1) * per, page * per), meta: { page, per_page: per, total: rows.length, last_page: Math.max(1, Math.ceil(rows.length / per)) } }
}
const like = (v, q) => String(v ?? '').toLowerCase().includes(String(q).toLowerCase())
const inRange = (iso, from, to) => (!from || iso >= from) && (!to || iso.slice(0, 10) <= to)

function storeView(s) {
  const os = db.orders.filter((o) => o.store_id === s.id)
  const { weight, ...rest } = s
  return { subscription_ends_at: db.subscriptions.filter((x) => x.store_id === s.id && x.status === 'active').map((x) => x.ends_at).sort().at(-1) ?? null, ...rest, parts_count: db.partsCount[s.id], drivers_count: db.drivers.filter((d) => d.store_id === s.id).length, vehicles_count: db.vehicles.filter((v) => v.store_id === s.id).length, orders_count: os.length }
}

const isOpen = (a) => ['pending', 'contacted'].includes(a.status)
const findApp = (id) => { const a = db.applications.find((x) => x.id === +id); if (!a) throw new ApiError(404, { message: 'Not found' }); return a }
const appView = (a) => ({ ...a, plan: db.plans.find((p) => p.id === a.plan_id) ?? null })
const subView = (s) => {
  const driver = s.driver_id && db.drivers.find((d) => d.id === s.driver_id)
  return { ...s, plan: db.plans.find((p) => p.id === s.plan_id), store: s.store_id ? db.stores.find((x) => x.id === s.store_id) : null, driver: driver || null, days_left: Math.max(0, Math.ceil((new Date(s.ends_at) - Date.now()) / DAY)) }
}
/** Same rule as SubscriptionService::grant – a renewal starts when the current period ends. */
function grant(target, b) {
  const plan = db.plans.find((p) => p.id === +b.plan_id)
  const same = db.subscriptions.filter((s) => s.status === 'active' && (target.store_id ? s.store_id === target.store_id : s.driver_id === target.driver_id))
  const start = Math.max(Date.now(), ...same.map((s) => new Date(s.ends_at).getTime()))
  const s = { id: db.subscriptions.length + 1, plan_id: plan.id, store_id: null, driver_id: null, ...target, starts_at: new Date(start).toISOString(), ends_at: new Date(start + plan.duration_days * DAY).toISOString(), status: 'active', amount_paid: b.amount_paid ?? plan.price, payment_method: b.payment_method, created_at: new Date().toISOString() }
  db.subscriptions.push(s)
  return s
}

const routes = [
  ['POST', /^\/auth\/login$/, (p, b) => {
    if (b.login !== 'admin@rabbish.ly' || b.password !== 'password') throw new ApiError(422, { message: 'بيانات الدخول غير صحيحة', errors: { login: ['بيانات الدخول غير صحيحة'] } })
    return { data: { token: 'mock-admin-token', user: { id: 1, name: 'إدارة منصة رابش', email: 'admin@rabbish.ly', type: 'admin' } } }
  }],
  ['GET', /^\/auth\/me$/, () => ({ data: { id: 1, name: 'إدارة منصة رابش', email: 'admin@rabbish.ly', type: 'admin' } })],

  ['GET', /^\/admin\/overview$/, () => {
    const sold = db.orders.filter((o) => SOLD.includes(o.status))
    const since = new Date(db.NOW_TS - 29 * DAY).toISOString().slice(0, 10)
    const prevSince = new Date(db.NOW_TS - 59 * DAY).toISOString().slice(0, 10)
    const daily = []
    for (let i = 29; i >= 0; i--) {
      const d = new Date(db.NOW_TS - i * DAY).toISOString().slice(0, 10)
      const os = db.orders.filter((o) => dayKey(o.placed_at) === d)
      daily.push({ day: d, orders: os.length, revenue: sum(os.filter((o) => SOLD.includes(o.status)), (o) => o.subtotal) })
    }
    const by = {}; db.orders.forEach((o) => { by[o.status] = (by[o.status] || 0) + 1 })
    const last30 = sold.filter((o) => o.placed_at >= since)
    const prev30 = sold.filter((o) => o.placed_at >= prevSince && o.placed_at < since)
    return {
      data: {
        totals: {
          stores: db.stores.length, applications_open: db.applications.filter(isOpen).length, stores_pending: db.stores.filter((s) => s.status === 'pending').length,
          customers: db.customers.length, drivers: db.drivers.length, vehicles: db.vehicles.length, parts: Object.values(db.partsCount).reduce((a, b) => a + b, 0),
          orders: db.orders.length, revenue: sum(sold, (o) => o.subtotal), commission: sum(sold, (o) => o.commission_amount),
          active_deliveries: db.orders.filter((o) => o.delivery && ACTIVE_DELIVERY.includes(o.delivery.status)).length,
          revenue_30d: sum(last30, (o) => o.subtotal), revenue_prev_30d: sum(prev30, (o) => o.subtotal),
          orders_30d: db.orders.filter((o) => o.placed_at >= since).length, orders_prev_30d: db.orders.filter((o) => o.placed_at >= prevSince && o.placed_at < since).length,
        },
        daily, orders_by_status: by,
        top_stores: db.stores.filter((s) => s.status !== 'pending').map((s) => {
          const os = db.orders.filter((o) => o.store_id === s.id && o.placed_at >= since)
          return { id: s.id, name_ar: s.name_ar, name_en: s.name_en, city: s.city, orders_count: os.length, revenue: sum(os.filter((o) => SOLD.includes(o.status)), (o) => o.subtotal) }
        }).sort((a, b) => b.revenue - a.revenue).slice(0, 5),
        recent_orders: db.orders.slice(0, 8),
      },
    }
  }],

  ['GET', /^\/admin\/stores$/, (p) => {
    let rows = db.stores.map(storeView)
    if (p.status) rows = rows.filter((s) => s.status === p.status)
    if (p.q) rows = rows.filter((s) => like(s.name_ar, p.q) || like(s.name_en, p.q) || like(s.city, p.q))
    return paginate(rows, p)
  }],
  ['GET', /^\/admin\/stores\/(\d+)$/, (p, b, [id]) => {
    const s = db.stores.find((x) => x.id === +id); if (!s) throw new ApiError(404, { message: 'Not found' })
    return { data: { ...storeView(s), staff: db.staff.filter((u) => u.staff.store.id === s.id).map((u) => ({ role: u.staff.role, user: u })) } }
  }],
  ['GET', /^\/admin\/stores\/(\d+)\/performance$/, (p, b, [id]) => {
    const since = new Date(db.NOW_TS - 29 * DAY).toISOString()
    const os = db.orders.filter((o) => o.store_id === +id && o.placed_at >= since)
    const decided = os.filter((o) => o.status !== 'pending')
    const del = db.orders.filter((o) => o.store_id === +id && o.delivery && ['delivered', 'failed'].includes(o.delivery.status))
    const daily = []
    for (let i = 29; i >= 0; i--) {
      const d = new Date(db.NOW_TS - i * DAY).toISOString().slice(0, 10)
      const x = os.filter((o) => dayKey(o.placed_at) === d)
      daily.push({ day: d, orders: x.length, revenue: sum(x.filter((o) => SOLD.includes(o.status)), (o) => o.subtotal) })
    }
    return { data: { orders_30d: os.length, revenue_30d: sum(os.filter((o) => SOLD.includes(o.status)), (o) => o.subtotal), acceptance_rate: decided.length ? Math.round(decided.filter((o) => SOLD.includes(o.status)).length / decided.length * 1000) / 10 : 0, avg_accept_minutes: 9 + (+id * 3) % 11, delivery_success_rate: del.length ? Math.round(del.filter((o) => o.delivery.status === 'delivered').length / del.length * 1000) / 10 : 0, daily } }
  }],
  ['POST', /^\/admin\/stores$/, (p, b) => {
    const s = { id: db.stores.length + 1, ...b, lat: +b.lat, lng: +b.lng, status: b.activate ? 'active' : 'pending', owner: { id: 900 + db.stores.length, name: b.owner_name, phone: b.owner_phone }, commission_rate_bp: +b.commission_rate_bp || 500, created_at: new Date().toISOString(), approved_at: b.activate ? new Date().toISOString() : null, weight: 0 }
    db.stores.push(s); db.partsCount[s.id] = 0
    if (b.activate) grant({ store_id: s.id }, b)
    return { data: storeView(s) }
  }],
  ['PUT', /^\/admin\/stores\/(\d+)$/, (p, b, [id]) => { const s = db.stores.find((x) => x.id === +id); Object.assign(s, b); return { data: storeView(s) } }],
  ['POST', /^\/admin\/stores\/(\d+)\/(approve|suspend|activate)$/, (p, b, [id, action]) => {
    const s = db.stores.find((x) => x.id === +id)
    if (action === 'approve') { if (s.status !== 'pending') throw new ApiError(409, { message: 'Store is not pending.' }); Object.assign(s, { status: 'active', approved_at: new Date().toISOString() }); grant({ store_id: s.id }, b) }
    if (action === 'suspend') Object.assign(s, { status: 'suspended', suspension_reason: b?.reason })
    if (action === 'activate') Object.assign(s, { status: 'active', suspension_reason: null })
    return { data: storeView(s) }
  }],

  ['GET', /^\/admin\/users$/, (p) => {
    const driverUsers = db.drivers.map((d) => ({ id: d.user.id, name: d.user.name, phone: d.user.phone, type: 'driver', status: d.user.status, driver: { store: d.store, status: d.status }, created_at: d.last_seen_at, last_login_at: d.last_seen_at }))
    let rows = [...db.staff, ...driverUsers, ...db.customers]
    if (p.type) rows = rows.filter((u) => u.type === p.type)
    if (p.role) rows = rows.filter((u) => u.staff?.role === p.role)
    if (p.store_id) rows = rows.filter((u) => (u.staff?.store.id ?? u.driver?.store.id) === +p.store_id)
    if (p.q) rows = rows.filter((u) => like(u.name, p.q) || like(u.phone, p.q))
    return paginate(rows, p)
  }],
  ['PUT', /^\/admin\/users\/(\d+)\/status$/, (p, b, [id]) => {
    const u = [...db.staff, ...db.customers].find((x) => x.id === +id) || db.drivers.find((d) => d.user.id === +id)?.user
    if (u) u.status = b.status
    return { data: u }
  }],

  ['GET', /^\/admin\/catalog\/(categories|makes|models|engines)$/, (p, b, [res]) => {
    if (res === 'categories') return { data: db.categories }
    if (res === 'makes') return { data: db.makes }
    if (res === 'models') return { data: p.make_id ? db.models.filter((m) => m.make_id === +p.make_id) : db.models }
    return { data: [] }
  }],
  ['POST', /^\/admin\/catalog\/(categories|makes|models)$/, (p, b, [res]) => {
    const list = { categories: db.categories, makes: db.makes, models: db.models }[res]
    const rec = { id: Math.max(...list.map((x) => x.id)) + 1, is_active: true, ...b }
    if (res === 'models') rec.make = db.makes.find((m) => m.id === +b.make_id)
    if (res === 'categories') rec.parent_id = b.parent_id ? +b.parent_id : null
    list.push(rec); return { data: rec }
  }],
  ['PUT', /^\/admin\/catalog\/(categories|makes|models)\/(\d+)$/, (p, b, [res, id]) => {
    const list = { categories: db.categories, makes: db.makes, models: db.models }[res]
    const rec = list.find((x) => x.id === +id); Object.assign(rec, b); return { data: rec }
  }],

  ['GET', /^\/admin\/orders$/, (p) => {
    let rows = db.orders
    if (p.store_id) rows = rows.filter((o) => o.store_id === +p.store_id)
    if (p.customer_id) rows = rows.filter((o) => o.customer_id === +p.customer_id)
    if (p.driver_id) rows = rows.filter((o) => o.delivery?.driver_id === +p.driver_id)
    if (p.status) { const s = p.status.split(','); rows = rows.filter((o) => s.includes(o.status)) }
    if (p.from || p.to) rows = rows.filter((o) => inRange(o.placed_at, p.from, p.to))
    if (p.q) rows = rows.filter((o) => like(o.number, p.q) || like(o.customer.name, p.q) || like(o.customer.phone, p.q))
    return paginate(rows, p)
  }],
  ['GET', /^\/admin\/orders\/(\d+)$/, (p, b, [id]) => {
    const o = db.orders.find((x) => x.id === +id)
    return { data: { ...o, history: db.orderHistory(o), store: db.stores.find((s) => s.id === o.store_id) } }
  }],

  ['GET', /^\/admin\/fleet\/vehicles$/, (p) => paginate(db.vehicles.filter((v) => (!p.store_id || v.store_id === +p.store_id) && (!p.status || v.status === p.status)), p)],
  ['GET', /^\/admin\/fleet\/drivers$/, (p) => paginate(db.drivers.filter((d) => (!p.store_id || d.store_id === +p.store_id) && (!p.status || d.status === p.status)), p)],
  ['GET', /^\/admin\/fleet\/live$/, () => {
    // Nudge positions so the live map visibly moves between polls.
    db.drivers.forEach((d) => { if (d.status === 'on_delivery') { d.last_lat += (Math.random() - 0.5) * 0.004; d.last_lng += (Math.random() - 0.5) * 0.004; d.last_seen_at = new Date().toISOString() } })
    return { data: db.drivers.filter((d) => ['available', 'on_delivery'].includes(d.status)).map((d) => ({ ...d, deliveries: db.orders.filter((o) => o.delivery?.driver_id === d.id && ['picked_up', 'on_the_way'].includes(o.delivery.status)).slice(0, 2).map((o) => ({ status: o.delivery.status, order: { id: o.id, number: o.number, address: o.address } })) })) }
  }],

  ['GET', /^\/admin\/finance\/summary$/, (p) => {
    const sold = db.orders.filter((o) => SOLD.includes(o.status) && inRange(o.placed_at, p.from, p.to))
    const months = {}
    sold.forEach((o) => { const m = o.placed_at.slice(0, 7); months[m] ??= { month: m, sales: 0, delivery: 0, commission: 0, orders: 0 }; months[m].sales += o.subtotal; months[m].delivery += o.delivery_fee; months[m].commission += o.commission_amount; months[m].orders++ })
    return { data: { gmv: sum(sold, (o) => o.total), sales: sum(sold, (o) => o.subtotal), delivery_fees: sum(sold, (o) => o.delivery_fee), commission: sum(sold, (o) => o.commission_amount), orders: sold.length, avg_order_value: sold.length ? Math.round(sum(sold, (o) => o.total) / sold.length) : 0, monthly: Object.values(months).sort((a, b) => a.month.localeCompare(b.month)) } }
  }],
  ['GET', /^\/admin\/finance\/stores$/, (p) => ({
    data: db.stores.map((s) => {
      const os = db.orders.filter((o) => o.store_id === s.id && SOLD.includes(o.status) && inRange(o.placed_at, p.from, p.to))
      return { id: s.id, name_ar: s.name_ar, name_en: s.name_en, city: s.city, commission_rate_bp: s.commission_rate_bp, orders_count: os.length, sales: sum(os, (o) => o.subtotal), delivery_fees: sum(os, (o) => o.delivery_fee), commission: sum(os, (o) => o.commission_amount) }
    }).sort((a, b) => b.sales - a.sales),
  })],

  // ── Join requests, plans, subscriptions
  ['GET', /^\/admin\/applications$/, (p) => {
    let rows = [...db.applications].sort((a, b) => b.created_at.localeCompare(a.created_at)).map(appView)
    if (p.status) rows = rows.filter((a) => (p.status === 'open' ? isOpen(a) : a.status === p.status))
    if (p.kind) rows = rows.filter((a) => a.kind === p.kind)
    if (p.q) rows = rows.filter((a) => like(a.user.name, p.q) || like(a.user.phone, p.q))
    const res = paginate(rows, p)
    return { ...res, meta: { ...res.meta, open: db.applications.filter(isOpen).length } }
  }],
  ['GET', /^\/admin\/applications\/(\d+)$/, (p, b, [id]) => ({ data: appView(findApp(id)) })],
  ['POST', /^\/admin\/applications\/(\d+)\/(contacted|approve|reject)$/, (p, b, [id, action]) => {
    const a = findApp(id)
    if (!isOpen(a)) throw new ApiError(409, { message: 'تمت مراجعة هذا الطلب مسبقاً.' })
    const now = new Date().toISOString()
    if (action === 'contacted') Object.assign(a, { status: 'contacted', contacted_at: now, admin_note: b?.note })
    if (action === 'reject') Object.assign(a, { status: 'rejected', rejection_reason: b.reason, reviewed_at: now, reviewer: { id: 1, name: 'إدارة منصة رابش' } })
    if (action === 'approve') {
      const d = a.data
      let target
      if (a.kind === 'store') {
        const s = { id: Math.max(...db.stores.map((x) => x.id)) + 1, name_ar: d.name_ar, name_en: d.name_en || d.name_ar, city: d.city, address: d.address, lat: d.lat, lng: d.lng, status: 'active', owner: a.user, phone: a.user.phone, commercial_reg_no: d.commercial_reg_no, commission_rate_bp: b.commission_rate_bp ?? 500, created_at: now, approved_at: now, weight: 0 }
        db.stores.push(s); db.partsCount[s.id] = 0
        target = { store_id: s.id }
      } else {
        const s = db.stores.find((x) => x.id === +b.store_id)
        const drv = { id: Math.max(...db.drivers.map((x) => x.id)) + 1, store_id: s.id, store: { id: s.id, name_ar: s.name_ar, name_en: s.name_en }, user: { ...a.user, status: 'active' }, license_no: d.license_no, status: 'off_duty', vehicle: null, last_lat: s.lat, last_lng: s.lng, last_seen_at: now }
        db.drivers.push(drv)
        target = { driver_id: drv.id }
      }
      grant(target, b)
      Object.assign(a, { status: 'approved', plan_id: +b.plan_id, reviewed_at: now, reviewer: { id: 1, name: 'إدارة منصة رابش' } })
    }
    return { data: appView(a) }
  }],
  ['GET', /^\/admin\/plans$/, () => ({ data: db.plans })],
  ['POST', /^\/admin\/plans$/, (p, b) => { const x = { id: Math.max(...db.plans.map((y) => y.id)) + 1, ...b }; db.plans.push(x); return { data: x } }],
  ['PUT', /^\/admin\/plans\/(\d+)$/, (p, b, [id]) => ({ data: Object.assign(db.plans.find((x) => x.id === +id), b) })],
  ['DELETE', /^\/admin\/plans\/(\d+)$/, (p, b, [id]) => {
    if (db.subscriptions.some((s) => s.plan_id === +id)) throw new ApiError(409, { message: 'الباقة مستخدمة في اشتراكات. أوقفها بدلاً من حذفها.' })
    db.plans.splice(db.plans.findIndex((x) => x.id === +id), 1)
    return { data: { deleted: true } }
  }],
  ['GET', /^\/admin\/subscriptions$/, (p) => {
    const all = db.subscriptions.map(subView)
    const live = (s) => s.status === 'active' && s.days_left > 0
    const rows = all.filter((s) => (!p.audience || s[`${p.audience}_id`]) && (!p.status || (p.status === 'active' ? live(s) : p.status === 'expiring' ? live(s) && s.days_left <= 7 : p.status === 'expired' ? s.status === 'active' && !live(s) : s.status === p.status)))
      .sort((a, b) => a.ends_at.localeCompare(b.ends_at))
    const month = new Date().toISOString().slice(0, 7)
    const res = paginate(rows, p)
    return { ...res, meta: { ...res.meta, active: all.filter(live).length, expiring: all.filter((s) => live(s) && s.days_left <= 7).length, revenue_month: sum(all.filter((s) => s.created_at.startsWith(month)), (s) => s.amount_paid) } }
  }],
  ['POST', /^\/admin\/subscriptions$/, (p, b) => ({ data: subView(grant({ store_id: b.store_id ?? null, driver_id: b.driver_id ?? null }, b)) })],
  ['POST', /^\/admin\/subscriptions\/(\d+)\/cancel$/, (p, b, [id]) => ({ data: subView(Object.assign(db.subscriptions.find((s) => s.id === +id), { status: 'cancelled' })) })],
  ['GET', /^\/admin\/notifications$/, (p) => { const res = paginate(db.notifications, p); return { ...res, meta: { ...res.meta, unread: db.notifications.filter((n) => !n.read_at).length } } }],
  ['POST', /^\/admin\/notifications\/(\w+)\/read$/, (p, b, [id]) => { db.notifications.forEach((n) => { if (id === 'all' || n.id === id) n.read_at ??= new Date().toISOString() }); return { data: { read: true } } }],

  ['GET', /^\/admin\/settings$/, () => ({ data: { ...db.settings } })],
  ['PUT', /^\/admin\/settings$/, (p, b) => { Object.entries(b).forEach(([g, o]) => Object.entries(o).forEach(([k, v]) => { db.settings[`${g}.${k}`] = v })); return { data: { ...db.settings } } }],
]

export async function mockRequest(method, path, params, body) {
  await wait()
  for (const [m, re, fn] of routes) {
    const match = method === m && path.match(re)
    if (match) return structuredClone(fn(params, body, match.slice(1)))
  }
  throw new ApiError(404, { message: `Mock: no route for ${method} ${path}` })
}
