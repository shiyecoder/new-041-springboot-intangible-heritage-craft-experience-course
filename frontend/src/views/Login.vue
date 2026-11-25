<template>
  <div class="login">
    <!-- 左侧：工坊实景 + 品牌叙事 -->
    <section class="art">
      <!-- 登录页专用背景图：放前端 public/brand，后端未启动时也不掉图 -->
      <img class="bg" :src="'/brand/login-bg.jpg'" alt="工坊实景">
      <div class="mask"></div>
      <div class="art-in">
        <div class="brand">
          <span class="mark"><Icon name="thread" :size="20" /></span>
          <div>
            <b>云染非遗工坊</b>
            <small>YUNRAN CRAFT STUDIO · 体验课程与作品展销</small>
          </div>
        </div>

        <h1>坐下来学一门手艺<br>把作品留在这里</h1>
        <p class="sub">按传承人档期约课 · 课上作品可寄售 · 售出按 7 : 3 分成</p>

        <ul class="feats">
          <li>
            <span class="ic"><Icon name="calendar" :size="16" /></span>
            <div><b>档期真实可约</b><small>只展示传承人真实开课时段，满员即锁</small></div>
          </li>
          <li>
            <span class="ic"><Icon name="palette" :size="16" /></span>
            <div><b>作品墙与寄售</b><small>课上拍照上传，工坊复核定价后上架</small></div>
          </li>
          <li>
            <span class="ic"><Icon name="wallet" :size="16" /></span>
            <div><b>分成透明</b><small>作者 70%、工坊 30%，每单自动拆账</small></div>
          </li>
        </ul>

        <div class="quote">
          <Icon name="scissors" :size="15" />
          <span>手艺不是表演，是坐下来慢慢做完一件事。</span>
        </div>
      </div>
    </section>

    <!-- 右侧：登录 / 注册 -->
    <section class="panel">
      <div class="box">
        <div class="tabs">
          <button :class="{ on: mode === 'login' }" @click="mode = 'login'">登录</button>
          <button :class="{ on: mode === 'register' }" @click="mode = 'register'">学员注册</button>
        </div>

        <template v-if="mode === 'login'">
          <h2>回到工坊</h2>
          <p class="tip">工坊运营、传承人与学员共用同一入口</p>
          <el-form :model="form" @submit.prevent>
            <el-form-item>
              <el-input v-model="form.username" size="large" placeholder="登录账号" :prefix-icon="User" />
            </el-form-item>
            <el-form-item>
              <el-input v-model="form.password" type="password" size="large" placeholder="登录密码"
                        :prefix-icon="Lock" show-password @keyup.enter="doLogin" />
            </el-form-item>
            <el-button type="primary" size="large" class="submit" :loading="loading" @click="doLogin">
              进入工坊
            </el-button>
          </el-form>

          <div class="demo">
            <div class="dh">演示账号（密码均为 123456，admin 为 admin123）</div>
            <div class="chips">
              <span class="chip-d" @click="fill('admin', 'admin123')">工坊运营 admin</span>
              <span class="chip-d" @click="fill('inherit01', '123456')">传承人 inherit01</span>
              <span class="chip-d" @click="fill('student01', '123456')">学员 student01</span>
            </div>
          </div>
        </template>

        <template v-else>
          <h2>创建学员账号</h2>
          <p class="tip">注册后可选时段约课、上传作品、申请寄售</p>
          <el-form :model="reg" label-position="top">
            <el-form-item label="登录账号">
              <el-input v-model="reg.username" size="large" placeholder="至少 4 位，建议用手机号" />
            </el-form-item>
            <el-form-item label="真实姓名">
              <el-input v-model="reg.realName" size="large" placeholder="作品墙会显示这个名字" />
            </el-form-item>
            <el-form-item label="手机号">
              <el-input v-model="reg.phone" size="large" placeholder="11 位手机号，到店核销用" />
            </el-form-item>
            <el-form-item label="密码">
              <el-input v-model="reg.password" type="password" size="large" placeholder="至少 6 位" show-password />
            </el-form-item>
            <el-button type="primary" size="large" class="submit" :loading="loading" @click="doRegister">
              注册并登录
            </el-button>
          </el-form>
        </template>

        <div class="foot">© 2026 云染非遗工坊 · 非遗手工艺体验课程与作品展销系统</div>
      </div>
    </section>
  </div>
</template>

<script setup>
import { reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { User, Lock } from '@element-plus/icons-vue'
import Icon from '@/components/Icon.vue'
import { authApi } from '@/api'
import { setSession, homePath } from '@/store/user'

const router = useRouter()
const route = useRoute()
const mode = ref('login')
const loading = ref(false)
const form = reactive({ username: 'admin', password: 'admin123' })
const reg = reactive({ username: '', realName: '', phone: '', password: '' })

function fill(u, p) {
  form.username = u
  form.password = p
}

async function doLogin() {
  if (!form.username || !form.password) return ElMessage.warning('请填写账号与密码')
  loading.value = true
  try {
    const d = await authApi.login({ username: form.username.trim(), password: form.password })
    setSession(d)
    ElMessage.success(`欢迎回来，${d.userInfo.realName}`)
    router.replace(route.query.redirect || homePath())
  } catch (e) {
    /* 错误提示由请求拦截器统一弹出 */
  } finally {
    loading.value = false
  }
}

async function doRegister() {
  if (!reg.username || !reg.phone || !reg.password) return ElMessage.warning('请填写账号、手机号与密码')
  loading.value = true
  try {
    await authApi.register({ ...reg })
    const d = await authApi.login({ username: reg.username.trim(), password: reg.password })
    setSession(d)
    ElMessage.success('注册成功，已为你登录')
    router.replace('/portal/home')
  } catch (e) {
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.login { min-height: 100vh; display: grid; grid-template-columns: 1.15fr .85fr; background: #16232C; }
/* ---- 左图 ---- */
.art { position: relative; overflow: hidden; display: flex; align-items: flex-end; }
.art .bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
.art .mask {
  position: absolute; inset: 0;
  background: linear-gradient(180deg, rgba(16, 30, 40, .32) 0%, rgba(12, 24, 32, .74) 55%, rgba(9, 19, 26, .94) 100%);
}
.art-in { position: relative; padding: 52px 56px 54px; color: #fff; max-width: 620px; }
.brand { display: flex; align-items: center; gap: 12px; margin-bottom: 42px; }
.brand .mark { width: 40px; height: 40px; border-radius: 12px; background: rgba(180, 85, 45, .95); display: grid; place-items: center; }
.brand b { font-size: 17px; letter-spacing: 1px; display: block; }
.brand small { font-size: 10.5px; letter-spacing: 1.4px; color: rgba(255, 255, 255, .6); }
.art-in h1 { font-size: 39px; line-height: 1.28; font-weight: 600; letter-spacing: 1px; }
.art-in .sub { margin: 16px 0 32px; color: rgba(255, 255, 255, .72); font-size: 14px; letter-spacing: .4px; }
.feats { list-style: none; padding: 0; margin: 0; display: flex; flex-direction: column; gap: 16px; }
.feats li { display: flex; gap: 12px; align-items: flex-start; }
.feats .ic {
  width: 34px; height: 34px; border-radius: 10px; flex: none;
  background: rgba(255, 255, 255, .12); border: 1px solid rgba(255, 255, 255, .16);
  display: grid; place-items: center; color: #F3D9BE;
}
.feats b { font-size: 14px; font-weight: 500; display: block; }
.feats small { color: rgba(255, 255, 255, .62); font-size: 12.5px; }
.quote {
  margin-top: 40px; display: inline-flex; align-items: center; gap: 8px;
  font-size: 12.5px; color: rgba(255, 255, 255, .55);
  border-left: 2px solid rgba(180, 85, 45, .85); padding-left: 10px;
}

/* ---- 右侧表单 ---- */
.panel { background: #FBFAF6; display: flex; align-items: center; justify-content: center; padding: 40px; }
.box { width: 100%; max-width: 372px; }
.tabs { display: flex; gap: 6px; background: #EFEDE6; padding: 4px; border-radius: 12px; margin-bottom: 26px; }
.tabs button {
  flex: 1; border: 0; background: transparent; padding: 9px 0; border-radius: 9px;
  font-size: 13.5px; color: var(--t2); cursor: pointer; font-family: inherit;
}
.tabs button.on { background: #fff; color: var(--brand-d); font-weight: 600; box-shadow: 0 1px 4px rgba(29, 51, 69, .1); }
.box h2 { font-size: 23px; font-weight: 600; letter-spacing: .5px; }
.box .tip { color: var(--t3); font-size: 12.5px; margin: 6px 0 22px; }
.submit { width: 100%; margin-top: 6px; height: 44px; font-size: 15px; letter-spacing: 2px; }
.demo { margin-top: 24px; padding-top: 18px; border-top: 1px dashed var(--line); }
.demo .dh { font-size: 12px; color: var(--t3); margin-bottom: 9px; }
.chips { display: flex; flex-wrap: wrap; gap: 7px; }
.chip-d {
  font-size: 12px; padding: 5px 10px; border-radius: 8px; cursor: pointer;
  background: var(--brand-l); color: var(--brand-d); border: 1px solid #D3E1EC;
}
.chip-d:hover { background: #D9E6F0; }
.foot { margin-top: 28px; font-size: 11.5px; color: var(--t3); text-align: center; }
:deep(.el-form-item) { margin-bottom: 16px; }
:deep(.el-form-item__label) { font-size: 12.5px; color: var(--t2); padding-bottom: 4px; }
</style>
