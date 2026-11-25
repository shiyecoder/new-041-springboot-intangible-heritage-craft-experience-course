<template>
  <div class="wrap">
    <div class="page-title">学员作品墙</div>
    <div class="page-sub">每一件都来自工坊的一堂课，由传承人点评、同学点赞</div>

    <div class="filters">
      <el-select v-model="q.craftType" placeholder="全部工艺" clearable @change="reload">
        <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
      </el-select>
      <el-radio-group v-model="q.sort" @change="reload">
        <el-radio-button value="hot">最受欢迎</el-radio-button>
        <el-radio-button value="latest">最新上传</el-radio-button>
        <el-radio-button value="sale">可购买</el-radio-button>
      </el-radio-group>
      <div class="sp" style="flex: 1"></div>
      <el-button type="primary" plain @click="$router.push('/portal/upload')">
        <el-icon><Plus /></el-icon>上传我的作品
      </el-button>
    </div>

    <div class="wall" v-loading="loading">
      <div v-for="a in rows" :key="a.id" class="art" @click="$router.push(`/portal/artwork/${a.id}`)">
        <div class="img-box">
          <img :src="a.cover || '/brand/hero.jpg'" alt="">
          <span v-if="a.status === 1" class="sale-tag">可购买</span>
        </div>
        <div class="b">
          <b>{{ a.title }}</b>
          <div class="m">
            <Icon name="user" :size="12" />{{ a.authorName }}
            <div class="sp" style="flex: 1"></div>
            <Icon name="star" :size="12" />{{ a.likes }}
          </div>
          <div class="m2">
            <span class="chip">{{ a.craftType }}</span>
            <span v-if="a.rating" class="stars">{{ a.rating }}★</span>
            <span v-if="a.price" class="mono price">{{ $money(a.price) }}</span>
          </div>
        </div>
      </div>
      <div v-if="!loading && !rows.length" class="empty" style="grid-column: 1 / -1">
        还没有作品，来当第一个上传的人吧。
      </div>
    </div>

    <div class="pager">
      <span class="muted">共 {{ total }} 件作品</span>
      <el-pagination v-model:current-page="q.page" :page-size="q.size" :total="total"
                     layout="prev, pager, next" background @change="load" />
    </div>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { artworkApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const craftTypes = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])
const q = reactive({ page: 1, size: 15, craftType: '', sort: 'hot' })

async function load() {
  loading.value = true
  try {
    const d = await artworkApi.wall({
      page: q.page, size: q.size,
      craftType: q.craftType || undefined,
      sort: q.sort
    })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }

onMounted(load)
</script>

<style scoped>
.img-box { position: relative; }
.sale-tag {
  position: absolute; left: 10px; top: 10px; background: var(--accent); color: #fff;
  font-size: 11px; border-radius: 99px; padding: 2px 9px;
}
.m2 { display: flex; align-items: center; gap: 6px; margin-top: 6px; }
.m2 .stars { font-size: 11.5px; color: var(--accent); }
.m2 .price { font-size: 12.5px; color: var(--accent); margin-left: auto; }
</style>
