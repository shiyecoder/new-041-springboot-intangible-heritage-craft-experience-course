<template>
  <div class="wrap">
    <div class="page-title">体验课程</div>
    <div class="page-sub">五类非遗工艺、{{ list.length }} 门课程，全部小班授课，材料费已含耗材</div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="搜索课程名称" clearable @keyup.enter="load" />
      <el-select v-model="q.craftType" placeholder="全部工艺" clearable @change="load">
        <el-option v-for="t in types" :key="t" :label="t" :value="t" />
      </el-select>
      <el-select v-model="q.difficulty" placeholder="全部难度" clearable @change="load">
        <el-option label="入门" :value="1" />
        <el-option label="进阶" :value="2" />
        <el-option label="高阶" :value="3" />
      </el-select>
      <el-select v-model="q.maxDuration" placeholder="课程时长" clearable @change="load">
        <el-option label="2 小时以内" :value="120" />
        <el-option label="3 小时以内" :value="180" />
        <el-option label="半天以内" :value="300" />
      </el-select>
      <el-button type="primary" @click="load">查询</el-button>
      <el-button @click="reset">重置</el-button>
    </div>

    <div class="cards" v-loading="loading">
      <div v-for="c in view" :key="c.id" class="pcard" @click="$router.push(`/portal/course/${c.id}`)">
        <img :src="c.cover || '/brand/hero.jpg'" alt="">
        <div class="b">
          <div class="row1">
            <span class="chip">{{ c.craftType }}</span>
            <span class="muted">{{ c.difficultyText }}</span>
            <div class="sp"></div>
            <b class="mono" style="color: var(--accent)">{{ $money(c.materialFee) }}</b>
          </div>
          <h3>{{ c.name }}</h3>
          <div class="muted small">{{ c.inheritorName }} 授课 · {{ c.duration }} 分钟 · 每场 {{ c.capacity }} 人</div>
          <p class="intro">{{ brief(c.intro) }}</p>
          <div class="nextslot" v-if="c.nextSlot">
            <Icon name="clock" :size="13" />
            最近 {{ $fmt(c.nextSlot.startTime) }} · 余 {{ c.nextSlot.remain }} 位
          </div>
          <div class="nextslot empty-slot" v-else>暂无开放场次</div>
        </div>
      </div>
      <div v-if="!loading && !view.length" class="empty" style="grid-column: 1 / -1">
        没有符合条件的课程，换个筛选条件试试。
      </div>
    </div>

    <div class="pager">
      <span class="muted">共 {{ list.length }} 门课程，第 {{ page }} / {{ maxPage }} 页</span>
      <el-pagination v-model:current-page="page" :page-size="pageSize" :total="list.length"
                     layout="prev, pager, next" background />
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { publicApi } from '@/api'

const list = ref([])
const types = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])
const loading = ref(false)
const page = ref(1)
const pageSize = 12

const q = reactive({ keyword: '', craftType: '', difficulty: null, maxDuration: null })

const maxPage = computed(() => Math.max(1, Math.ceil(list.value.length / pageSize)))
const view = computed(() => list.value.slice((page.value - 1) * pageSize, page.value * pageSize))

function brief(s) {
  if (!s) return ''
  const t = String(s).replace(/\s+/g, ' ')
  return t.length > 62 ? t.slice(0, 62) + '…' : t
}

async function load() {
  loading.value = true
  page.value = 1
  try {
    list.value = (await publicApi.courses({
      keyword: q.keyword || undefined,
      craftType: q.craftType || undefined,
      difficulty: q.difficulty ?? undefined,
      maxDuration: q.maxDuration ?? undefined
    })) || []
  } finally {
    loading.value = false
  }
}

function reset() {
  q.keyword = ''
  q.craftType = ''
  q.difficulty = null
  q.maxDuration = null
  load()
}

onMounted(load)
</script>

<style scoped>
.cards { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; min-height: 200px; }
.pcard h3 { font-size: 15px; font-weight: 600; margin: 6px 0 3px; }
.pcard .row1 { display: flex; align-items: center; gap: 8px; }
.pcard .row1 .sp { flex: 1; }
.small { font-size: 12px; }
.intro { font-size: 12.5px; color: var(--t2); margin: 8px 0 0; line-height: 1.7; height: 42px; overflow: hidden; }
.nextslot {
  display: flex; align-items: center; gap: 5px; margin-top: 9px; font-size: 12px;
  color: var(--brand); background: var(--brand-l); border-radius: 8px; padding: 5px 8px;
}
.nextslot.empty-slot { color: var(--t3); background: #F5F3EE; }
</style>
