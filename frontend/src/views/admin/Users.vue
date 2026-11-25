<template>
  <div class="card">
    <div class="card-h">
      <h2>账号管理</h2>
      <span class="muted">共 {{ total }} 个账号 · 学员账号由门户自助注册</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd">
        <el-icon><Plus /></el-icon>新增账号
      </el-button>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="账号 / 姓名 / 手机号" clearable @keyup.enter="reload" />
      <el-select v-model="q.roleCode" placeholder="全部角色" clearable @change="reload">
        <el-option label="工坊运营" value="operator" />
        <el-option label="传承人" value="inheritor" />
        <el-option label="学员" value="student" />
      </el-select>
      <el-select v-model="q.status" placeholder="全部状态" clearable @change="reload">
        <el-option label="正常" :value="1" />
        <el-option label="已禁用" :value="0" />
      </el-select>
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column label="头像" width="66">
        <template #default="{ row }">
          <img class="ava" :src="row.avatar || '/uploads/seed/avatar/01.jpg'" alt="">
        </template>
      </el-table-column>
      <el-table-column prop="username" label="登录账号" width="130" />
      <el-table-column prop="realName" label="姓名" width="110" />
      <el-table-column label="角色" width="102">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="roleTag(row.roleCode)">{{ roleText(row.roleCode) }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="专长工艺" width="102">
        <template #default="{ row }">
          <span v-if="row.craftType" class="chip">{{ row.craftType }}</span>
          <span v-else class="muted">—</span>
        </template>
      </el-table-column>
      <el-table-column prop="phone" label="手机号" width="128" />
      <el-table-column label="状态" width="88">
        <template #default="{ row }">
          <span :style="{ color: row.status === 1 ? 'var(--ok)' : 'var(--danger)' }">
            {{ row.status === 1 ? '正常' : '已禁用' }}
          </span>
        </template>
      </el-table-column>
      <el-table-column label="最近登录" width="140">
        <template #default="{ row }">
          <span class="mono muted">{{ row.lastLoginAt ? $fmt(row.lastLoginAt) : '从未登录' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="216" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="warning" @click="reset(row)">重置密码</el-button>
            <el-button v-if="row.status === 1" link type="danger" @click="disable(row)">禁用</el-button>
            <el-button v-else link type="success" @click="enable(row)">启用</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑账号' : '新增账号'" width="600px" destroy-on-close>
      <el-form :model="form" label-width="92px">
        <el-row :gutter="16">
          <el-col :span="12">
            <el-form-item label="登录账号" :required="!form.id">
              <el-input v-model="form.username" :disabled="!!form.id" maxlength="20" placeholder="至少 3 位" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="姓名" required>
              <el-input v-model="form.realName" maxlength="16" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="角色">
              <el-select v-model="form.roleCode" style="width: 100%">
                <el-option label="工坊运营" value="operator" />
                <el-option label="传承人" value="inheritor" />
                <el-option label="学员" value="student" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="专长工艺">
              <el-select v-model="form.craftType" clearable placeholder="非传承人可留空" style="width: 100%">
                <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="手机号">
              <el-input v-model="form.phone" maxlength="11" placeholder="11 位手机号" />
            </el-form-item>
          </el-col>
          <el-col v-if="!form.id" :span="12">
            <el-form-item label="初始密码">
              <el-input v-model="form.password" placeholder="留空默认 123456" />
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item label="头像">
              <div style="display: flex; gap: 12px; align-items: center">
                <img class="ava" style="width: 56px; height: 56px" :src="form.avatar || '/uploads/seed/avatar/01.jpg'" alt="">
                <el-upload :show-file-list="false" :http-request="uploadAvatar" accept="image/*">
                  <el-button plain>上传头像</el-button>
                </el-upload>
              </div>
            </el-form-item>
          </el-col>
        </el-row>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submit">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { userApi, UPLOAD_URL } from '@/api'

const rows = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const craftTypes = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])

const q = reactive({ page: 1, size: 10, keyword: '', roleCode: '', status: null })
const form = reactive(blank())

function blank() {
  return { id: null, username: '', realName: '', phone: '', roleCode: 'inheritor',
    craftType: '', avatar: '', password: '' }
}

function roleText(r) { return { operator: '工坊运营', inheritor: '传承人', student: '学员' }[r] || r }
function roleTag(r) { return { operator: 'primary', inheritor: 'warning', student: 'success' }[r] || 'info' }

async function load() {
  loading.value = true
  try {
    const d = await userApi.list({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
      roleCode: q.roleCode || undefined,
      status: q.status ?? undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() { q.keyword = ''; q.roleCode = ''; q.status = null; reload() }

function openAdd() {
  Object.assign(form, blank())
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, blank(), {
    id: row.id, username: row.username, realName: row.realName, phone: row.phone || '',
    roleCode: row.roleCode, craftType: row.craftType || '', avatar: row.avatar || ''
  })
  dlg.value = true
}

async function uploadAvatar(opt) {
  const fd = new FormData()
  fd.append('file', opt.file)
  fd.append('bizType', 'avatar')
  const res = await fetch(UPLOAD_URL, {
    method: 'POST',
    headers: { Authorization: 'Bearer ' + localStorage.getItem('token') },
    body: fd
  }).then(r => r.json())
  if (res.code !== 200) return ElMessage.error(res.message || '上传失败')
  form.avatar = res.data.url
}

async function submit() {
  if (!form.realName.trim()) return ElMessage.warning('请填写姓名')
  saving.value = true
  try {
    if (form.id) {
      await userApi.update(form.id, {
        realName: form.realName, phone: form.phone, roleCode: form.roleCode,
        craftType: form.craftType, avatar: form.avatar
      })
    } else {
      if (!form.username.trim() || form.username.trim().length < 3) {
        saving.value = false
        return ElMessage.warning('登录账号至少 3 位')
      }
      await userApi.add({ ...form })
    }
    ElMessage.success('已保存')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function reset(row) {
  await ElMessageBox.confirm(`将「${row.realName}」的密码重置为 123456？`, '重置密码',
    { type: 'warning', confirmButtonText: '确认重置', cancelButtonText: '取消' })
  await userApi.reset(row.id)
  ElMessage.success('密码已重置为 123456')
}

async function disable(row) {
  await ElMessageBox.confirm(`禁用后「${row.realName}」将无法登录，历史数据保留。确认禁用？`, '禁用账号',
    { type: 'warning', confirmButtonText: '确认禁用', cancelButtonText: '取消' })
  await userApi.remove(row.id)
  ElMessage.success('已禁用')
  load()
}

async function enable(row) {
  await userApi.update(row.id, { status: '1' })
  ElMessage.success('已启用')
  load()
}

onMounted(load)
</script>

<style scoped>
.ava { width: 34px; height: 34px; border-radius: 50%; object-fit: cover; background: var(--brand-l); }
</style>
