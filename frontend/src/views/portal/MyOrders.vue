<template>
  <div class="wrap">
    <div class="page-title">我买到的</div>
    <div class="page-sub">下单后需完成付款，工坊发货后可确认收货，收货即完成并生成作者结算</div>

    <div class="tabs">
      <div v-for="t in tabs" :key="t.l" class="tab" :class="{ on: status === t.v }" @click="switchTab(t.v)">
        {{ t.l }}
      </div>
    </div>

    <div class="list" v-loading="loading">
      <div v-for="o in rows" :key="o.id" class="od">
        <img :src="o.artworkImage || '/brand/hero.jpg'" alt="">
        <div class="bd">
          <div class="r1">
            <b>{{ o.artworkTitle }}</b>
            <el-tag size="small" effect="light" :type="statusTag(o.status)">{{ o.statusText }}</el-tag>
            <div class="sp" style="flex: 1"></div>
            <span class="mono muted small">{{ o.orderNo }}</span>
          </div>
          <div class="r2 muted small">
            作者 {{ o.authorName }} · {{ o.craftType }} · 下单 {{ $fmt(o.createTime) }}
          </div>
          <div v-if="o.expressNo" class="r2 muted small">
            快递单号 <span class="mono">{{ o.expressNo }}</span>
            <span v-if="o.shipTime"> · 发货 {{ $fmt(o.shipTime) }}</span>
          </div>
          <div class="r3">
            <div class="mono price">{{ $money(o.amount) }}</div>
            <div class="sp" style="flex: 1"></div>
            <el-button v-if="o.status === 0" type="primary" size="small" :loading="busy === o.id" @click="pay(o)">
              去付款
            </el-button>
            <el-button v-if="o.status === 2" type="primary" size="small" :loading="busy === o.id" @click="finish(o)">
              确认收货
            </el-button>
            <el-button v-if="o.status === 1" size="small" disabled>等待工坊发货</el-button>
            <el-button size="small" plain @click="$router.push(`/portal/artwork/${o.artworkId}`)">看作品</el-button>
          </div>
        </div>
      </div>
      <div v-if="!loading && !rows.length" class="empty">
        还没有买过作品，去集市看看 →
        <el-link type="primary" :underline="false" @click="$router.push('/portal/shop')">作品集市</el-link>
      </div>
    </div>

    <div class="pager">
      <span class="muted">共 {{ total }} 单</span>
      <el-pagination v-model:current-page="q.page" :page-size="q.size" :total="total"
                     layout="prev, pager, next" background @change="load" />
    </div>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { orderApi } from '@/api'

const tabs = [
  { l: '全部', v: null },
  { l: '待付款', v: 0 },
  { l: '待发货', v: 1 },
  { l: '待收货', v: 2 },
  { l: '已完成', v: 3 }
]

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const busy = ref(null)
const status = ref(null)
const q = reactive({ page: 1, size: 6 })

function statusTag(s) { return { 0: 'info', 1: 'warning', 2: 'primary', 3: 'success' }[s] || 'info' }

async function load() {
  loading.value = true
  try {
    const d = await orderApi.mine({
      page: q.page, size: q.size,
      status: status.value === null ? undefined : status.value
    })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function switchTab(v) { status.value = v; q.page = 1; load() }

async function pay(o) {
  await ElMessageBox.confirm(`确认支付 ${o.amount} 元购买《${o.artworkTitle}》？`, '确认付款',
    { type: 'warning', confirmButtonText: '确认支付', cancelButtonText: '取消' })
  busy.value = o.id
  try {
    await orderApi.pay(o.id)
    ElMessage.success('付款成功，等待工坊发货')
    load()
  } finally {
    busy.value = null
  }
}

async function finish(o) {
  await ElMessageBox.confirm(
    '确认收货后订单完成，作者分成结算单会同步生成，操作不可撤回。确认已收到作品？',
    '确认收货', { type: 'warning', confirmButtonText: '确认收货', cancelButtonText: '还没收到' })
  busy.value = o.id
  try {
    const r = await orderApi.finish(o.id)
    ElMessage.success(`订单已完成，结算单 ${r.settleNo || ''}`)
    load()
  } finally {
    busy.value = null
  }
}

onMounted(load)
</script>

<style scoped>
.tabs { display: flex; gap: 6px; margin-bottom: 14px; }
.tab {
  padding: 6px 15px; border-radius: 99px; font-size: 13.5px; cursor: pointer;
  color: var(--t2); background: #fff; border: 1px solid var(--line);
}
.tab.on { background: var(--brand); color: #fff; border-color: var(--brand); }
.list { display: flex; flex-direction: column; gap: 12px; min-height: 160px; }
.od { display: flex; gap: 14px; background: #fff; border-radius: 14px; box-shadow: var(--sh); padding: 12px; }
.od > img { width: 104px; height: 104px; border-radius: 10px; object-fit: cover; background: var(--brand-l); flex: none; }
.bd { flex: 1; min-width: 0; display: flex; flex-direction: column; justify-content: center; gap: 5px; }
.r1 { display: flex; align-items: center; gap: 8px; }
.r1 b { font-size: 15px; }
.r3 { display: flex; align-items: center; gap: 10px; }
.price { font-size: 18px; color: var(--accent); }
.small { font-size: 12px; }
</style>
