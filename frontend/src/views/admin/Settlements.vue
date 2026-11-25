<template>
  <div class="card">
    <div class="card-h">
      <h2>分成结算</h2>
      <span class="muted">成交完成后按 {{ Math.round(rate * 100) }} : {{ Math.round((1 - rate) * 100) }} 生成结算单</span>
      <div class="sp"></div>
      <el-button plain :loading="loading" @click="load">刷新</el-button>
    </div>

    <div class="sum">
      <div class="stat o">
        <div class="k">待结算金额</div>
        <div class="v mono">{{ $money(sum.pending) }}</div>
        <div class="d">{{ agg.pendingCount }} 笔待打款</div>
      </div>
      <div class="stat g">
        <div class="k">已结算金额</div>
        <div class="v mono">{{ $money(sum.done) }}</div>
        <div class="d">{{ agg.doneCount }} 笔已完成</div>
      </div>
      <div class="stat">
        <div class="k">工坊留存合计</div>
        <div class="v mono">{{ $money(agg.platform) }}</div>
        <div class="d">按已生成结算单累计</div>
      </div>
      <div class="stat b">
        <div class="k">涉及传承人</div>
        <div class="v mono">{{ agg.authors }}</div>
        <div class="d">有分成记录的作者数</div>
      </div>
    </div>

    <div class="filters" style="margin-top: 16px">
      <el-input v-model="q.keyword" placeholder="结算单号 / 作者 / 订单号" clearable @keyup.enter="reload" />
      <el-select v-model="q.status" placeholder="全部状态" clearable @change="reload">
        <el-option label="待结算" :value="0" />
        <el-option label="已结算" :value="1" />
      </el-select>
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column prop="settleNo" label="结算单号" width="172" />
      <el-table-column prop="orderNo" label="关联订单" width="168" />
      <el-table-column prop="authorName" label="传承人" width="112" />
      <el-table-column label="成交总额" width="112">
        <template #default="{ row }"><span class="mono">{{ $money(row.total) }}</span></template>
      </el-table-column>
      <el-table-column label="作者应得" width="118">
        <template #default="{ row }">
          <b class="mono" style="color: var(--ok)">{{ $money(row.authorAmount) }}</b>
        </template>
      </el-table-column>
      <el-table-column label="工坊留存" width="112">
        <template #default="{ row }"><span class="mono">{{ $money(row.workshopAmount) }}</span></template>
      </el-table-column>
      <el-table-column label="状态" width="94">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="row.status === 1 ? 'success' : 'warning'">
            {{ row.statusText }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="生成 / 结算" width="164">
        <template #default="{ row }">
          <div class="mono muted" style="font-size: 12px">{{ $fmt(row.createTime) }}</div>
          <div v-if="row.settleTime" class="mono muted" style="font-size: 12px">结 {{ $fmt(row.settleTime) }}</div>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="110" fixed="right">
        <template #default="{ row }">
          <el-button v-if="row.status === 0" link type="primary" @click="settle(row)">确认结算</el-button>
          <span v-else class="muted" style="font-size: 12.5px">已完成</span>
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
import { ElMessage, ElMessageBox } from 'element-plus'
import { settleApi } from '@/api'

const rows = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const agg = reactive({ pendingCount: 0, doneCount: 0, platform: 0, authors: 0 })
const sum = ref({ pending: 0, done: 0 })
const rate = ref(Number(import.meta.env.VITE_AUTHOR_SHARE || 0.7))

const q = reactive({ page: 1, size: 10, keyword: '', status: null })

async function load() {
  loading.value = true
  try {
    const [d, s, all] = await Promise.all([
      settleApi.page({
        page: q.page, size: q.size,
        keyword: q.keyword || undefined,
        status: q.status ?? undefined
      }),
      settleApi.summary(),
      settleApi.page({ page: 1, size: 500 })
    ])
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
    sum.value = s || sum.value

    const list = all.records || []
    agg.pendingCount = list.filter(r => r.status === 0).length
    agg.doneCount = list.filter(r => r.status === 1).length
    agg.platform = list.reduce((n, r) => n + Number(r.workshopAmount || 0), 0)
    agg.authors = new Set(list.map(r => r.authorId)).size
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() { q.keyword = ''; q.status = null; reload() }

async function settle(row) {
  await ElMessageBox.confirm(
    `确认向「${row.authorName}」结算 ${row.authorAmount} 元？结算后状态置为已结算，不可撤回。`,
    '确认结算', { type: 'warning', confirmButtonText: '确认结算', cancelButtonText: '取消' })
  await settleApi.settle(row.id)
  ElMessage.success('已结算')
  load()
}

onMounted(load)
</script>

<style scoped>
.sum { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; }
</style>
