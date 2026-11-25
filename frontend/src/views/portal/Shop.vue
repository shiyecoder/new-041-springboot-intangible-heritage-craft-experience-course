<template>
  <div class="wrap">
    <div class="shop-head">
      <div>
        <div class="page-title">作品集市</div>
        <div class="page-sub" style="margin: 0">
          工坊审核通过的学员作品，可直接下单购买；成交后 70% 归作者
        </div>
      </div>
      <div class="sp" style="flex: 1"></div>
      <div class="summary">
        <div><b class="num">{{ total }}</b><span>件在售</span></div>
        <div><b class="num">{{ minPrice ? $money(minPrice) : '—' }}</b><span>最低价</span></div>
      </div>
    </div>

    <div class="filters">
      <el-select v-model="q.craftType" placeholder="全部工艺" clearable @change="reload">
        <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
      </el-select>
      <el-radio-group v-model="sortBy" @change="sortLocal">
        <el-radio-button value="default">默认排序</el-radio-button>
        <el-radio-button value="asc">价格从低到高</el-radio-button>
        <el-radio-button value="desc">价格从高到低</el-radio-button>
      </el-radio-group>
    </div>

    <div class="grid" v-loading="loading">
      <div v-for="a in view" :key="a.id" class="sp-card">
        <div class="pic" @click="$router.push(`/portal/artwork/${a.id}`)">
          <img :src="a.cover || '/brand/hero.jpg'" alt="">
        </div>
        <div class="b">
          <b class="t" @click="$router.push(`/portal/artwork/${a.id}`)">{{ a.title }}</b>
          <div class="muted small">{{ a.authorName }} · {{ a.craftType }}</div>
          <div class="r">
            <div>
              <div class="mono price">{{ $money(a.price) }}</div>
              <div class="muted tiny">作者得 {{ $money(a.price * 0.7) }}</div>
            </div>
            <div class="sp" style="flex: 1"></div>
            <el-button type="primary" size="small" :loading="buyingId === a.id" @click="buy(a)">购买</el-button>
          </div>
        </div>
      </div>
      <div v-if="!loading && !view.length" class="empty" style="grid-column: 1 / -1">
        集市暂时没有在售作品，去作品墙逛逛 → <el-link type="primary" :underline="false"
          @click="$router.push('/portal/artworks')">学员作品墙</el-link>
      </div>
    </div>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ maxPage }} 页，共 {{ total }} 件</span>
      <el-pagination v-model:current-page="q.page" :page-size="q.size" :total="total"
                     layout="prev, pager, next" background @change="load" />
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { artworkApi, orderApi } from '@/api'

const router = useRouter()
const list = ref([])
const total = ref(0)
const loading = ref(false)
const buyingId = ref(null)
const sortBy = ref('default')
const craftTypes = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])

const q = reactive({ page: 1, size: 12, craftType: '' })
const maxPage = computed(() => Math.max(1, Math.ceil(total.value / q.size)))

/** 当前页内按价格重排，避免为一个排序再打一次接口 */
const sorted = computed(() => {
  const arr = [...list.value]
  if (sortBy.value === 'asc') arr.sort((a, b) => Number(a.price) - Number(b.price))
  if (sortBy.value === 'desc') arr.sort((a, b) => Number(b.price) - Number(a.price))
  return arr
})
const view = computed(() => sorted.value)
const minPrice = computed(() => {
  const ps = list.value.map(x => Number(x.price)).filter(n => n > 0)
  return ps.length ? Math.min(...ps) : 0
})

async function load() {
  loading.value = true
  try {
    const d = await artworkApi.wall({
      page: q.page, size: q.size, sort: 'sale', craftType: q.craftType || undefined
    })
    list.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function sortLocal() { /* 计算属性自动重排，无需请求 */ }

async function buy(a) {
  await ElMessageBox.confirm(
    `确认购买《${a.title}》？金额 ${a.price} 元，下单后请在「我买到的」完成付款。`,
    '确认购买', { type: 'warning', confirmButtonText: '确认下单', cancelButtonText: '再看看' })
  buyingId.value = a.id
  try {
    const o = await orderApi.create({ artworkId: a.id })
    ElMessage.success(`下单成功，订单号 ${o.orderNo}`)
    router.push('/portal/orders')
  } finally {
    buyingId.value = null
  }
}

onMounted(load)
</script>

<style scoped>
.shop-head { display: flex; align-items: flex-start; gap: 20px; margin-bottom: 18px; }
.summary { display: flex; gap: 26px; text-align: right; }
.summary b { font-size: 22px; display: block; color: var(--accent); }
.summary span { font-size: 12px; color: var(--t3); }
.grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; min-height: 200px; }
.sp-card { background: #fff; border-radius: 14px; overflow: hidden; box-shadow: var(--sh); transition: .18s; }
.sp-card:hover { transform: translateY(-3px); box-shadow: var(--sh2); }
.pic img { width: 100%; aspect-ratio: 1/1.02; object-fit: cover; display: block; cursor: pointer; background: var(--brand-l); }
.sp-card .b { padding: 10px 12px 12px; }
.sp-card .t { font-size: 14px; display: block; cursor: pointer; }
.sp-card .t:hover { color: var(--brand); }
.small { font-size: 12px; }
.tiny { font-size: 11.5px; }
.r { display: flex; align-items: center; margin-top: 8px; }
.price { font-size: 18px; color: var(--accent); line-height: 1.2; }
</style>
