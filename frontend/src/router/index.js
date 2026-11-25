import { createRouter, createWebHistory } from 'vue-router'
import { userState, homePath } from '@/store/user'

const OP = ['operator']
const BACK = ['operator', 'inheritor']
const STUDENT = ['student']

const routes = [
  { path: '/login', component: () => import('@/views/Login.vue'), meta: { public: true } },

  {
    path: '/',
    component: () => import('@/layouts/AdminLayout.vue'),
    redirect: () => homePath(),
    children: [
      // 工坊运营
      { path: 'dashboard', component: () => import('@/views/admin/Dashboard.vue'), meta: { title: '运营看板', roles: OP } },
      { path: 'courses', component: () => import('@/views/admin/Courses.vue'), meta: { title: '课程管理', roles: OP } },
      { path: 'slots', component: () => import('@/views/admin/Slots.vue'), meta: { title: '排期管理', roles: BACK } },
      { path: 'bookings', component: () => import('@/views/admin/Bookings.vue'), meta: { title: '约课记录', roles: BACK } },
      { path: 'materials', component: () => import('@/views/admin/Materials.vue'), meta: { title: '材料包', roles: OP } },
      { path: 'material-use', component: () => import('@/views/admin/MaterialUse.vue'), meta: { title: '材料消耗', roles: BACK } },
      { path: 'artworks', component: () => import('@/views/admin/Artworks.vue'), meta: { title: '作品审核', roles: OP } },
      { path: 'orders', component: () => import('@/views/admin/Orders.vue'), meta: { title: '作品订单', roles: OP } },
      { path: 'settlements', component: () => import('@/views/admin/Settlements.vue'), meta: { title: '分成结算', roles: OP } },
      { path: 'notices', component: () => import('@/views/admin/Notices.vue'), meta: { title: '公告管理', roles: OP } },
      { path: 'users', component: () => import('@/views/admin/Users.vue'), meta: { title: '账号管理', roles: OP } },
      { path: 'roles', component: () => import('@/views/admin/Roles.vue'), meta: { title: '角色管理', roles: OP } },
      { path: 'menus', component: () => import('@/views/admin/Menus.vue'), meta: { title: '菜单管理', roles: OP } },
      { path: 'logs', component: () => import('@/views/admin/Logs.vue'), meta: { title: '操作日志', roles: OP } },

      // 传承人
      { path: 'my-slots', component: () => import('@/views/inheritor/MySlots.vue'), meta: { title: '我的档期', roles: BACK } },
      { path: 'lessons', component: () => import('@/views/inheritor/Lessons.vue'), meta: { title: '授课核销', roles: BACK } },
      { path: 'material-record', component: () => import('@/views/inheritor/MaterialRecord.vue'), meta: { title: '材料登记', roles: BACK } },
      { path: 'reviews', component: () => import('@/views/inheritor/Reviews.vue'), meta: { title: '作品点评', roles: BACK } },

      // 个人中心（后台两种角色共用）
      { path: 'profile', component: () => import('@/views/Profile.vue'), meta: { title: '个人中心', roles: BACK } }
    ]
  },

  {
    path: '/portal',
    component: () => import('@/layouts/PortalLayout.vue'),
    redirect: '/portal/home',
    children: [
      { path: 'home', component: () => import('@/views/portal/Home.vue'), meta: { title: '工坊首页', roles: STUDENT } },
      { path: 'courses', component: () => import('@/views/portal/Courses.vue'), meta: { title: '体验课程', roles: STUDENT } },
      { path: 'course/:id', component: () => import('@/views/portal/CourseDetail.vue'), meta: { title: '课程与约课', roles: STUDENT } },
      { path: 'bookings', component: () => import('@/views/portal/MyBookings.vue'), meta: { title: '我的约课', roles: STUDENT } },
      { path: 'artworks', component: () => import('@/views/portal/Artworks.vue'), meta: { title: '作品墙', roles: STUDENT } },
      { path: 'artwork/:id', component: () => import('@/views/portal/ArtworkDetail.vue'), meta: { title: '作品详情', roles: STUDENT } },
      { path: 'upload', component: () => import('@/views/portal/UploadArtwork.vue'), meta: { title: '上传作品', roles: STUDENT } },
      { path: 'my-artworks', component: () => import('@/views/portal/MyArtworks.vue'), meta: { title: '我的作品', roles: STUDENT } },
      { path: 'shop', component: () => import('@/views/portal/Shop.vue'), meta: { title: '作品集市', roles: STUDENT } },
      { path: 'orders', component: () => import('@/views/portal/MyOrders.vue'), meta: { title: '我买到的', roles: STUDENT } },
      { path: 'notices', component: () => import('@/views/portal/Notices.vue'), meta: { title: '工坊公告', roles: STUDENT } },
      { path: 'profile', component: () => import('@/views/Profile.vue'), meta: { title: '个人中心', roles: STUDENT } }
    ]
  },

  { path: '/:pathMatch(.*)*', redirect: () => homePath() }
]

const router = createRouter({
  history: createWebHistory(),
  routes,
  scrollBehavior: () => ({ top: 0 })
})

router.beforeEach((to) => {
  const token = localStorage.getItem('token')
  if (to.meta.public) return true
  if (!token) return { path: '/login', query: { redirect: to.fullPath } }
  const role = userState.user?.roleCode
  if (to.meta.roles && role && !to.meta.roles.includes(role)) return { path: homePath() }
  return true
})

export default router
