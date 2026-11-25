import axios from 'axios'
import { ElMessage } from 'element-plus'
import router from '@/router'

/**
 * 统一请求封装。
 * 后端约定：{ code, message, data }，非 200 一律当业务失败抛出。
 */
const http = axios.create({ baseURL: '/api', timeout: 30000 })

http.interceptors.request.use(cfg => {
  const token = localStorage.getItem('token')
  if (token) cfg.headers.Authorization = 'Bearer ' + token
  return cfg
})

http.interceptors.response.use(
  res => {
    if (res.config.responseType === 'blob') return res
    const body = res.data
    if (body && body.code !== undefined && body.code !== 200) {
      ElMessage.error(body.message || '请求失败')
      return Promise.reject(new Error(body.message))
    }
    return body.data
  },
  err => {
    const status = err.response?.status
    const msg = err.response?.data?.message || err.message || '网络异常'
    // 登录接口自身的 401 是「账号或密码不正确」，不能提示成「登录已失效」
    const isLoginApi = (err.config?.url || '').includes('/auth/login')
    if (status === 401 && !isLoginApi) {
      localStorage.removeItem('token')
      localStorage.removeItem('user')
      localStorage.removeItem('permissions')
      localStorage.removeItem('menus')
      if (router.currentRoute.value.path !== '/login') router.push('/login')
      ElMessage.error('登录已失效，请重新登录')
    } else {
      ElMessage.error(msg)
    }
    return Promise.reject(err)
  }
)

export default http
