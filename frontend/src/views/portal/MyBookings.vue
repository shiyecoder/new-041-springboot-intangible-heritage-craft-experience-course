<template>
  <div class="wrap">
    <div class="page-title">我的约课</div>
    <div class="page-sub">到店出示约课号即可核销；开课前 24 小时可全额取消</div>

    <div class="tabs">
      <div v-for="t in tabs" :key="t.v" class="tab" :class="{ on: status === t.v }" @click="switchTab(t.v)">
        {{ t.l }}<span v-if="t.v === 0 && upcoming">{{ upcoming }}</span>
      </div>
      <div class="sp"></div>
      <el-button plain @click="$router.push('/portal/courses')">去约课</el-button>
    </div>

    <div class="list" v-loading="loading">
      <div v-for="b in rows" :key="b.id" class="bk">
        <img :src="b.cover || '/brand/hero.jpg'" alt="">
        <div class="bd">
          <div class="r1">
            <b>{{ b.courseName }}</b>
            <el-tag size="small" effect="light" :type="statusTag(b.status)">{{ b.statusText }}</el-tag>
            <div class="sp"></div>
            <span class="mono no">{{ b.bookingNo }}</span>
          </div>
          <div class="r2 muted">
            <span><Icon name="clock" :size="12" /> {{ $fmt(b.startTime) }} → {{ $fmtTime(b.endTime) }}</span>
            <span><Icon name="user" :size="12" /> {{ b.inheritorName }}</span>
            <span><Icon name="tag" :size="12" /> {{ b.qty }} 人</span>
          </div>
          <div class="r3">
            <span class="muted small">下单 {{ $fromNow(b.createTime) }}</span>
            <div class="sp"></div>
            <b class="mono amount">{{ $money(b.amount) }}</b>
            <el-button v-if="b.status === 0" size="small" plain @click="cancel(b)">取消约课</el-button>
            <el-button size="small" type="primary" plain @click="openDetail(b)">详情</el-button>
          </div>
        </div>
      </div>
      <div v-if="!loading && !rows.length" class="empty">
        还没有约课记录，去挑一门喜欢的体验课吧。
      </div>
    </div>

    <div class="pager">
      <span class="muted">共 {{ total }} 条</span>
      <el-pagination v-model:current-page="q.page" :page-size="q.size" :total="total"
                     layout="prev, pager, next" background @change="load" />
    </div>

    <el-drawer v-model="drawer" title="约课详情" size="440px">
      <template v-if="detail">
        <el-descriptions :column="1" border>
          <el-descriptions-item label="约课号">{{ detail.bookingNo }}</el-descriptions-item>
          <el-descriptions-item label="课程">{{ detail.courseName }}</el-descriptions-item>
          <el-descriptions-item label="场次">{{ $fmt(detail.startTime) }} → {{ $fmtTime(detail.endTime) }}</el-descriptions-item>
          <el-descriptions-item label="授课传承人">{{ detail.inheritorName }}</el-descriptions-item>
          <el-descriptions-item label="学员">{{ detail.studentName }} · {{ detail.phone }}</el-descriptions-item>
          <el-descriptions-item label="人数">{{ detail.qty }} 人</el-descriptions-item>
          <el-descriptions-item label="课时材料费">{{ $money(detail.materialFee) }}</el-descriptions-item>
          <el-descriptions-item label="加购材料">{{ $money(detail.extraFee) }}</el-descriptions-item>
          <el-descriptions-item label="合计">{{ $money(detail.amount) }}</el-descriptions-item>
          <el-descriptions-item label="状态">{{ detail.statusText }}</el-descriptions-item>
          <el-descriptions-item label="核销时间">{{ detail.verifyTime ? $fmt(detail.verifyTime) : '未核销' }}</el-descriptions-item>
        </el-descriptions>
        <div v-if="detail.materials && detail.materials.length" style="margin-top: 14px">
          <div class="card-h"><h2 style="font-size: 14px">加购材料</h2></div>
          <el-table :data="detail.materials" size="small">
            <el-table-column prop="materialName" label="材料包" />
            <el-table-column prop="qty" label="数量" width="70" />
            <el-table-column label="金额" width="96">
              <template #default="{ row }"><span class="mono">{{ $money(row.amount) }}</span></template>
            </el-table-column>
          </el-table>
        </div>
      </template>
    </el-drawer>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { bookingApi } from '@/api'

const tabs = [
  { l: '全部', v: null },
  { l: '待上课', v: 0 },
  { l: '已核销', v: 1 },
  { l: '已取消', v: 2 },
  { l: '爽约', v: 3 }
]

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const status = ref(null)
const drawer = ref(false)
const detail = ref(null)
const q = reactive({ page: 1, size: 6 })

const upcoming = computed(() => rows.value.filter(r => r.status === 0).length)

function statusTag(s) { return { 0: 'warning', 1: 'success', 2: 'info', 3: 'danger' }[s] || 'info' }

async function load() {
  loading.value = true
  try {
    const d = await bookingApi.mine({
      page: q.page, size: q.size,
      status: status.value === null ? undefined : status.value
    })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function switchTab(v) {
  status.value = v
  q.page = 1
  load()
}

async function cancel(b) {
  const p = await bookingApi.cancelPreview(b.id)
  await ElMessageBox.confirm(`${p.note}。确认取消《${b.courseName}》的约课？`, '取消约课',
    { type: 'warning', confirmButtonText: '确认取消', cancelButtonText: '再想想' })
  const r = await bookingApi.cancel(b.id, { reason: '学员主动取消' })
  ElMessage.success(r.note || '已取消')
  load()
}

async function openDetail(b) {
  detail.value = await bookingApi.detail(b.id)
  drawer.value = true
}

onMounted(load)
</script>

<style scoped>
.tabs { display: flex; align-items: center; gap: 6px; margin-bottom: 14px; }
.tabs .sp { flex: 1; }
.tab {
  padding: 6px 15px; border-radius: 99px; font-size: 13.5px; cursor: pointer;
  color: var(--t2); background: #fff; border: 1px solid var(--line);
}
.tab.on { background: var(--brand); color: #fff; border-color: var(--brand); }
.tab span {
  display: inline-block; margin-left: 5px; background: var(--accent); color: #fff;
  border-radius: 99px; font-size: 10.5px; padding: 0 5px; line-height: 15px; vertical-align: 1px;
}
.list { display: flex; flex-direction: column; gap: 12px; min-height: 160px; }
.bk { display: flex; gap: 14px; background: #fff; border-radius: 14px; box-shadow: var(--sh); padding: 12px; }
.bk > img { width: 132px; height: 99px; border-radius: 10px; object-fit: cover; background: var(--brand-l); flex: none; }
.bd { flex: 1; min-width: 0; }
.r1 { display: flex; align-items: center; gap: 8px; }
.r1 b { font-size: 15px; }
.r1 .sp { flex: 1; }
.no { font-size: 12px; color: var(--t3); }
.r2 { display: flex; gap: 18px; font-size: 12.5px; margin: 8px 0; }
.r2 span { display: inline-flex; align-items: center; gap: 4px; }
.r3 { display: flex; align-items: center; gap: 10px; }
.r3 .sp { flex: 1; }
.amount { color: var(--accent); font-size: 16px; }
.small { font-size: 12px; }
</style>
