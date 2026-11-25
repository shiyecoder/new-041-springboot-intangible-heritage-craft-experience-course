<template>
  <div class="card">
    <div class="card-h">
      <h2>材料登记</h2>
      <span class="muted">授课结束后登记实际材料消耗，登记时同步扣减库存</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd">
        <el-icon><Plus /></el-icon>登记消耗
      </el-button>
    </div>

    <div class="filters">
      <el-select v-model="q.courseId" placeholder="我的全部课程" clearable @change="reload">
        <el-option v-for="c in myCourses" :key="c.id" :label="c.name" :value="c.id" />
      </el-select>
      <el-date-picker v-model="month" type="month" placeholder="统计月份" value-format="YYYY-MM"
                      @change="loadSummary" />
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <div class="sum">
      <div class="stat">
        <div class="k">本期材料成本</div>
        <div class="v mono">{{ $money(totalCost) }}</div>
        <div class="d">{{ month || '全部月份' }}</div>
      </div>
      <div class="stat g">
        <div class="k">消耗件数</div>
        <div class="v mono">{{ totalQty }}</div>
        <div class="d">按材料包单位计</div>
      </div>
      <div class="stat b">
        <div class="k">涉及课程</div>
        <div class="v mono">{{ summary.length }}</div>
        <div class="d">有消耗记录</div>
      </div>
    </div>

    <el-table :data="summary" size="small" v-loading="loadingSum" style="margin-top: 14px">
      <el-table-column prop="courseName" label="课程" min-width="200" />
      <el-table-column label="工艺" width="92">
        <template #default="{ row }"><span class="chip">{{ row.craftType }}</span></template>
      </el-table-column>
      <el-table-column prop="qty" label="消耗件数" width="100" />
      <el-table-column label="材料成本" width="120">
        <template #default="{ row }"><span class="mono">{{ $money(row.cost) }}</span></template>
      </el-table-column>
      <el-table-column label="场次均摊" width="120">
        <template #default="{ row }"><span class="mono">{{ $money(row.avgCost) }}</span></template>
      </el-table-column>
    </el-table>

    <div class="card-h" style="margin-top: 20px">
      <h2 style="font-size: 14.5px">登记明细</h2>
    </div>
    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column label="登记时间" width="140">
        <template #default="{ row }"><span class="mono muted">{{ $fmt(row.createTime) }}</span></template>
      </el-table-column>
      <el-table-column prop="courseName" label="课程" min-width="190" />
      <el-table-column prop="materialName" label="材料包" min-width="170" />
      <el-table-column prop="qty" label="数量" width="76" />
      <el-table-column label="成本" width="112">
        <template #default="{ row }"><span class="mono">{{ $money(row.cost) }}</span></template>
      </el-table-column>
      <el-table-column prop="remark" label="备注" min-width="160">
        <template #default="{ row }">{{ row.remark || '—' }}</template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="dlg" title="登记材料消耗" width="500px" destroy-on-close>
      <el-form :model="form" label-width="92px">
        <el-form-item label="课程" required>
          <el-select v-model="form.courseId" filterable style="width: 100%">
            <el-option v-for="c in myCourses" :key="c.id" :label="`${c.name}（${c.craftType}）`" :value="c.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="材料包" required>
          <el-select v-model="form.materialId" filterable style="width: 100%" placeholder="按工艺自动筛出">
            <el-option v-for="m in materialOptions" :key="m.id"
                       :label="`${m.name}（库存 ${m.stock} ${m.unit}）`" :value="m.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="消耗数量" required>
          <el-input-number v-model="form.qty" :min="1" :max="999" style="width: 100%" />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="form.remark" maxlength="60" placeholder="如：周三上午场 10 人用" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submit">登记并扣库存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { courseApi, materialApi, materialUseApi } from '@/api'
import { userState } from '@/store/user'

const rows = ref([])
const summary = ref([])
const myCourses = ref([])
const materials = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const loadingSum = ref(false)
const saving = ref(false)
const dlg = ref(false)
const month = ref('')

const q = reactive({ page: 1, size: 10, courseId: null })
const form = reactive({ courseId: null, materialId: null, qty: 1, remark: '' })

const totalCost = computed(() => summary.value.reduce((n, r) => n + Number(r.cost || 0), 0))
const totalQty = computed(() => summary.value.reduce((n, r) => n + Number(r.qty || 0), 0))

/** 选了课程后只列同工艺的材料包，减少误选 */
const materialOptions = computed(() => {
  const c = myCourses.value.find(x => x.id === form.courseId)
  if (!c) return materials.value
  const hit = materials.value.filter(m => m.craftType === c.craftType)
  return hit.length ? hit : materials.value
})

async function load() {
  loading.value = true
  try {
    const d = await materialUseApi.page({ page: q.page, size: q.size, courseId: q.courseId ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

async function loadSummary() {
  loadingSum.value = true
  try {
    summary.value = (await materialUseApi.summary({ month: month.value || undefined })) || []
  } finally {
    loadingSum.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() { q.courseId = null; month.value = ''; reload(); loadSummary() }

function openAdd() {
  Object.assign(form, { courseId: q.courseId || myCourses.value[0]?.id || null,
    materialId: null, qty: 1, remark: '' })
  dlg.value = true
}

async function submit() {
  if (!form.courseId) return ElMessage.warning('请选择课程')
  if (!form.materialId) return ElMessage.warning('请选择材料包')
  saving.value = true
  try {
    await materialUseApi.add({ ...form })
    ElMessage.success('已登记')
    dlg.value = false
    load()
    loadSummary()
  } finally {
    saving.value = false
  }
}

onMounted(async () => {
  load()
  loadSummary()
  try {
    const all = (await courseApi.list({})) || []
    myCourses.value = all.filter(c => c.inheritorId === userState.user?.id)
    materials.value = (await materialApi.list({})) || []
  } catch (e) { /* 忽略 */ }
})
</script>

<style scoped>
.sum { display: grid; grid-template-columns: repeat(3, 1fr); gap: 12px; }
</style>
