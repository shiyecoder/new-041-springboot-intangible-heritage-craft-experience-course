<template>
  <div class="wrap">
    <div class="page-title">工坊公告</div>
    <div class="page-sub">开课安排、放假通知、材料涨价等消息都在这里</div>

    <div class="cols">
      <div class="card">
        <div v-for="(n, i) in list" :key="n.id" class="nt" :class="{ on: cur && cur.id === n.id }"
             @click="cur = n">
          <div class="dot-l" :class="{ on: cur && cur.id === n.id }"></div>
          <div>
            <b>{{ n.title }}</b>
            <div class="muted small">{{ $fmtDate(n.publishAt || n.createTime) }} · {{ targetText(n.targetRole) }}</div>
          </div>
        </div>
        <div v-if="!list.length" class="empty">暂无公告</div>
      </div>

      <div class="card detail">
        <template v-if="cur">
          <h2>{{ cur.title }}</h2>
          <div class="meta muted small">
            {{ $fmt(cur.publishAt || cur.createTime) }} · 面向{{ targetText(cur.targetRole) }}
          </div>
          <div class="body">
            <p v-for="(p, i) in paragraphs(cur.content)" :key="i">{{ p }}</p>
          </div>
        </template>
        <div v-else class="empty">左侧选择一条公告查看内容</div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import { publicApi } from '@/api'

const list = ref([])
const cur = ref(null)

function targetText(t) { return { all: '全部用户', student: '学员', inheritor: '传承人' }[t] || '全部用户' }

function paragraphs(c) {
  if (!c) return []
  return String(c).split(/\n+/).map(s => s.trim()).filter(Boolean)
}

onMounted(async () => {
  list.value = (await publicApi.notices()) || []
  cur.value = list.value[0] || null
})
</script>

<style scoped>
.cols { display: grid; grid-template-columns: 400px 1fr; gap: 16px; align-items: start; }
.nt { display: flex; gap: 10px; padding: 12px 8px; cursor: pointer; border-radius: 10px; }
.nt:hover { background: #FAF8F3; }
.nt.on { background: var(--brand-l); }
.nt b { font-size: 14px; }
.dot-l { width: 4px; border-radius: 4px; background: var(--line); flex: none; }
.dot-l.on { background: var(--accent); }
.small { font-size: 12px; }
.detail h2 { font-size: 19px; margin-bottom: 6px; }
.meta { padding-bottom: 12px; border-bottom: 1px dashed var(--line); margin-bottom: 14px; }
.body p { font-size: 14px; color: var(--t2); line-height: 2; margin: 0 0 8px; }
</style>
