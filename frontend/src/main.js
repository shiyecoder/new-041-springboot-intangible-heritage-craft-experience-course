import { createApp } from 'vue'
import ElementPlus from 'element-plus'
import zhCn from 'element-plus/es/locale/lang/zh-cn'
import 'element-plus/dist/index.css'
import * as ElementPlusIconsVue from '@element-plus/icons-vue'
import App from './App.vue'
import router from './router'
import './styles/global.css'
import { fmt, fmtDate, fmtTime, money, fromNow } from './utils/format'

const app = createApp(App)
for (const [key, comp] of Object.entries(ElementPlusIconsVue)) {
  app.component(key, comp)
}
app.use(ElementPlus, { locale: zhCn })
app.use(router)

// 全局时间/金额格式化（需求文档硬性要求 9）：模板里直接用 $fmt / $money
app.config.globalProperties.$fmt = fmt
app.config.globalProperties.$fmtDate = fmtDate
app.config.globalProperties.$fmtTime = fmtTime
app.config.globalProperties.$money = money
app.config.globalProperties.$fromNow = fromNow

app.mount('#app')
