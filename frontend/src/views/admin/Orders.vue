<template>
  <div class="card">
    <div class="card-h">
      <h2>作品订单</h2>
      <span class="muted">共 {{ total }} 单 · 待发货 {{ pendingShip }} 单</span>
      <div class="sp"></div>
      <el-radio-group v-model="tab" size="small" @change="onTab">
        <el-radio-button value="all">全部</el-radio-button>
        <el-radio-button value="0">待付款</el-radio-button>
        <el-radio-button value="1">已付款</el-radio-button>
        <el-radio-button value="2">已发货</el-radio-button>
        <el-radio-button value="3">已完成</el-radio-button>
      </el-radio-group>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="订单号 / 作品 / 买家" clearable @keyup.enter="reload" />
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column label="作品" width="80">
        <template #default="{ row }">
          <img class="thumb" :src="row.artworkImage || '/brand/hero.jpg'" alt="">
        </template>
      </el-table-column>
      <el-table-column prop="orderNo" label="订单号" width="168" />
      <el-table-column label="作品 / 作者" min-width="210">
        <template #default="{ row }">
          <b>{{ row.artworkTitle }}</b>
          <div class="muted" style="font-size: 12px">{{ row.authorName }} · {{ row.craftType }}</div>
        </template>
      </el-table-column>
      <el-table-column prop="buyerName" label="买家" width="102" />
      <el-table-column label="成交价" width="108">
        <template #default="{ row }"><span class="mono">{{ $money(row.amount) }}</span></template>
      </el-table-column>
      <el-table-column label="作者分成" width="108">
        <template #default="{ row }"><span class="mono" style="color: var(--ok)">{{ $money(row.authorShare) }}</span></template>
      </el-table-column>
      <el-table-column label="工坊留存" width="108">
        <template #default="{ row }"><span class="mono">{{ $money(row.platformShare) }}</span></template>
      </el-table-column>
      <el-table-column label="状态" width="92">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="orderTag(row.status)">{{ row.statusText }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="下单 / 发货" width="164">
        <template #default="{ row }">
          <div class="mono muted" style="font-size: 12px">{{ $fmt(row.createTime) }}</div>
          <div v-if="row.shipTime" class="mono muted" style="font-size: 12px">发 {{ $fmt(row.shipTime) }}</div>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="150" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openDetail(row)">详情</el-button>
            <el-button v-if="row.status === 1" link type="success" @click="openShip(row)">发货</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="shipDlg" title="填写快递单号并发货" width="440px" destroy-on-close>
      <p style="margin-top: 0">
        <b>{{ shipRow?.artworkTitle }}</b>
        <span class="muted"> · {{ shipRow?.orderNo }}</span>
      </p>
      <el-input v-model="expressNo" placeholder="如 SF1234567890" clearable />
      <template #footer>
        <el-button @click="shipDlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="doShip">确认发货</el-button>
      </template>
    </el-dialog>

    <el-drawer v-model="drawer" title="订单详情" size="460px">
      <template v-if="detail">
        <div class="d-head">
          <img :src="detail.artworkImage || '/brand/hero.jpg'" alt="">
          <div>
            <b>{{ detail.artworkTitle }}</b>
            <div class="muted mono">{{ detail.orderNo }}</div>
            <el-tag size="small" :type="orderTag(detail.status)" effect="light" style="margin-top: 6px">
              {{ detail.statusText }}
            </el-tag>
          </div>
        </div>
        <el-descriptions :column="1" border style="margin-top: 16px">
          <el-descriptions-item label="买家">{{ detail.buyerName }}</el-descriptions-item>
          <el-descriptions-item label="作者">{{ detail.authorName }} · {{ detail.craftType }}</el-descriptions-item>
          <el-descriptions-item label="成交金额">{{ $money(detail.amount) }}</el-descriptions-item>
          <el-descriptions-item label="作者分成">{{ $money(detail.authorShare) }}</el-descriptions-item>
          <el-descriptions-item label="工坊留存">{{ $money(detail.platformShare) }}</el-descriptions-item>
          <el-descriptions-item label="下单时间">{{ $fmt(detail.createTime) }}</el-descriptions-item>
          <el-descriptions-item label="付款时间">{{ detail.payTime ? $fmt(detail.payTime) : '—' }}</el-descriptions-item>
          <el-descriptions-item label="发货时间">{{ detail.shipTime ? $fmt(detail.shipTime) : '—' }}</el-descriptions-item>
          <el-descriptions-item label="快递单号">{{ detail.expressNo || '—' }}</el-descriptions-item>
          <el-descriptions-item label="完成时间">{{ detail.finishTime ? $fmt(detail.finishTime) : '—' }}</el-descriptions-item>
        </el-descriptions>
      </template>
    </el-drawer>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { orderApi } from '@/api'

const rows = ref([])
const total = ref(0)
const pages = ref(1)
const pendingShip = ref(0)
const loading = ref(false)
const saving = ref(false)
const shipDlg = ref(false)
const drawer = ref(false)
const detail = ref(null)
const shipRow = ref(null)
const expressNo = ref('')
const tab = ref('all')

const q = reactive({ page: 1, size: 10, keyword: '', status: null })

function orderTag(s) { return { 0: 'info', 1: 'warning', 2: 'primary', 3: 'success' }[s] || 'info' }

function onTab() {
  q.status = tab.value === 'all' ? null : Number(tab.value)
  reload()
}

async function load() {
  loading.value = true
  try {
    const d = await orderApi.page({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
      status: q.status ?? undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
    pendingShip.value = (d.records || []).filter(r => r.status === 1).length
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() { q.keyword = ''; q.status = null; tab.value = 'all'; reload() }

async function openDetail(row) {
  detail.value = await orderApi.detail(row.id)
  drawer.value = true
}

function openShip(row) {
  shipRow.value = row
  expressNo.value = ''
  shipDlg.value = true
}

async function doShip() {
  if (!expressNo.value.trim()) return ElMessage.warning('请填写快递单号')
  saving.value = true
  try {
    await orderApi.ship(shipRow.value.id, { expressNo: expressNo.value.trim() })
    ElMessage.success('已发货，买家端状态同步更新')
    shipDlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

onMounted(load)
</script>

<style scoped>
.d-head { display: flex; gap: 14px; align-items: center; }
.d-head img { width: 104px; height: 104px; border-radius: 10px; object-fit: cover; background: var(--brand-l); }
.d-head b { font-size: 15px; }
</style>
