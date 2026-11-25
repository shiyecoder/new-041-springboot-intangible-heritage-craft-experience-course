<template>
  <div class="card">
    <div class="card-h">
      <h2>操作日志</h2>
      <span class="muted">共 {{ total }} 条 · 由 AOP 切面自动记录增删改操作</span>
      <div class="sp"></div>
      <el-button plain :loading="loading" @click="load">刷新</el-button>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="操作人 / 动作 / 接口" clearable @keyup.enter="reload" />
      <el-select v-model="q.module" placeholder="全部模块" clearable @change="reload">
        <el-option v-for="m in modules" :key="m" :label="m" :value="m" />
      </el-select>
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column label="时间" width="150">
        <template #default="{ row }"><span class="mono">{{ $fmt(row.createTime) }}</span></template>
      </el-table-column>
      <el-table-column prop="operatorName" label="操作人" width="106" />
      <el-table-column label="模块" width="112">
        <template #default="{ row }"><span class="chip">{{ row.module }}</span></template>
      </el-table-column>
      <el-table-column prop="action" label="操作" width="132" />
      <el-table-column label="请求" min-width="230">
        <template #default="{ row }">
          <code>{{ row.requestMethod }}</code>
          <span class="muted mono" style="margin-left: 6px">{{ row.requestUri }}</span>
        </template>
      </el-table-column>
      <el-table-column label="IP" width="128">
        <template #default="{ row }"><span class="mono muted">{{ row.ip || '—' }}</span></template>
      </el-table-column>
      <el-table-column label="耗时" width="90">
        <template #default="{ row }">
          <span class="mono" :style="{ color: row.costMs > 500 ? 'var(--warn)' : 'var(--t2)' }">
            {{ row.costMs }} ms
          </span>
        </template>
      </el-table-column>
      <el-table-column label="参数" min-width="200">
        <template #default="{ row }">
          <span class="muted mono" style="font-size: 12px">{{ brief(row.params) }}</span>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { logApi } from '@/api'

const rows = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const modules = ['课程管理', '排期管理', '约课管理', '材料包', '材料消耗', '作品审核',
  '寄售审核', '分成结算', '公告管理', '账号管理', '角色管理', '菜单管理']

const q = reactive({ page: 1, size: 10, keyword: '', module: '' })

function brief(p) {
  if (!p) return '—'
  const s = String(p).replace(/\s+/g, ' ')
  return s.length > 52 ? s.slice(0, 52) + '…' : s
}

async function load() {
  loading.value = true
  try {
    const d = await logApi.list({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
      module: q.module || undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() { q.keyword = ''; q.module = ''; reload() }

onMounted(load)
</script>

<style>
code { background: var(--brand-l); color: var(--brand-d); padding: 1px 7px; border-radius: 6px; font-size: 12.5px; }
</style>
