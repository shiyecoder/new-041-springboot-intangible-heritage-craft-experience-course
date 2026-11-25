<template>
  <div class="card">
    <div class="card-h">
      <h2>授课核销</h2>
      <span class="muted">共 {{ total }} 条 · 学员到店后按约课号核销</span>
      <div class="sp"></div>
      <el-button type="primary" plain @click="verifyDlg = true">
        <el-icon><Stamp /></el-icon>核销约课号
      </el-button>
    </div>

    <div class="today">
      <div class="stat">
        <div class="k">今日课程</div>
        <div class="v mono">{{ todaySlots }}</div>
        <div class="d">{{ todayLabel }}</div>
      </div>
      <div class="stat o">
        <div class="k">待核销</div>
        <div class="v mono">{{ pending }}</div>
        <div class="d">状态为待上课</div>
      </div>
      <div class="stat g">
        <div class="k">今日已核销</div>
        <div class="v mono">{{ todayVerified }}</div>
        <div class="d">核销时间在今天</div>
      </div>
      <div class="stat b">
        <div class="k">今日报名人次</div>
        <div class="v mono">{{ todayQty }}</div>
        <div class="d">含未核销</div>
      </div>
    </div>

    <div class="filters" style="margin-top: 16px">
      <el-input v-model="q.keyword" placeholder="约课号 / 学员 / 手机号" clearable @keyup.enter="reload" />
      <el-select v-model="q.courseId" placeholder="我的全部课程" clearable @change="reload">
        <el-option v-for="c in myCourses" :key="c.id" :label="c.name" :value="c.id" />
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
      <el-table-column label="学员" width="150">
        <template #default="{ row }">
          <div class="stu">
            <img :src="row.studentAvatar || '/uploads/seed/avatar/01.jpg'" alt="">
            <div>
              <div>{{ row.studentName }}</div>
              <div class="muted mono" style="font-size: 12px">{{ row.phone }}</div>
            </div>
          </div>
        </template>
      </el-table-column>
      <el-table-column label="人数" width="66">
        <template #default="{ row }">{{ row.qty }}</template>
      </el-table-column>
      <el-table-column label="金额" width="104">
        <template #default="{ row }"><span class="mono">{{ $money(row.amount) }}</span></template>
      </el-table-column>
      <el-table-column label="状态" width="92">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="statusTag(row.status)">{{ row.statusText }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="核销时间" width="132">
        <template #default="{ row }">
          <span class="mono muted">{{ row.verifyTime ? $fmt(row.verifyTime) : '—' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="176" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button v-if="row.status === 0" link type="success" @click="verifyRow(row)">核销</el-button>
            <el-button v-if="row.status === 0" link type="warning" @click="noShow(row)">标记爽约</el-button>
            <el-button link type="primary" @click="openDetail(row)">详情</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="verifyDlg" title="核销约课号" width="420px">
      <p class="muted" style="margin-top: 0">请学员出示约课号，核销后不可撤销。</p>
      <el-input v-model="verifyNo" placeholder="如 BK20261031001" clearable @keyup.enter="doVerify" />
      <template #footer>
        <el-button @click="verifyDlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="doVerify">确认核销</el-button>
      </template>
    </el-dialog>

    <el-drawer v-model="drawer" title="约课详情" size="440px">
      <template v-if="detail">
        <el-descriptions :column="1" border>
          <el-descriptions-item label="约课号">{{ detail.bookingNo }}</el-descriptions-item>
          <el-descriptions-item label="课程">{{ detail.courseName }}</el-descriptions-item>
          <el-descriptions-item label="场次">{{ $fmt(detail.startTime) }} → {{ $fmtTime(detail.endTime) }}</el-descriptions-item>
          <el-descriptions-item label="学员">{{ detail.studentName }} · {{ detail.phone }}</el-descriptions-item>
          <el-descriptions-item label="人数">{{ detail.qty }} 人</el-descriptions-item>
          <el-descriptions-item label="课时费">{{ $money(detail.materialFee) }}</el-descriptions-item>
          <el-descriptions-item label="加购材料">{{ $money(detail.extraFee) }}</el-descriptions-item>
          <el-descriptions-item label="合计">{{ $money(detail.amount) }}</el-descriptions-item>
          <el-descriptions-item label="状态">{{ detail.statusText }}</el-descriptions-item>
          <el-descriptions-item label="备注">{{ detail.remark || '—' }}</el-descriptions-item>
        </el-descriptions>
      </template>
    </el-drawer>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { bookingApi, courseApi } from '@/api'
import { userState } from '@/store/user'
import { today, fmtDate } from '@/utils/format'

const rows = ref([])
const myCourses = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const saving = ref(false)
const verifyDlg = ref(false)
const verifyNo = ref('')
const drawer = ref(false)
const detail = ref(null)
const range = ref(null)

const q = reactive({ page: 1, size: 10, keyword: '', courseId: null, status: null })

const todayLabel = computed(() => today())
const pending = computed(() => rows.value.filter(r => r.status === 0).length)
const todaySlots = computed(() => new Set(
  rows.value.filter(r => fmtDate(r.startTime) === todayLabel.value).map(r => r.courseId)
).size)
const todayVerified = computed(() => rows.value.filter(
  r => r.status === 1 && fmtDate(r.verifyTime) === todayLabel.value
).length)
const todayQty = computed(() => rows.value
  .filter(r => fmtDate(r.startTime) === todayLabel.value && r.status !== 2)
  .reduce((n, r) => n + Number(r.qty || 0), 0))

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
  saving.value = true
  try {
    const r = await bookingApi.verify(no)
    ElMessage.success(`已核销：${r.studentName || no}`)
    verifyDlg.value = false
    verifyNo.value = ''
    load()
  } finally {
    saving.value = false
  }
}

async function verifyRow(row) {
  await ElMessageBox.confirm(
    `确认「${row.studentName}」已到店，核销《${row.courseName}》${row.qty} 人？`, '核销',
    { type: 'warning', confirmButtonText: '确认核销', cancelButtonText: '取消' })
  await bookingApi.verify(row.bookingNo)
  ElMessage.success('核销成功')
  load()
}

async function noShow(row) {
  await ElMessageBox.confirm(
    `标记爽约会计入该手机号的爽约次数，累计 2 次将被暂停约课 30 天。确认标记「${row.studentName}」爽约？`,
    '标记爽约', { type: 'warning', confirmButtonText: '确认标记', cancelButtonText: '取消' })
  await bookingApi.noShow(row.id, { remark: '未按约定到店' })
  ElMessage.success('已标记爽约')
  load()
}

onMounted(async () => {
  load()
  try {
    const all = (await courseApi.list({})) || []
    myCourses.value = all.filter(c => c.inheritorId === userState.user?.id)
  } catch (e) { /* 忽略 */ }
})
</script>

<style scoped>
.today { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; }
.stu { display: flex; align-items: center; gap: 8px; }
.stu img { width: 28px; height: 28px; border-radius: 50%; object-fit: cover; background: var(--brand-l); }
</style>
