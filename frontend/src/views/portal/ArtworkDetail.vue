<template>
  <div class="wrap">
    <el-page-header content="作品详情" @back="$router.back()" style="margin-bottom: 16px" />

    <div class="top" v-loading="loading">
      <div class="pics">
        <img class="main" :src="current || '/brand/hero.jpg'" alt="">
        <div class="thumbs">
          <img v-for="(img, i) in a.images" :key="i" :src="img" :class="{ on: current === img }"
               alt="" @click="current = img">
        </div>
      </div>
      <div class="info">
        <div class="tags">
          <span class="chip">{{ a.craftType }}</span>
          <span v-if="a.status === 1" class="chip accent">正在出售</span>
          <span v-if="a.status === 2" class="chip grey">已售出</span>
        </div>
        <h1>{{ a.title }}</h1>
        <div class="author">
          <img :src="a.authorAvatar || '/uploads/seed/avatar/01.jpg'" alt="">
          <div>
            <b>{{ a.authorName }}</b>
            <div class="muted small">{{ a.createTime ? $fmtDate(a.createTime) : '' }} 完成 · 用时 {{ a.usedMinutes }} 分钟</div>
          </div>
          <div class="sp" style="flex: 1"></div>
          <el-button :type="a.liked ? 'primary' : 'default'" plain round @click="toggleLike">
            <el-icon><Star /></el-icon>{{ a.likes }}
          </el-button>
        </div>

        <div v-if="a.sourceCourse" class="source">
          <Icon name="course" :size="14" />
          出自课程《{{ a.sourceCourse }}》
        </div>

        <div v-if="a.rating" class="comment-box">
          <div class="ch">
            <el-rate :model-value="a.rating" disabled size="small" />
            <b>{{ ratingText(a.rating) }}</b>
            <div class="sp" style="flex: 1"></div>
            <span class="muted small">传承人点评</span>
          </div>
          <p>{{ a.comment || '传承人只打了星级，没有留下评语。' }}</p>
        </div>

        <div v-if="a.status === 1" class="buy">
          <div class="price">
            <span class="muted small">售价</span>
            <b class="mono">{{ $money(a.price) }}</b>
          </div>
          <el-button type="primary" size="large" style="flex: 1" :loading="buying" @click="buy">
            立即购买
          </el-button>
        </div>
        <div v-else-if="a.status === 2" class="sold">这件作品已经被买走了，去集市看看其他作品 →</div>
        <div v-else class="notsale muted">
          这件作品仅作展示，作者暂未寄售。
          <el-link type="primary" :underline="false" @click="$router.push('/portal/shop')">去作品集市 →</el-link>
        </div>
      </div>
    </div>

    <div class="card" style="margin-top: 16px">
      <div class="card-h"><h2>更多作品</h2></div>
      <div class="wall">
        <div v-for="x in more" :key="x.id" class="art" @click="go(x.id)">
          <img :src="x.cover || '/brand/hero.jpg'" alt="">
          <div class="b">
            <b>{{ x.title }}</b>
            <div class="m">{{ x.authorName }}</div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { artworkApi, orderApi } from '@/api'

const route = useRoute()
const router = useRouter()
const a = ref({ images: [] })
const current = ref('')
const more = ref([])
const loading = ref(false)
const buying = ref(false)

function ratingText(r) {
  return ['待改进', '合格', '不错', '很好', '优秀'][Math.min(4, Math.max(0, r - 1))]
}

async function load() {
  loading.value = true
  try {
    a.value = await artworkApi.detail(route.params.id)
    current.value = a.value.cover
    const w = await artworkApi.wall({ page: 1, size: 6, sort: 'hot' })
    more.value = (w.records || []).filter(x => x.id !== a.value.id).slice(0, 5)
  } finally {
    loading.value = false
  }
}

function go(id) {
  router.push(`/portal/artwork/${id}`)
  load()
}

async function toggleLike() {
  const r = await artworkApi.like(a.value.id)
  a.value.likes = r.likes
  a.value.liked = r.liked
}

async function buy() {
  await ElMessageBox.confirm(
    `确认以 ${a.value.price} 元购买《${a.value.title}》？下单后请在「我买到的」完成付款。`,
    '确认购买', { type: 'warning', confirmButtonText: '确认下单', cancelButtonText: '再看看' })
  buying.value = true
  try {
    const o = await orderApi.create({ artworkId: a.value.id })
    ElMessage.success(`下单成功，订单号 ${o.orderNo}`)
    router.push('/portal/orders')
  } finally {
    buying.value = false
  }
}

watch(() => route.params.id, () => { if (route.params.id) load() })

onMounted(load)
</script>

<style scoped>
.top { display: grid; grid-template-columns: 520px 1fr; gap: 24px; background: #fff; border-radius: 16px; box-shadow: var(--sh); padding: 18px; }
.pics .main { width: 100%; height: 400px; object-fit: cover; border-radius: 12px; background: var(--brand-l); display: block; }
.thumbs { display: flex; gap: 8px; margin-top: 10px; }
.thumbs img { width: 66px; height: 58px; border-radius: 8px; object-fit: cover; cursor: pointer; border: 2px solid transparent; }
.thumbs img.on { border-color: var(--accent); }
.info h1 { font-size: 23px; margin: 10px 0 14px; }
.tags { display: flex; gap: 8px; }
.chip.accent { background: var(--accent-l); color: var(--accent); }
.chip.grey { background: #F1EFEA; color: var(--t2); }
.author { display: flex; align-items: center; gap: 10px; padding: 12px 0; border-bottom: 1px dashed var(--line); }
.author img { width: 40px; height: 40px; border-radius: 50%; object-fit: cover; background: var(--brand-l); }
.small { font-size: 12px; }
.source {
  display: flex; align-items: center; gap: 6px; margin-top: 12px; font-size: 13px;
  color: var(--brand); background: var(--brand-l); border-radius: 10px; padding: 8px 12px;
}
.comment-box { margin-top: 14px; background: #FBF8F2; border-radius: 12px; padding: 12px 14px; }
.comment-box .ch { display: flex; align-items: center; gap: 8px; }
.comment-box p { margin: 8px 0 0; font-size: 13px; color: var(--t2); line-height: 1.8; }
.buy { display: flex; align-items: center; gap: 16px; margin-top: 18px; }
.buy .price b { font-size: 26px; color: var(--accent); display: block; line-height: 1.2; }
.sold, .notsale { margin-top: 16px; font-size: 13px; }
.sold { color: var(--t2); background: #F5F3EE; border-radius: 10px; padding: 10px 12px; }
</style>
