<template>
  <div class="card">
    <div class="card-h">
      <h2>公告管理</h2>
      <span class="muted">共 {{ total }} 条 · 仅「已发布」的公告会出现在门户</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd">
        <el-icon><Plus /></el-icon>发布公告
      </el-button>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="公告标题" clearable @keyup.enter="reload" />
      <el-select v-model="q.status" placeholder="全部状态" clearable @change="reload">
        <el-option label="草稿" :value="0" />
        <el-option label="已发布" :value="1" />
        <el-option label="已下线" :value="2" />
      </el-select>
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column prop="title" label="公告标题" min-width="240">
        <template #default="{ row }"><b>{{ row.title }}</b></template>
      </el-table-column>
      <el-table-column label="面向对象" width="112">
        <template #default="{ row }">
          <span class="chip">{{ targetText(row.targetRole) }}</span>
        </template>
      </el-table-column>
      <el-table-column label="内容摘要" min-width="240">
        <template #default="{ row }">
          <span class="muted">{{ brief(row.content) }}</span>
        </template>
      </el-table-column>
      <el-table-column label="状态" width="94">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="statusTag(row.publishStatus)">
            {{ statusText(row.publishStatus) }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="发布时间" width="140">
        <template #default="{ row }"><span class="mono muted">{{ $fmt(row.publishAt) }}</span></template>
      </el-table-column>
      <el-table-column label="操作" width="200" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="success" @click="toggle(row)">
              {{ row.publishStatus === 1 ? '下线' : '发布' }}
            </el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑公告' : '发布公告'" width="680px" destroy-on-close>
      <el-form :model="form" label-width="88px">
        <el-form-item label="标题" required>
          <el-input v-model="form.title" maxlength="50" show-word-limit placeholder="如：国庆期间工坊开课安排" />
        </el-form-item>
        <el-row :gutter="16">
          <el-col :span="12">
            <el-form-item label="面向对象">
              <el-select v-model="form.targetRole" style="width: 100%">
                <el-option label="全部用户" value="all" />
                <el-option label="仅学员" value="student" />
                <el-option label="仅传承人" value="inheritor" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="发布状态">
              <el-select v-model="form.publishStatus" style="width: 100%">
                <el-option label="草稿" :value="0" />
                <el-option label="立即发布" :value="1" />
              </el-select>
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="正文" required>
          <el-input v-model="form.content" type="textarea" :rows="8" maxlength="1200" show-word-limit
                    placeholder="写清时间、地点、注意事项" />
        </el-form-item>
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
import { noticeApi } from '@/api'

const rows = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)

const q = reactive({ page: 1, size: 10, keyword: '', status: null })
const form = reactive(blank())

function blank() {
  return { id: null, title: '', content: '', targetRole: 'all', publishStatus: 1 }
}

function targetText(t) { return { all: '全部用户', student: '仅学员', inheritor: '仅传承人' }[t] || '全部用户' }
function statusText(s) { return { 0: '草稿', 1: '已发布', 2: '已下线' }[s] || '—' }
function statusTag(s) { return { 0: 'info', 1: 'success', 2: 'warning' }[s] || 'info' }
function brief(c) {
  if (!c) return '—'
  const s = String(c).replace(/\s+/g, ' ')
  return s.length > 46 ? s.slice(0, 46) + '…' : s
}

async function load() {
  loading.value = true
  try {
    const d = await noticeApi.list({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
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
function resetQ() { q.keyword = ''; q.status = null; reload() }

function openAdd() {
  Object.assign(form, blank())
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, blank(), {
    id: row.id, title: row.title, content: row.content,
    targetRole: row.targetRole || 'all', publishStatus: row.publishStatus
  })
  dlg.value = true
}

async function submit() {
  if (!form.title.trim()) return ElMessage.warning('请填写公告标题')
  if (!form.content.trim()) return ElMessage.warning('请填写公告正文')
  saving.value = true
  try {
    if (form.id) await noticeApi.update(form.id, { ...form })
    else await noticeApi.add({ ...form })
    ElMessage.success('已保存')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function toggle(row) {
  const next = row.publishStatus === 1 ? 2 : 1
  await noticeApi.update(row.id, { ...row, publishStatus: next })
  ElMessage.success(next === 1 ? '已发布到门户' : '已下线')
  load()
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除公告「${row.title}」？`, '删除公告',
    { type: 'warning', confirmButtonText: '确认删除', cancelButtonText: '再想想' })
  await noticeApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(load)
</script>
