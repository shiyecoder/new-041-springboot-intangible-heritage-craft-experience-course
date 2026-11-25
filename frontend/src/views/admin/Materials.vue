<template>
  <div class="card">
    <div class="card-h">
      <h2>材料包</h2>
      <span class="muted">共 {{ total }} 种 · 库存为 0 的材料包在学员加购时不可选</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd">
        <el-icon><Plus /></el-icon>新增材料包
      </el-button>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="名称 / 规格" clearable @keyup.enter="reload" />
      <el-select v-model="q.craftType" placeholder="全部工艺" clearable @change="reload">
        <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
      </el-select>
      <el-select v-model="q.status" placeholder="全部状态" clearable @change="reload">
        <el-option label="在售" :value="1" />
        <el-option label="下架" :value="0" />
      </el-select>
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column label="图片" width="80">
        <template #default="{ row }">
          <img class="thumb" :src="row.image || fallback" alt="">
        </template>
      </el-table-column>
      <el-table-column prop="materialNo" label="编号" width="146" />
      <el-table-column prop="name" label="材料包名称" min-width="180">
        <template #default="{ row }"><b>{{ row.name }}</b></template>
      </el-table-column>
      <el-table-column label="工艺" width="90">
        <template #default="{ row }"><span class="chip">{{ row.craftType }}</span></template>
      </el-table-column>
      <el-table-column prop="spec" label="规格" min-width="150" />
      <el-table-column label="单位" width="70">
        <template #default="{ row }">{{ row.unit }}</template>
      </el-table-column>
      <el-table-column label="成本" width="96">
        <template #default="{ row }"><span class="mono">{{ $money(row.unitCost) }}</span></template>
      </el-table-column>
      <el-table-column label="售价" width="96">
        <template #default="{ row }"><span class="mono">{{ $money(row.price) }}</span></template>
      </el-table-column>
      <el-table-column label="库存" width="92">
        <template #default="{ row }">
          <b :style="{ color: row.stock <= 5 ? 'var(--danger)' : 'var(--t1)' }">{{ row.stock }}</b>
        </template>
      </el-table-column>
      <el-table-column label="状态" width="84">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="row.status === 1 ? 'success' : 'info'">
            {{ row.status === 1 ? '在售' : '下架' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="200" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="success" @click="openStock(row)">出入库</el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[10, 20, 50]"
                     :total="total" layout="sizes, prev, pager, next, jumper" @change="load" />
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑材料包' : '新增材料包'" width="640px" destroy-on-close>
      <el-form :model="form" label-width="96px">
        <el-row :gutter="16">
          <el-col :span="12">
            <el-form-item label="名称" required>
              <el-input v-model="form.name" maxlength="30" placeholder="如：扎染靛蓝染料套装" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="工艺类型" required>
              <el-select v-model="form.craftType" style="width: 100%">
                <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item label="规格">
              <el-input v-model="form.spec" maxlength="40" placeholder="如：染料 200ml + 皮筋 20 根 + 棉布 1m" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="单位">
              <el-input v-model="form.unit" maxlength="6" placeholder="套" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="成本(元)">
              <el-input-number v-model="form.unitCost" :min="0" :precision="2" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="售价(元)" required>
              <el-input-number v-model="form.price" :min="0" :precision="2" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="库存">
              <el-input-number v-model="form.stock" :min="0" :max="9999" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="状态">
              <el-select v-model="form.status" style="width: 100%">
                <el-option label="在售" :value="1" />
                <el-option label="下架" :value="0" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item label="图片">
              <div style="display: flex; gap: 12px; align-items: center">
                <img class="thumb" style="width: 96px; height: 72px" :src="form.image || fallback" alt="">
                <el-upload :show-file-list="false" :http-request="uploadImage" accept="image/*">
                  <el-button plain>上传图片</el-button>
                </el-upload>
              </div>
            </el-form-item>
          </el-col>
        </el-row>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submit">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="stockDlg" title="库存调整" width="420px">
      <p style="margin-top: 0">
        <b>{{ stockRow?.name }}</b>
        <span class="muted"> · 当前库存 {{ stockRow?.stock }} {{ stockRow?.unit }}</span>
      </p>
      <el-radio-group v-model="stockDir" style="margin-bottom: 12px">
        <el-radio-button value="in">入库</el-radio-button>
        <el-radio-button value="out">出库</el-radio-button>
      </el-radio-group>
      <el-input-number v-model="stockQty" :min="1" :max="9999" style="width: 100%" />
      <template #footer>
        <el-button @click="stockDlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submitStock">确认</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { materialApi, UPLOAD_URL } from '@/api'

const fallback = '/brand/hero.jpg'
const rows = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const stockDlg = ref(false)
const stockRow = ref(null)
const stockDir = ref('in')
const stockQty = ref(10)
const craftTypes = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])

const q = reactive({ page: 1, size: 10, keyword: '', craftType: '', status: null })
const form = reactive(blank())

function blank() {
  return { id: null, name: '', craftType: '', spec: '', unit: '套', unitCost: 0, price: 0,
    stock: 0, image: '', status: 1 }
}

async function load() {
  loading.value = true
  try {
    const d = await materialApi.page({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
      craftType: q.craftType || undefined,
      status: q.status ?? undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }
function resetQ() { q.keyword = ''; q.craftType = ''; q.status = null; reload() }

function openAdd() {
  Object.assign(form, blank())
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, blank(), {
    id: row.id, name: row.name, craftType: row.craftType, spec: row.spec, unit: row.unit,
    unitCost: Number(row.unitCost), price: Number(row.price), stock: row.stock,
    image: row.image, status: row.status
  })
  dlg.value = true
}

async function uploadImage(opt) {
  const fd = new FormData()
  fd.append('file', opt.file)
  fd.append('bizType', 'material')
  const res = await fetch(UPLOAD_URL, {
    method: 'POST',
    headers: { Authorization: 'Bearer ' + localStorage.getItem('token') },
    body: fd
  }).then(r => r.json())
  if (res.code !== 200) return ElMessage.error(res.message || '上传失败')
  form.image = res.data.url
}

async function submit() {
  if (!form.name.trim()) return ElMessage.warning('请填写材料包名称')
  if (!form.craftType) return ElMessage.warning('请选择工艺类型')
  saving.value = true
  try {
    if (form.id) await materialApi.update(form.id, { ...form })
    else await materialApi.add({ ...form })
    ElMessage.success('已保存')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

function openStock(row) {
  stockRow.value = row
  stockDir.value = 'in'
  stockQty.value = 10
  stockDlg.value = true
}

async function submitStock() {
  const delta = stockDir.value === 'in' ? stockQty.value : -stockQty.value
  saving.value = true
  try {
    await materialApi.stock(stockRow.value.id, delta)
    ElMessage.success(`已${stockDir.value === 'in' ? '入库' : '出库'} ${stockQty.value} ${stockRow.value.unit}`)
    stockDlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除材料包「${row.name}」？历史加购记录会保留名称快照。`, '删除材料包',
    { type: 'warning', confirmButtonText: '确认删除', cancelButtonText: '再想想' })
  await materialApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(async () => {
  load()
  try {
    const types = (await materialApi.types()) || []
    if (types.length) craftTypes.value = types
  } catch (e) { /* 忽略 */ }
})
</script>
