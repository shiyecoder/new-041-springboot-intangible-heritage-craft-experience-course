/**
 * 全系统统一的时间格式化（需求文档硬性要求 9）。
 * 后端统一输出 yyyy-MM-dd HH:mm:ss 字符串，这里只做展示裁剪，不重解析时区。
 */
function pad(n) {
  return n < 10 ? '0' + n : '' + n
}

/** 2026-10-31 18:36:00 → 2026-10-31 18:36 */
export function fmt(v) {
  if (!v) return '-'
  const s = String(v).replace('T', ' ')
  return s.length >= 16 ? s.slice(0, 16) : s
}

/** 2026-10-31 18:36:00 → 2026-10-31 */
export function fmtDate(v) {
  if (!v) return '-'
  const s = String(v).replace('T', ' ')
  return s.slice(0, 10)
}

/** 2026-10-31 18:36:00 → 18:36 */
export function fmtTime(v) {
  if (!v) return '-'
  const s = String(v).replace('T', ' ')
  return s.length >= 16 ? s.slice(11, 16) : s
}

/** 相对时间：刚刚 / 12 分钟前 / 昨天 */
export function fromNow(v) {
  if (!v) return '-'
  const t = new Date(String(v).replace(' ', 'T')).getTime()
  if (isNaN(t)) return fmt(v)
  const diff = Date.now() - t
  if (diff < 60e3) return '刚刚'
  if (diff < 3600e3) return Math.floor(diff / 60e3) + ' 分钟前'
  if (diff < 86400e3) return Math.floor(diff / 3600e3) + ' 小时前'
  if (diff < 172800e3) return '昨天'
  return fmtDate(v)
}

/** 金额：¥1,880.00 */
export function money(v) {
  if (v === null || v === undefined || v === '') return '-'
  const n = Number(v)
  if (isNaN(n)) return String(v)
  return '¥' + n.toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

/** 今天 yyyy-MM-dd */
export function today() {
  const d = new Date()
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

/** 当前时刻 HH:mm */
export function nowHm() {
  const d = new Date()
  return `${pad(d.getHours())}:${pad(d.getMinutes())}`
}

/** 本月 yyyy-MM */
export function thisMonth() {
  const d = new Date()
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}`
}

/** 难度文案 */
export function difficultyText(d) {
  return { 1: '入门', 2: '进阶', 3: '高阶' }[d] || '入门'
}

export const DATETIME_FMT = 'YYYY-MM-DD HH:mm:ss'
export const DATE_FMT = 'YYYY-MM-DD'
