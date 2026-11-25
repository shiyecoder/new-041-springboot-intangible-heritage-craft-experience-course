<template>
  <div class="card">
    <div class="card-h">
      <h2>课程管理</h2>
      <span class="muted">共 {{ total }} 门课 · 停售的课程不会出现在门户</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd">
        <el-icon><Plus /></el-icon>新增课程
      </el-button>
    </div>

    <div class="filters">
      <el-input v-model="q.keyword" placeholder="课程名称" clearable @keyup.enter="reload" />
      <el-select v-model="q.craftType" placeholder="全部工艺" clearable @change="reload">
        <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
      </el-select>
      <el-select v-model="q.difficulty" placeholder="全部难度" clearable @change="reload">
        <el-option label="入门" :value="1" />
        <el-option label="进阶" :value="2" />
        <el-option label="高阶" :value="3" />
      </el-select>
      <el-select v-model="q.status" placeholder="全部状态" clearable @change="reload">
        <el-option label="可约" :value="1" />
        <el-option label="停售" :value="0" />
      </el-select>
      <el-button type="primary" @click="reload">查询</el-button>
      <el-button @click="resetQ">重置</el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column label="封面" width="86">
        <template #default="{ row }">
          <img class="thumb" :src="row.cover || fallback" alt="">
        </template>
      </el-table-column>
      <el-table-column prop="courseNo" label="课程编号" width="150" />
      <el-table-column label="课程名称" min-width="200">
        <template #default="{ row }">
          <b>{{ row.name }}</b>
        </template>
      </el-table-column>
      <el-table-column label="工艺" width="92">
        <template #default="{ row }">
          <span class="chip">{{ row.craftType }}</span>
        </template>
      </el-table-column>
      <el-table-column prop="difficultyText" label="难度" width="80" />
      <el-table-column label="时长" width="88">
        <template #default="{ row }">{{ row.duration }} 分钟</template>
      </el-table-column>
      <el-table-column label="材料费" width="102">
        <template #default="{ row }"><span class="mono">{{ $money(row.materialFee) }}</span></template>
      </el-table-column>
      <el-table-column label="每场人数" width="94">
        <template #default="{ row }">{{ row.capacity }} 人</template>
      </el-table-column>
      <el-table-column prop="inheritorName" label="授课传承人" width="112" />
      <el-table-column label="状态" width="88">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" effect="light" size="small">
            {{ row.status === 1 ? '可约' : '停售' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="190" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="warning" @click="toggleStatus(row)">
              {{ row.status === 1 ? '停售' : '上架' }}
            </el-button>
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

    <el-dialog v-model="dlg" :title="form.id ? '编辑课程' : '新增课程'" width="720px" destroy-on-close>
      <el-form :model="form" label-width="96px">
        <el-row :gutter="16">
          <el-col :span="12">
            <el-form-item label="课程名称" required>
              <el-input v-model="form.name" maxlength="40" show-word-limit placeholder="如：靛蓝扎染方巾体验" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="工艺类型" required>
              <el-select v-model="form.craftType" placeholder="请选择" style="width: 100%">
                <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="难度">
              <el-radio-group v-model="form.difficulty">
                <el-radio-button :value="1">入门</el-radio-button>
                <el-radio-button :value="2">进阶</el-radio-button>
                <el-radio-button :value="3">高阶</el-radio-button>
              </el-radio-group>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="授课传承人" required>
              <el-select v-model="form.inheritorId" placeholder="请选择" style="width: 100%">
                <el-option v-for="u in inheritors" :key="u.id"
                           :label="`${u.realName}（${u.craftType || '—'}）`" :value="u.id" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="时长(分钟)" required>
              <el-input-number v-model="form.duration" :min="30" :max="480" :step="30" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="材料费(元)" required>
              <el-input-number v-model="form.materialFee" :min="0" :max="9999" :precision="2" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="每场人数" required>
              <el-input-number v-model="form.capacity" :min="1" :max="60" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item label="课程封面">
              <div class="cover-row">
                <img class="cover" :src="form.cover || fallback" alt="">
                <div>
                  <el-upload :show-file-list="false" :http-request="uploadCover" accept="image/*">
                    <el-button plain>上传图片</el-button>
                  </el-upload>
                  <div class="muted" style="font-size: 12px">建议 1024×768，单张不超过 400KB</div>
                </div>
              </div>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="上架状态">
              <el-switch v-model="form.status" :active-value="1" :inactive-value="0"
                         active-text="可约" inactive-text="停售" inline-prompt />
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="课程介绍">
          <el-input v-model="form.intro" type="textarea" :rows="4" maxlength="400" show-word-limit
                    placeholder="说明工艺背景、成品样式、适合人群" />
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
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { courseApi, userApi, UPLOAD_URL } from '@/api'

const fallback = '/brand/hero.jpg'
const rows = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const inheritors = ref([])
const craftTypes = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])

const q = reactive({ page: 1, size: 10, keyword: '', craftType: '', difficulty: null, status: null })
const form = reactive(blank())

function blank() {
  return { id: null, name: '', craftType: '', difficulty: 1, duration: 120, materialFee: 0,
    capacity: 12, inheritorId: null, cover: '', intro: '', status: 1 }
}

async function load() {
  loading.value = true
  try {
    const d = await courseApi.page({
      page: q.page, size: q.size,
      keyword: q.keyword || undefined,
      craftType: q.craftType || undefined,
      difficulty: q.difficulty ?? undefined,
      status: q.status ?? undefined
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

function reload() {
  q.page = 1
  load()
}

function resetQ() {
  q.keyword = ''
  q.craftType = ''
  q.difficulty = null
  q.status = null
  reload()
}

function openAdd() {
  Object.assign(form, blank())
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, blank(), {
    id: row.id, name: row.name, craftType: row.craftType, difficulty: row.difficulty,
    duration: row.duration, materialFee: Number(row.materialFee), capacity: row.capacity,
    inheritorId: row.inheritorId, cover: row.cover, intro: row.intro || '', status: row.status
  })
  dlg.value = true
}

async function uploadCover(opt) {
  const fd = new FormData()
  fd.append('file', opt.file)
  fd.append('bizType', 'course')
  const res = await fetch(UPLOAD_URL, {
    method: 'POST',
    headers: { Authorization: 'Bearer ' + localStorage.getItem('token') },
    body: fd
  }).then(r => r.json())
  if (res.code !== 200) return ElMessage.error(res.message || '上传失败')
  form.cover = res.data.url
  ElMessage.success('封面已上传')
}

async function submit() {
  if (!form.name.trim()) return ElMessage.warning('请填写课程名称')
  if (!form.craftType) return ElMessage.warning('请选择工艺类型')
  if (!form.inheritorId) return ElMessage.warning('请选择授课传承人')
  saving.value = true
  try {
    const body = { ...form }
    if (form.id) await courseApi.update(form.id, body)
    else await courseApi.add(body)
    ElMessage.success('已保存')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function toggleStatus(row) {
  const next = row.status === 1 ? 0 : 1
  await courseApi.setStatus(row.id, next)
  ElMessage.success(next === 1 ? '已上架' : '已停售')
  load()
}

async function remove(row) {
  await ElMessageBox.confirm(
    `删除后该课程与其时段一并下架，已产生的约课记录仍会保留。确认删除「${row.name}」？`,
    '删除课程', { type: 'warning', confirmButtonText: '确认删除', cancelButtonText: '再想想' })
  await courseApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(async () => {
  load()
  try {
    inheritors.value = (await userApi.inheritors()) || []
    const types = (await courseApi.types()) || []
    if (types.length) craftTypes.value = types
  } catch (e) { /* 下拉失败不阻塞列表 */ }
})
</script>

<style scoped>
.cover-row { display: flex; gap: 14px; align-items: center; }
.cover { width: 132px; height: 99px; border-radius: 10px; object-fit: cover; background: var(--brand-l); }
</style>
