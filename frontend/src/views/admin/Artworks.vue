<template>
  <div class="card">
    <div class="card-h">
      <h2>作品审核</h2>
      <span class="muted">共 {{ total }} 件 · 待审 {{ pending }} 件</span>
      <div class="sp"></div>
      <el-radio-group v-model="tab" size="small" @change="onTab">
        <el-radio-button value="all">全部</el-radio-button>
        <el-radio-button value="pending">待审核</el-radio-button>
        <el-radio-button value="onsale">在售</el-radio-button>
        <el-radio-button value="sold">已售出</el-radio-button>
      </el-radio-group>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="作品名称 / 作者" clearable @keyup.enter="reload" />
      <el-select v-model="q.craftType" placeholder="全部工艺" clearable @change="reload">
        <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
      </el-select>
      <el-select v-model="q.consignStatus" placeholder="全部寄售状态" clearable @change="reload">
        <el-option label="未申请" :value="0" />
        <el-option label="待审核" :value="1" />
        <el-option label="已通过" :value="2" />
        <el-option label="已驳回" :value="3" />
      </el-select>
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column label="作品" width="86">
        <template #default="{ row }">
          <img class="thumb" :src="row.cover || '/brand/hero.jpg'" alt="">
        </template>
      </el-table-column>
      <el-table-column label="作品名称" min-width="190">
        <template #default="{ row }">
          <b>{{ row.title }}</b>
          <div class="muted" style="font-size: 12px">{{ row.images.length }} 张图 · 用时 {{ row.usedMinutes }} 分钟</div>
        </template>
      </el-table-column>
      <el-table-column prop="authorName" label="作者" width="102" />
      <el-table-column label="工艺" width="88">
        <template #default="{ row }"><span class="chip">{{ row.craftType }}</span></template>
      </el-table-column>
      <el-table-column label="申请价" width="100">
        <template #default="{ row }"><span class="mono">{{ $money(row.consignPrice) }}</span></template>
      </el-table-column>
      <el-table-column label="上架价" width="100">
        <template #default="{ row }">
          <span class="mono">{{ row.price ? $money(row.price) : '—' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="寄售状态" width="106">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="consignTag(row.consignStatus)">{{ row.consignStatusText }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="点赞 / 评分" width="112">
        <template #default="{ row }">
          <span class="mono">{{ row.likes }}</span>
          <span class="muted"> / </span>
          <span class="mono">{{ row.rating ? row.rating + '★' : '未评' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="提交时间" width="132">
        <template #default="{ row }"><span class="mono muted">{{ $fmt(row.createTime) }}</span></template>
      </el-table-column>
      <el-table-column label="操作" width="168" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openDetail(row)">查看</el-button>
            <el-button v-if="row.consignStatus === 1" link type="success" @click="openReview(row)">审核</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="dlg" title="寄售审核" width="560px" destroy-on-close>
      <div v-if="cur" class="rev">
        <img :src="cur.cover || '/brand/hero.jpg'" alt="">
        <div class="rev-b">
          <b>{{ cur.title }}</b>
          <div class="muted">{{ cur.authorName }} · {{ cur.craftType }} · 用时 {{ cur.usedMinutes }} 分钟</div>
          <div class="muted">作者申请价 <span class="mono">{{ $money(cur.consignPrice) }}</span></div>
        </div>
      </div>
      <el-form label-width="90px" style="margin-top: 16px">
        <el-form-item label="审核结果">
          <el-radio-group v-model="review.pass">
            <el-radio-button :value="true">通过上架</el-radio-button>
            <el-radio-button :value="false">驳回</el-radio-button>
          </el-radio-group>
        </el-form-item>
        <el-form-item v-if="review.pass" label="上架价" required>
          <el-input-number v-model="review.price" :min="1" :precision="2" :step="50" style="width: 100%" />
          <div class="muted" style="font-size: 12px">
            成交后按 {{ Math.round(shareRate * 100) }}% 结算给作者，其余归工坊运营成本
          </div>
        </el-form-item>
        <el-form-item v-else label="驳回原因">
          <el-input v-model="review.reason" type="textarea" :rows="3" maxlength="120" show-word-limit
                    placeholder="如：图片不清晰、非本工坊课程产出" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submitReview">提交审核</el-button>
      </template>
    </el-dialog>

    <el-drawer v-model="drawer" title="作品详情" size="480px">
      <template v-if="detail">
        <el-image v-for="(img, i) in detail.images" :key="i" :src="img" fit="cover"
                  style="width: 100%; border-radius: 10px; margin-bottom: 8px" />
        <h3 style="font-size: 16px; margin: 8px 0 4px">{{ detail.title }}</h3>
        <div class="muted">{{ detail.authorName }} · {{ detail.craftType }} · 用时 {{ detail.usedMinutes }} 分钟</div>
        <el-descriptions :column="1" border style="margin-top: 14px">
          <el-descriptions-item label="寄售状态">{{ detail.consignStatusText }}</el-descriptions-item>
          <el-descriptions-item label="作者申请价">{{ $money(detail.consignPrice) }}</el-descriptions-item>
          <el-descriptions-item label="上架价">{{ detail.price ? $money(detail.price) : '—' }}</el-descriptions-item>
          <el-descriptions-item label="点赞数">{{ detail.likes }}</el-descriptions-item>
          <el-descriptions-item label="传承人评分">{{ detail.rating ? detail.rating + ' 星' : '未点评' }}</el-descriptions-item>
          <el-descriptions-item label="点评内容">{{ detail.comment || '—' }}</el-descriptions-item>
          <el-descriptions-item label="提交时间">{{ $fmt(detail.createTime) }}</el-descriptions-item>
          <el-descriptions-item v-if="detail.remark" label="审核意见">{{ detail.remark }}</el-descriptions-item>
        </el-descriptions>
      </template>
    </el-drawer>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { artworkApi } from '@/api'
import { userState } from '@/store/user'

const rows = ref([])
const total = ref(0)
const pages = ref(1)
const pending = ref(0)
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const drawer = ref(false)
const detail = ref(null)
const cur = ref(null)
const tab = ref('all')
const craftTypes = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])
const shareRate = ref(Number(import.meta.env.VITE_AUTHOR_SHARE || 0.7))

const q = reactive({ page: 1, size: 10, keyword: '', craftType: '', consignStatus: null, status: null })
const review = reactive({ pass: true, price: 0, reason: '' })

function consignTag(s) {
  return { 0: 'info', 1: 'warning', 2: 'success', 3: 'danger' }[s] || 'info'
}

function onTab() {
  if (tab.value === 'pending') { q.consignStatus = 1; q.status = null }
  else if (tab.value === 'onsale') { q.consignStatus = 2; q.status = 1 }
  else if (tab.value === 'sold') { q.consignStatus = null; q.status = 2 }
  else { q.consignStatus = null; q.status = null }
  reload()
}

async function load() {
  loading.value = true
  try {
    const d = await artworkApi.page({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
      craftType: q.craftType || undefined,
      consignStatus: q.consignStatus ?? undefined,
      status: q.status ?? undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
    pending.value = (d.records || []).filter(r => r.consignStatus === 1).length
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() {
  q.keyword = ''
  q.craftType = ''
  q.consignStatus = null
  q.status = null
  tab.value = 'all'
  reload()
}

async function openDetail(row) {
  detail.value = await artworkApi.detail(row.id)
  drawer.value = true
}

function openReview(row) {
  cur.value = row
  review.pass = true
  review.price = Number(row.consignPrice) || 0
  review.reason = ''
  dlg.value = true
}

async function submitReview() {
  if (review.pass && (!review.price || review.price <= 0)) return ElMessage.warning('请填写上架价')
  if (!review.pass && !review.reason.trim()) return ElMessage.warning('请填写驳回原因')
  saving.value = true
  try {
    await artworkApi.review(cur.value.id, {
      pass: review.pass,
      price: review.pass ? review.price : null,
      reason: review.reason || null
    })
    ElMessage.success(review.pass ? '已通过并上架集市' : '已驳回，已通知作者')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

onMounted(() => {
  load()
})
</script>

<style scoped>
.rev { display: flex; gap: 14px; align-items: center; }
.rev img { width: 120px; height: 120px; border-radius: 12px; object-fit: cover; background: var(--brand-l); }
.rev-b b { font-size: 15px; display: block; }
</style>
