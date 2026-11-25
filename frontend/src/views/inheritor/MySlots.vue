<template>
  <div class="card">
    <div class="card-h">
      <h2>我的档期</h2>
      <span class="muted">共 {{ total }} 个场次 · 仅可维护自己课程的开课时间</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd">
        <el-icon><Plus /></el-icon>新增场次
      </el-button>
    </div>

    <div class="filters">
      <el-select v-model="q.courseId" placeholder="我的全部课程" clearable @change="reload">
        <el-option v-for="c in myCourses" :key="c.id" :label="c.name" :value="c.id" />
      </el-select>
      <el-select v-model="q.status" placeholder="全部状态" clearable @change="reload">
        <el-option label="可约" :value="0" />
        <el-option label="已满" :value="1" />
        <el-option label="已结束" :value="2" />
      </el-select>
      <el-date-picker v-model="q.month" type="month" placeholder="按月份筛选" value-format="YYYY-MM" @change="reload" />
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <div class="mine">
      <div class="stat">
        <div class="k">我的课程</div>
        <div class="v mono">{{ myCourses.length }}</div>
        <div class="d">在册授课课程数</div>
      </div>
      <div class="stat g">
        <div class="k">本月场次</div>
        <div class="v mono">{{ monthSlots }}</div>
        <div class="d">{{ monthLabel }}</div>
      </div>
      <div class="stat b">
        <div class="k">累计报名人次</div>
        <div class="v mono">{{ bookedSum }}</div>
        <div class="d">当前列表合计</div>
      </div>
      <div class="stat o">
        <div class="k">待上课场次</div>
        <div class="v mono">{{ upcoming }}</div>
        <div class="d">可约但还没开课</div>
      </div>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id" style="margin-top: 16px">
      <el-table-column label="上课时间" min-width="230">
        <template #default="{ row }">
          <b class="mono">{{ $fmt(row.startTime) }}</b>
          <span class="muted"> → {{ $fmtTime(row.endTime) }}</span>
        </template>
      </el-table-column>
      <el-table-column prop="courseName" label="课程" min-width="190" />
      <el-table-column label="报名 / 容量" width="140">
        <template #default="{ row }">
          <span class="mono">{{ row.booked }} / {{ row.capacity }}</span>
          <el-progress :percentage="pct(row)" :stroke-width="5" :show-text="false"
                       :color="row.remain === 0 ? 'var(--danger)' : 'var(--brand)'" style="margin-top: 4px" />
        </template>
      </el-table-column>
      <el-table-column label="状态" width="94">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="slotTag(row.status)">{{ slotText(row.status) }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="remark" label="备注" min-width="140">
        <template #default="{ row }">{{ row.remark || '—' }}</template>
      </el-table-column>
      <el-table-column label="操作" width="150" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openEdit(row)">调整</el-button>
            <el-button link type="danger" :disabled="row.booked > 0" @click="remove(row)">删除</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '调整场次' : '新增场次'" width="540px" destroy-on-close>
      <el-form :model="form" label-width="90px">
        <el-form-item label="课程" required>
          <el-select v-model="form.courseId" filterable style="width: 100%">
            <el-option v-for="c in myCourses" :key="c.id" :label="`${c.name}（${c.craftType}）`" :value="c.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="开始时间" required>
          <el-date-picker v-model="form.startTime" type="datetime" value-format="YYYY-MM-DD HH:mm:ss"
                          style="width: 100%" placeholder="选择开始时间" />
        </el-form-item>
        <el-form-item label="结束时间" required>
          <el-date-picker v-model="form.endTime" type="datetime" value-format="YYYY-MM-DD HH:mm:ss"
                          style="width: 100%" placeholder="选择结束时间" />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="form.remark" maxlength="60" placeholder="如：工坊二层，需提前 10 分钟到" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submit">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { courseApi, slotApi } from '@/api'
import { userState } from '@/store/user'
import { thisMonth } from '@/utils/format'

const rows = ref([])
const myCourses = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)

const q = reactive({ page: 1, size: 10, courseId: null, status: null, month: '' })
const form = reactive({ id: null, courseId: null, startTime: '', endTime: '', remark: '' })

const monthLabel = computed(() => thisMonth())
const monthSlots = computed(() => rows.value.filter(r => (r.startTime || '').startsWith(thisMonth())).length)
const bookedSum = computed(() => rows.value.reduce((n, r) => n + Number(r.booked || 0), 0))
const upcoming = computed(() => rows.value.filter(r => r.status === 0).length)

function slotText(s) { return { 0: '可约', 1: '已满', 2: '已结束' }[s] || '—' }
function slotTag(s) { return { 0: 'success', 1: 'warning', 2: 'info' }[s] || 'info' }
function pct(row) { return row.capacity ? Math.min(100, Math.round(row.booked / row.capacity * 100)) : 0 }

async function load() {
  loading.value = true
  try {
    const d = await slotApi.page({
      page: q.page, size: q.size,
      courseId: q.courseId ?? undefined,
      status: q.status ?? undefined,
      month: q.month || undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() { q.courseId = null; q.status = null; q.month = ''; reload() }

function openAdd() {
  Object.assign(form, { id: null, courseId: q.courseId || myCourses.value[0]?.id || null,
    startTime: '', endTime: '', remark: '' })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, {
    id: row.id, courseId: row.courseId, startTime: row.startTime,
    endTime: row.endTime, remark: row.remark || ''
  })
  dlg.value = true
}

async function submit() {
  if (!form.courseId) return ElMessage.warning('请选择课程')
  if (!form.startTime || !form.endTime) return ElMessage.warning('请选择起止时间')
  saving.value = true
  try {
    if (form.id) await slotApi.update(form.id, { ...form })
    else await slotApi.add({ ...form })
    ElMessage.success('已保存')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除 ${row.startTime} 的场次？已有学员报名的场次不能删除。`, '删除场次',
    { type: 'warning', confirmButtonText: '确认删除', cancelButtonText: '再想想' })
  await slotApi.remove(row.id)
  ElMessage.success('已删除')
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
.mine { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; }
</style>
