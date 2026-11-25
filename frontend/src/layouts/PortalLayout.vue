<template>
  <div class="portal">
    <header class="pnav">
      <router-link to="/portal/home" class="lg">
        <span><Icon name="thread" :size="18" /></span>云染非遗工坊
      </router-link>
      <nav class="lk">
        <router-link to="/portal/home" :class="{ on: route.path === '/portal/home' }">首页</router-link>
        <router-link to="/portal/courses" :class="{ on: route.path.startsWith('/portal/course') }">体验课程</router-link>
        <router-link to="/portal/artworks" :class="{ on: route.path.startsWith('/portal/artwork') }">作品墙</router-link>
        <router-link to="/portal/shop" :class="{ on: route.path === '/portal/shop' }">作品集市</router-link>
        <router-link to="/portal/notices" :class="{ on: route.path === '/portal/notices' }">工坊公告</router-link>
      </nav>
      <div class="sp"></div>
      <div class="me">
        <router-link to="/portal/bookings" class="lnk">我的约课<i v-if="upcoming > 0" class="dot-badge">{{ upcoming }}</i></router-link>
        <router-link to="/portal/my-artworks" class="lnk">我的作品</router-link>
        <router-link to="/portal/orders" class="lnk">我买到的</router-link>
        <el-dropdown trigger="click" @command="onCommand">
          <span class="who">
            <img :src="user.avatar || '/uploads/seed/avatar/06.jpg'" alt="头像">
            <span>{{ user.realName }}</span>
          </span>
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item command="profile">个人中心</el-dropdown-item>
              <el-dropdown-item command="upload">上传作品</el-dropdown-item>
              <el-dropdown-item command="logout" divided>退出登录</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
      </div>
    </header>

    <main class="body">
      <router-view v-slot="{ Component }">
        <transition name="fade" mode="out-in">
          <component :is="Component" />
        </transition>
      </router-view>
    </main>

    <footer class="foot">
      <div class="wrapf">
        <div>
          <b>云染非遗工坊</b>
          <div class="muted">体验课程 · 作品墙 · 作品集市 · 分成寄售</div>
        </div>
        <div class="muted">© 2026 云染非遗工坊 · 非遗手工艺体验课程与作品展销系统</div>
      </div>
    </footer>
  </div>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { userState, clearSession } from '@/store/user'
import { statApi } from '@/api'

const route = useRoute()
const router = useRouter()
const user = computed(() => userState.user || {})
const upcoming = ref(0)

function onCommand(c) {
  if (c === 'profile') router.push('/portal/profile')
  if (c === 'upload') router.push('/portal/upload')
  if (c === 'logout') {
    clearSession()
    router.push('/login')
  }
}

onMounted(async () => {
  try {
    const w = await statApi.workbench()
    upcoming.value = w.upcoming || 0
  } catch (e) { upcoming.value = 0 }
})
</script>

<style scoped>
.portal { min-height: 100vh; display: flex; flex-direction: column; background: var(--bg); }
.pnav {
  height: 64px; background: #fff; border-bottom: 1px solid var(--line);
  display: flex; align-items: center; padding: 0 32px; gap: 28px;
  position: sticky; top: 0; z-index: 20;
}
.pnav .lg { display: flex; align-items: center; gap: 10px; font-weight: 600; font-size: 16px; }
.pnav .lg span {
  width: 32px; height: 32px; border-radius: 9px; background: var(--brand);
  color: #fff; display: grid; place-items: center;
}
.pnav .lk { display: flex; gap: 22px; font-size: 14px; color: var(--t2); }
.pnav .lk a { padding: 4px 0; border-bottom: 2px solid transparent; }
.pnav .lk a.on { color: var(--brand); font-weight: 600; border-bottom-color: var(--brand); }
.pnav .sp { flex: 1; }
.pnav .me { display: flex; align-items: center; gap: 16px; font-size: 13px; color: var(--t2); }
.lnk { position: relative; }
.lnk:hover { color: var(--brand); }
.dot-badge {
  font-style: normal; background: var(--accent); color: #fff; font-size: 10.5px;
  border-radius: 99px; padding: 0 5px; margin-left: 3px; line-height: 15px; display: inline-block;
}
.who { display: flex; align-items: center; gap: 7px; cursor: pointer; color: var(--t1); font-size: 13px; }
.who img { width: 30px; height: 30px; border-radius: 50%; object-fit: cover; }
.body { flex: 1; }
.foot { background: #22282C; color: #D6D9DA; padding: 22px 0; margin-top: 20px; }
.wrapf {
  max-width: 1180px; margin: 0 auto; display: flex; justify-content: space-between;
  align-items: center; font-size: 12.5px;
}
.wrapf b { font-size: 14px; }
.fade-enter-active, .fade-leave-active { transition: opacity .18s; }
.fade-enter-from, .fade-leave-to { opacity: 0; }
</style>
