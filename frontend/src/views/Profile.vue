<template>
  <div class="wrap" :class="{ portal: isStudent }">
    <div class="grid">
      <div class="card">
        <div class="card-h"><h2>个人资料</h2><div class="sp"></div>
          <el-tag size="small">{{ roleName }}</el-tag>
        </div>
        <div class="ava-row">
          <img :src="form.avatar || '/uploads/seed/avatar/01.jpg'" alt="头像">
          <div>
            <el-upload :action="UPLOAD_URL" :headers="headers" name="file" :data="{ bizType: 'avatar' }"
                       :show-file-list="false" accept="image/*" :on-success="onAvatar">
              <el-button size="small">更换头像</el-button>
            </el-upload>
            <div class="muted" style="font-size:11.5px;margin-top:6px">支持 jpg / png，≤20MB，上传后右上角同步</div>
          </div>
        </div>
        <el-form label-width="88px" style="margin-top:18px">
          <el-form-item label="登录账号"><el-input :model-value="user.username" disabled /></el-form-item>
          <el-form-item label="真实姓名"><el-input v-model="form.realName" /></el-form-item>
          <el-form-item label="手机号"><el-input v-model="form.phone" /></el-form-item>
          <el-form-item v-if="!isStudent" label="工艺方向">
            <el-select v-model="form.craftType" placeholder="选择工艺" style="width:210px">
              <el-option v-for="c in CRAFTS" :key="c" :label="c" :value="c" />
            </el-select>
          </el-form-item>
          <el-form-item>
            <el-button type="primary" :loading="saving" @click="save">保存资料</el-button>
          </el-form-item>
        </el-form>
      </div>

      <div>
        <div class="card">
          <div class="card-h"><h2>修改密码</h2></div>
          <el-form label-position="top">
            <el-form-item label="原密码">
              <el-input v-model="pwd.oldPassword" type="password" show-password placeholder="请输入原密码" />
            </el-form-item>
            <el-form-item label="新密码">
              <el-input v-model="pwd.newPassword" type="password" show-password placeholder="至少 6 位" />
            </el-form-item>
            <el-form-item label="确认新密码">
              <el-input v-model="pwd.confirm" type="password" show-password placeholder="再输入一次" />
            </el-form-item>
            <el-button type="primary" :loading="changing" @click="changePwd">修改密码</el-button>
          </el-form>
        </div>

        <div class="card" style="margin-top:14px">
          <div class="card-h"><h2>账号信息</h2></div>
          <div class="row"><span>角色</span><b>{{ roleName }}</b></div>
          <div class="row"><span>最后登录</span><b class="num">{{ $fmt(user.lastLoginAt) }}</b></div>
          <div class="row"><span>注册时间</span><b class="num">{{ $fmtDate(user.createTime) }}</b></div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { authApi, UPLOAD_URL } from '@/api'
import { userState, roleName, isStudent, refreshProfile } from '@/store/user'

const CRAFTS = ['扎染', '陶艺', '竹编', '木作', '剪纸']
const user = computed(() => userState.user || {})
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))
const form = reactive({ realName: '', phone: '', avatar: '', craftType: '' })
const pwd = reactive({ oldPassword: '', newPassword: '', confirm: '' })
const saving = ref(false)
const changing = ref(false)

function fill() {
  form.realName = user.value.realName || ''
  form.phone = user.value.phone || ''
  form.avatar = user.value.avatar || ''
  form.craftType = user.value.craftType || ''
}

function onAvatar(res) {
  if (res && res.code === 200) {
    form.avatar = res.data.url
    ElMessage.success('头像已上传，记得点保存')
  } else {
    ElMessage.error(res?.message || '上传失败')
  }
}

async function save() {
  saving.value = true
  try {
    await authApi.updateProfile({ ...form })
    await refreshProfile()
    ElMessage.success('资料已更新')
  } finally { saving.value = false }
}

async function changePwd() {
  if (!pwd.oldPassword || !pwd.newPassword) return ElMessage.warning('请填写原密码与新密码')
  if (pwd.newPassword !== pwd.confirm) return ElMessage.warning('两次输入的新密码不一致')
  changing.value = true
  try {
    await authApi.password({ oldPassword: pwd.oldPassword, newPassword: pwd.newPassword })
    ElMessage.success('密码已修改，下次登录请用新密码')
    pwd.oldPassword = ''; pwd.newPassword = ''; pwd.confirm = ''
  } finally { changing.value = false }
}

onMounted(fill)
</script>

<style scoped>
.wrap.portal { padding-top: 22px; }
.grid { display: grid; grid-template-columns: 1.4fr .8fr; gap: 14px; max-width: 900px; margin: 0 auto; }
.ava-row { display: flex; align-items: center; gap: 16px; }
.ava-row img { width: 64px; height: 64px; border-radius: 50%; object-fit: cover; }
.row { display: flex; justify-content: space-between; font-size: 13.5px; padding: 5px 0; }
.row span { color: var(--t2); }
</style>
