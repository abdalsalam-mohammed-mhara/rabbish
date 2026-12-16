// Hand-rolled SVG charts: single-axis, thin marks, recessive grid, hover tooltips.
import { useMemo, useRef, useState } from 'react'
import { useI18n } from '../i18n'

function niceMax(v) {
  if (v <= 0) return 1
  const p = 10 ** Math.floor(Math.log10(v))
  const n = v / p
  return (n <= 1 ? 1 : n <= 2 ? 2 : n <= 2.5 ? 2.5 : n <= 5 ? 5 : 10) * p
}

function useWidth() {
  const ref = useRef(null)
  const [w, setW] = useState(600)
  const set = (el) => {
    if (!el || ref.current === el) return
    ref.current = el
    const ro = new ResizeObserver(([e]) => setW(Math.max(240, e.contentRect.width)))
    ro.observe(el)
  }
  return [set, w]
}

/**
 * Area/line chart over a date series.
 * data: [{x: 'YYYY-MM-DD', y: number}], format: (y) => string
 */
export function AreaChart({ data, height = 220, color = 'var(--series-1)', format, label }) {
  const { dir, date, lang } = useI18n()
  const [ref, width] = useWidth()
  const [hover, setHover] = useState(null)
  const rtl = dir === 'rtl'
  const pad = rtl ? { t: 12, r: 56, b: 26, l: 12 } : { t: 12, r: 12, b: 26, l: 56 }
  const W = width, H = height
  const iw = W - pad.l - pad.r, ih = H - pad.t - pad.b
  const max = niceMax(Math.max(...data.map((d) => d.y), 0))
  const xAt = (i) => { const f = data.length <= 1 ? 0 : i / (data.length - 1); return pad.l + (rtl ? 1 - f : f) * iw }
  const yAt = (v) => pad.t + ih - (v / max) * ih
  const pts = data.map((d, i) => [xAt(i), yAt(d.y)])
  const line = pts.map((p, i) => `${i ? 'L' : 'M'}${p[0].toFixed(1)},${p[1].toFixed(1)}`).join('')
  const area = pts.length ? `${line}L${pts.at(-1)[0]},${pad.t + ih}L${pts[0][0]},${pad.t + ih}Z` : ''
  const ticks = [0, 0.25, 0.5, 0.75, 1].map((f) => f * max)
  const xLabels = data.length > 1 ? [0, Math.floor((data.length - 1) / 2), data.length - 1] : [0]
  const gid = useMemo(() => 'g' + Math.random().toString(36).slice(2), [])

  const onMove = (e) => {
    const r = e.currentTarget.getBoundingClientRect()
    let f = (e.clientX - r.left - pad.l) / iw
    if (rtl) f = 1 - f
    const i = Math.round(Math.min(1, Math.max(0, f)) * (data.length - 1))
    setHover(i)
  }
  const hp = hover != null ? pts[hover] : null

  return (
    <div className="chart" ref={ref}>
      <svg height={H} viewBox={`0 0 ${W} ${H}`} role="img" aria-label={label} onMouseMove={onMove} onMouseLeave={() => setHover(null)}>
        <defs>
          <linearGradient id={gid} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0" stopColor={color} stopOpacity=".18" />
            <stop offset="1" stopColor={color} stopOpacity="0" />
          </linearGradient>
        </defs>
        <g className="axis">
          {ticks.map((v, i) => (
            <g key={i}>
              <line className={i === 0 ? 'baseline' : 'gridline'} x1={pad.l} x2={W - pad.r} y1={yAt(v)} y2={yAt(v)} />
              <text x={rtl ? W - pad.r + 8 : pad.l - 8} y={yAt(v) + 4} style={{ textAnchor: rtl ? 'start' : 'end' }}>{format(v, true)}</text>
            </g>
          ))}
          {xLabels.map((i) => (
            <text key={i} x={xAt(i)} y={H - 6} textAnchor={i === 0 ? (rtl ? 'end' : 'start') : i === data.length - 1 ? (rtl ? 'start' : 'end') : 'middle'}>
              {date(data[i]?.x, { day: 'numeric', month: 'short' })}
            </text>
          ))}
        </g>
        <path d={area} fill={`url(#${gid})`} />
        <path d={line} fill="none" stroke={color} strokeWidth="2" strokeLinejoin="round" strokeLinecap="round" />
        {hp && (
          <g>
            <line className="crosshair" x1={hp[0]} x2={hp[0]} y1={pad.t} y2={pad.t + ih} />
            <circle cx={hp[0]} cy={hp[1]} r="5" fill={color} stroke="var(--surface)" strokeWidth="2" />
          </g>
        )}
        <rect x={pad.l} y={pad.t} width={iw} height={ih} fill="transparent" />
      </svg>
      {hp && (
        <div className="tooltip" style={{ left: hp[0], top: hp[1] }} dir={lang === 'ar' ? 'rtl' : 'ltr'}>
          <div className="tt-title">{date(data[hover].x, { weekday: 'short', day: 'numeric', month: 'short' })}</div>
          <div className="tt-row"><span className="sw" style={{ background: color }} />{label}: <b>{format(data[hover].y)}</b></div>
        </div>
      )}
    </div>
  )
}

/** Vertical bar chart. data: [{x, y, label?}] */
export function BarChart({ data, height = 220, color = 'var(--series-2)', format, label, xFormat }) {
  const { dir, lang } = useI18n()
  const [ref, width] = useWidth()
  const [hover, setHover] = useState(null)
  const rtl = dir === 'rtl'
  const pad = rtl ? { t: 12, r: 44, b: 26, l: 12 } : { t: 12, r: 12, b: 26, l: 44 }
  const W = width, H = height
  const iw = W - pad.l - pad.r, ih = H - pad.t - pad.b
  const max = niceMax(Math.max(...data.map((d) => d.y), 0))
  const slot = iw / Math.max(1, data.length)
  const bw = Math.max(3, Math.min(28, slot - 2))
  const xAt = (i) => pad.l + (rtl ? data.length - 1 - i : i) * slot + (slot - bw) / 2
  const yAt = (v) => pad.t + ih - (v / max) * ih
  const ticks = [0, 0.5, 1].map((f) => f * max)
  const every = Math.ceil(data.length / 6)

  return (
    <div className="chart" ref={ref}>
      <svg height={H} viewBox={`0 0 ${W} ${H}`} role="img" aria-label={label} onMouseLeave={() => setHover(null)}>
        <g className="axis">
          {ticks.map((v, i) => (
            <g key={i}>
              <line className={i === 0 ? 'baseline' : 'gridline'} x1={pad.l} x2={W - pad.r} y1={yAt(v)} y2={yAt(v)} />
              <text x={rtl ? W - pad.r + 8 : pad.l - 8} y={yAt(v) + 4} style={{ textAnchor: rtl ? 'start' : 'end' }}>{format(v, true)}</text>
            </g>
          ))}
          {data.map((d, i) => (i % every === 0 ? <text key={i} x={xAt(i) + bw / 2} y={H - 6} textAnchor="middle">{xFormat(d.x)}</text> : null))}
        </g>
        {data.map((d, i) => {
          const h = Math.max(0, pad.t + ih - yAt(d.y))
          const r = Math.min(4, bw / 2, h)
          const x = xAt(i), y = yAt(d.y)
          return (
            <g key={i} onMouseEnter={() => setHover(i)}>
              <rect x={x - (slot - bw) / 2} y={pad.t} width={slot} height={ih} fill="transparent" />
              {h > 0 && <path d={`M${x},${y + h}V${y + r}Q${x},${y} ${x + r},${y}H${x + bw - r}Q${x + bw},${y} ${x + bw},${y + r}V${y + h}Z`} fill={color} opacity={hover == null || hover === i ? 1 : 0.45} />}
            </g>
          )
        })}
      </svg>
      {hover != null && (
        <div className="tooltip" style={{ left: xAt(hover) + bw / 2, top: yAt(data[hover].y) }} dir={lang === 'ar' ? 'rtl' : 'ltr'}>
          <div className="tt-title">{data[hover].label ?? xFormat(data[hover].x)}</div>
          <div className="tt-row"><span className="sw" style={{ background: color }} />{label}: <b>{format(data[hover].y)}</b></div>
        </div>
      )}
    </div>
  )
}

/** Ranked horizontal bars with direct value labels. */
export function HBars({ rows, format, color = 'var(--series-1)' }) {
  const max = Math.max(...rows.map((r) => r.value), 1)
  return (
    <div>
      {rows.map((r) => (
        <div className="hbar" key={r.key} title={`${r.name}: ${format(r.value)}`}>
          <span className="name">{r.name}</span>
          <div className="track"><div className="fill" style={{ width: `${(r.value / max) * 100}%`, background: color }} /></div>
          <span className="v">{format(r.value)}</span>
        </div>
      ))}
    </div>
  )
}
