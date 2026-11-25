<template>
  <div class="card">
    <div class="card-h">
      <h2>约课记录</h2>
      <span class="muted">共 {{ total }} 条 · 待上课 {{ pendingCount }}</span>
      <div class="sp"></div>
      <el-button plain @click="verifyDlg = true">
        <el-icon><Stamp /></el-icon>到店核销
      </el-button>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="约课号 / 姓名 / 手机号" clearable @keyup.enter="reload" />
      <el-select v-model="q.courseId" placeholder="全部课程" clearable filterable @change="reload">
        <el-option v-for="c in courses" :key="c.id" :label="c.name" :value="c.id" />
      </el-select>
      <el-select v-model="q.status" placeholder="全部状态" clearable @change="reload">
        <el-option label="待上课" :value="0" />
        <el-option label="已核销" :value="1" />
        <el-option label="已取消" :value="2" />
        <el-option label="爽约" :value="3" />
      </el-select>
      <el-date-picker v-model="range" type="daterange" start-placeholder="下单开始" end-placeholder="下单结束"
                      value-format="YYYY-MM-DD" @change="reload" />
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column prop="bookingNo" label="约课号" width="152" />
      <el-table-column label="课程 / 场次" min-width="230">
        <template #default="{ row }">
          <b>{{ row.courseName }}</b>
          <div class="muted mono" style="font-size: 12px">{{ $fmt(row.startTime) }}</div>
        </template>
      </el-table-column>
      <el-table-column label="学员" width="132">
        <template #default="{ row }">
          <div>{{ row.studentName }}</div>
          <div class="muted mono" style="font-size: 12px">{{ row.phone }}</div>
        </template>
      </el-table-column>
      <el-table-column prop="inheritorName" label="授课传承人" width="112" />
      <el-table-column label="人数" width="66">
        <template #default="{ row }">{{ row.qty }}</template>
      </el-table-column>
      <el-table-column label="金额" width="112">
        <template #default="{ row }">
          <span class="mono">{{ $money(row.amount) }}</span>
          <div class="muted" style="font-size: 11.5px">含材料 {{ $money(row.extraFee) }}</div>
        </template>
      </el-table-column>
      <el-table-column label="状态" width="92">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="statusTag(row.status)">{{ row.statusText }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="下单时间" width="132">
        <template #default="{ row }"><span class="mono muted">{{ $fmt(row.createTime) }}</span></template>
      </el-table-column>
      <el-table-column label="操作" width="196" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openDetail(row)">详情</el-button>
            <el-button v-if="row.status === 0" link type="success" @click="verifyRow(row)">核销</el-button>
            <el-button v-if="row.status === 0" link type="warning" @click="noShow(row)">爽约</el-button>
            <el-button v-if="row.status === 0" link type="danger" @click="cancel(row)">取消</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="verifyDlg" title="到店核销" width="440px">
      <p class="muted" style="margin-top: 0">输入学员出示的约课号，核销后状态置为「已核销」并记录核销时间。</p>
      <el-input v-model="verifyNo" placeholder="如 BK20261031001" clearable @keyup.enter="doVerify" />
      <template #footer>
        <el-button @click="verifyDlg = false">取消</el-button>
        <el-button type="primary" :loading="working" @click="doVerify">确认核销</el-button>
      </template>
    </el-dialog>

    <el-drawer v-model="drawer" title="约课详情" size="460px">
      <template v-if="detail">
        <div class="d-head">
          <img :src="detail.cover || '/brand/hero.jpg'" alt="">
          <div>
            <b>{{ detail.courseName }}</b>
            <div class="muted mono">{{ detail.bookingNo }}</div>
            <el-tag size="small" :type="statusTag(detail.status)" effect="light" style="margin-top: 6px">
              {{ detail.statusText }}
            </el-tag>
          </div>
        </div>
        <el-descriptions :column="1" border style="margin-top: 16px">
          <el-descriptions-item label="上课时间">{{ $fmt(detail.startTime) }} → {{ $fmtTime(detail.endTime) }}</el-descriptions-item>
          <el-descriptions-item label="授课传承人">{{ detail.inheritorName }}</el-descriptions-item>
          <el-descriptions-item label="学员">{{ detail.studentName }} · {{ detail.phone }}</el-descriptions-item>
          <el-descriptions-item label="报名人数">{{ detail.qty }} 人</el-descriptions-item>
          <el-descriptions-item label="课时费">{{ $money(detail.materialFee) }}</el-descriptions-item>
          <el-descriptions-item label="加购材料">{{ $money(detail.extraFee) }}</el-descriptions-item>
          <el-descriptions-item label="应付合计">{{ $money(detail.amount) }}</el-descriptions-item>
          <el-descriptions-item label="下单时间">{{ $fmt(detail.createTime) }}</el-descriptions-item>
          <el-descriptions-item label="核销时间">{{ detail.verifyTime ? $fmt(detail.verifyTime) : '未核销' }}</el-descriptions-item>
          <el-descriptions-item v-if="detail.cancelReason" label="取消原因">{{ detail.cancelReason }}</el-descriptions-item>
          <el-descriptions-item v-if="detail.remark" label="备注">{{ detail.remark }}</el-descriptions-item>
        </el-descriptions>
        <div v-if="detail.materials && detail.materials.length" style="margin-top: 16px">
          <div class="card-h" style="margin-bottom: 8px"><h2 style="font-size: 14px">加购材料明细</h2></div>
          <el-table :data="detail.materials" size="small">
            <el-table-column prop="materialName" label="材料包" />
            <el-table-column prop="qty" label="数量" width="70" />
            <el-table-column label="金额" width="98">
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
import { bookingApi, courseApi } from '@/api'

const rows = ref([])
const courses = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const working = ref(false)
const dlg = ref(false)
const verifyDlg = ref(false)
const verifyNo = ref('')
const drawer = ref(false)
const detail = ref(null)
const range = ref(null)

const q = reactive({ page: 1, size: 10, keyword: '', courseId: null, status: null })

const pendingCount = computed(() => rows.value.filter(r => r.status === 0).length)

function statusTag(s) { return { 0: 'warning', 1: 'success', 2: 'info', 3: 'danger' }[s] || 'info' }

async function load() {
  loading.value = true
  try {
    const d = await bookingApi.page({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
      courseId: q.courseId ?? undefined,
      status: q.status ?? undefined,
      startDate: range.value ? range.value[0] : undefined,
      endDate: range.value ? range.value[1] : undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() {
  q.keyword = ''
  q.courseId = null
  q.status = null
  range.value = null
  reload()
}

async function openDetail(row) {
  detail.value = await bookingApi.detail(row.id)
  drawer.value = true
}

async function doVerify() {
  const no = verifyNo.value.trim()
  if (!no) return ElMessage.warning('请输入约课号')
  working.value = true
  try {
    const r = await bookingApi.verify(no)
    ElMessage.success(`已核销：${r.studentName || no}`)
    verifyDlg.value = false
    verifyNo.value = ''
    load()
  } finally {
    working.value = false
  }
}

async function verifyRow(row) {
  await ElMessageBox.confirm(
    `确认为「${row.studentName}」核销 ${row.courseName} 的约课（${row.bookingNo}）？`,
    '到店核销', { type: 'warning', confirmButtonText: '确认核销', cancelButtonText: '取消' })
  await bookingApi.verify(row.bookingNo)
  ElMessage.success('核销成功')
  load()
}

async function noShow(row) {
  await ElMessageBox.confirm(
    `标记爽约后该手机号近 30 天累计 2 次将被限制约课。确认标记「${row.studentName}」爽约？`,
    '标记爽约', { type: 'warning', confirmButtonText: '确认标记', cancelButtonText: '取消' })
  await bookingApi.noShow(row.id, { remark: '到店超时未核销' })
  ElMessage.success('已标记爽约')
  load()
}

async function cancel(row) {
  const p = await bookingApi.cancelPreview(row.id)
  await ElMessageBox.confirm(`${p.note}。确认取消这条约课？`, '取消约课',
    { type: 'warning', confirmButtonText: '确认取消', cancelButtonText: '再想想' })
  await bookingApi.cancel(row.id, { reason: '运营代客取消' })
  ElMessage.success('已取消')
  load()
}

onMounted(async () => {
  load()
  try {
    courses.value = (await courseApi.list({})) || []
  } catch (e) { /* 忽略 */ }
})
</script>

<style scoped>
.d-head { display: flex; gap: 14px; align-items: center; }
.d-head img { width: 108px; height: 81px; border-radius: 10px; object-fit: cover; background: var(--brand-l); }
.d-head b { font-size: 15px; }
</style>
