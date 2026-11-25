import http from './request'

/** 认证 */
export const authApi = {
  login: data => http.post('/auth/login', data),
  register: data => http.post('/auth/register', data),
  profile: () => http.get('/auth/profile'),
  updateProfile: data => http.put('/auth/profile', data),
  password: data => http.put('/auth/password', data)
}

/** 字典 */
export const dictApi = {
  all: () => http.get('/dict/all'),
  one: t => http.get('/dict/' + t)
}

/** 课程 */
export const courseApi = {
  page: p => http.get('/course/page', { params: p }),
  list: p => http.get('/course/list', { params: p }),
  detail: id => http.get('/course/' + id),
  types: () => http.get('/course/types'),
  add: d => http.post('/course', d),
  update: (id, d) => http.put('/course/' + id, d),
  setStatus: (id, status) => http.put(`/course/${id}/status`, null, { params: { status } }),
  remove: id => http.delete('/course/' + id)
}

/** 时段 / 排期 */
export const slotApi = {
  available: (courseId, month) => http.get('/slot/available', { params: { courseId, month } }),
  page: p => http.get('/slot/page', { params: p }),
  add: d => http.post('/slot', d),
  update: (id, d) => http.put('/slot/' + id, d),
  remove: id => http.delete('/slot/' + id),
  recompute: id => http.put(`/slot/${id}/recompute`)
}

/** 约课 */
export const bookingApi = {
  quote: d => http.post('/booking/quote', d),
  create: d => http.post('/booking', d),
  verify: no => http.post(`/booking/${no}/verify`),
  cancel: (id, d) => http.put(`/booking/${id}/cancel`, d),
  cancelPreview: id => http.get(`/booking/${id}/cancel-preview`),
  noShow: (id, d) => http.put(`/booking/${id}/no-show`, d),
  page: p => http.get('/booking/page', { params: p }),
  mine: p => http.get('/booking/mine', { params: p }),
  detail: id => http.get('/booking/' + id)
}

/** 作品 */
export const artworkApi = {
  create: d => http.post('/artwork', d),
  wall: p => http.get('/artwork/wall', { params: p }),
  mine: p => http.get('/artwork/mine', { params: p }),
  page: p => http.get('/artwork/page', { params: p }),
  reviewList: p => http.get('/artwork/review-list', { params: p }),
  consign: (id, d) => http.put(`/artwork/${id}/consign`, d),
  review: (id, d) => http.put(`/artwork/${id}/review`, d),
  comment: (id, d) => http.put(`/artwork/${id}/comment`, d),
  like: id => http.post(`/artwork/${id}/like`),
  detail: id => http.get('/artwork/' + id)
}

/** 作品订单 */
export const orderApi = {
  create: d => http.post('/artwork/order', d),
  pay: id => http.post(`/artwork/order/${id}/pay`),
  ship: (id, d) => http.post(`/artwork/order/${id}/ship`, d),
  finish: id => http.post(`/artwork/order/${id}/finish`),
  page: p => http.get('/artwork/order/page', { params: p }),
  mine: p => http.get('/artwork/order/mine', { params: p }),
  detail: id => http.get('/artwork/order/' + id)
}

/** 分成结算 */
export const settleApi = {
  page: p => http.get('/settlement/page', { params: p }),
  summary: () => http.get('/settlement/summary'),
  settle: id => http.put(`/settlement/${id}/settle`)
}

/** 材料包与材料消耗 */
export const materialApi = {
  page: p => http.get('/material/page', { params: p }),
  list: p => http.get('/material/list', { params: p }),
  types: () => http.get('/material/types'),
  add: d => http.post('/material', d),
  update: (id, d) => http.put('/material/' + id, d),
  stock: (id, delta) => http.put(`/material/${id}/stock`, null, { params: { delta } }),
  remove: id => http.delete('/material/' + id)
}

export const materialUseApi = {
  page: p => http.get('/material-use/page', { params: p }),
  summary: p => http.get('/material-use/summary', { params: p }),
  add: d => http.post('/material-use', d),
  remove: id => http.delete('/material-use/' + id)
}

/** 公告 */
export const noticeApi = {
  list: p => http.get('/notice/list', { params: p }),
  latest: () => http.get('/notice/latest'),
  detail: id => http.get('/notice/' + id),
  add: d => http.post('/notice', d),
  update: (id, d) => http.put('/notice/' + id, d),
  remove: id => http.delete('/notice/' + id)
}

/** 账号 / 角色 / 菜单 / 日志 */
export const userApi = {
  list: p => http.get('/user/list', { params: p }),
  inheritors: () => http.get('/user/inheritors'),
  add: d => http.post('/user', d),
  update: (id, d) => http.put('/user/' + id, d),
  reset: id => http.put(`/user/${id}/reset-password`),
  remove: id => http.delete('/user/' + id)
}

export const roleApi = {
  list: () => http.get('/role/list'),
  add: d => http.post('/role', d),
  update: (id, d) => http.put('/role/' + id, d),
  remove: id => http.delete('/role/' + id),
  menus: id => http.get(`/role/${id}/menus`),
  assign: (id, d) => http.put(`/role/${id}/menus`, d),
  menuTree: () => http.get('/role/menu-tree')
}

export const menuApi = {
  routes: () => http.get('/menu/routes'),
  tree: () => http.get('/menu/tree'),
  add: d => http.post('/menu', d),
  update: (id, d) => http.put('/menu/' + id, d),
  remove: id => http.delete('/menu/' + id)
}

export const logApi = {
  list: p => http.get('/log/list', { params: p })
}

/** 门槛公开接口（无需登录） */
export const publicApi = {
  home: () => http.get('/public/home'),
  courses: p => http.get('/public/courses', { params: p }),
  course: id => http.get('/public/course/' + id),
  artworks: p => http.get('/public/artworks', { params: p }),
  artwork: id => http.get('/public/artwork/' + id),
  notices: () => http.get('/public/notices')
}

/** 统计 */
export const statApi = {
  dashboard: () => http.get('/stat/dashboard'),
  course: month => http.get('/stat/course', { params: { month } }),
  workbench: () => http.get('/stat/workbench')
}

/** 文件上传地址（供 el-upload 用） */
export const UPLOAD_URL = '/api/file/upload'
