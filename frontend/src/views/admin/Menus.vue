<template>
  <div class="card">
    <div class="card-h">
      <h2>菜单管理</h2>
      <span class="muted">菜单结构即侧边栏结构，visible=0 的菜单不进侧边栏</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd(null)">
        <el-icon><Plus /></el-icon>新增一级菜单
      </el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id" default-expand-all
              :tree-props="{ children: 'children' }">
      <el-table-column prop="name" label="菜单名称" min-width="200">
        <template #default="{ row }">
          <span style="display: inline-flex; align-items: center; gap: 6px">
            <Icon :name="iconAlias(row.icon)" :size="15" />
            <b>{{ row.name }}</b>
          </span>
        </template>
      </el-table-column>
      <el-table-column prop="path" label="路由地址" min-width="160">
        <template #default="{ row }">
          <code v-if="row.path">{{ row.path }}</code>
          <span v-else class="muted">目录节点</span>
        </template>
      </el-table-column>
      <el-table-column label="图标标识" width="150">
        <template #default="{ row }">
          <span class="muted mono">{{ row.icon || '—' }}</span>
        </template>
      </el-table-column>
      <el-table-column prop="sort" label="排序" width="76" />
      <el-table-column label="侧边栏可见" width="112">
        <template #default="{ row }">
          <el-tag size="small" effect="light" :type="row.visible === 1 ? 'success' : 'info'">
            {{ row.visible === 1 ? '显示' : '隐藏' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="230" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openAdd(row)">加子菜单</el-button>
            <el-button link type="warning" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dlg" :title="form.id ? '编辑菜单' : '新增菜单'" width="560px" destroy-on-close>
      <el-form :model="form" label-width="96px">
        <el-form-item label="上级菜单">
          <el-select v-model="form.parentId" style="width: 100%">
            <el-option label="（一级菜单）" :value="0" />
            <el-option v-for="m in flat" :key="m.id" :label="m.name" :value="m.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="菜单名称" required>
          <el-input v-model="form.name" maxlength="12" placeholder="如：课程管理" />
        </el-form-item>
        <el-form-item label="路由地址">
          <el-input v-model="form.path" placeholder="/courses，目录节点留空" />
        </el-form-item>
        <el-row :gutter="16">
          <el-col :span="12">
            <el-form-item label="图标标识">
              <el-input v-model="form.icon" placeholder="如 Calendar" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="排序">
              <el-input-number v-model="form.sort" :min="1" :max="999" style="width: 100%" />
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="侧边栏">
          <el-switch v-model="form.visible" :active-value="1" :inactive-value="0"
                     active-text="显示" inactive-text="隐藏" inline-prompt />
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
import Icon from '@/components/Icon.vue'
import { menuApi } from '@/api'

const rows = ref([])
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)

const form = reactive(blank())

function blank() {
  return { id: null, parentId: 0, name: '', path: '', icon: '', sort: 99, visible: 1 }
}

const ICON_ALIAS = {
  DataLine: 'dashboard', House: 'home', Calendar: 'calendar', Box: 'box', Tickets: 'order',
  Stamp: 'check', Goods: 'box', Sort: 'scissors', Bell: 'bell', User: 'user',
  Menu: 'menu', Document: 'log', Setting: 'shield', Star: 'star', Wallet: 'wallet'
}
function iconAlias(i) { return ICON_ALIAS[i] || i || 'menu' }

/** 拍平一级节点，供「上级菜单」下拉使用（子菜单不能再挂子级，避免三层嵌套） */
const flat = computed(() => (rows.value || []).map(m => ({ id: m.id, name: m.name })))

async function load() {
  loading.value = true
  try {
    rows.value = (await menuApi.tree()) || []
  } finally {
    loading.value = false
  }
}

function openAdd(parent) {
  Object.assign(form, blank(), { parentId: parent ? parent.id : 0, sort: parent ? 10 : 99 })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, blank(), {
    id: row.id, parentId: row.parentId || 0, name: row.name, path: row.path || '',
    icon: row.icon || '', sort: row.sort, visible: row.visible
  })
  dlg.value = true
}

async function submit() {
  if (!form.name.trim()) return ElMessage.warning('请填写菜单名称')
  saving.value = true
  try {
    if (form.id) await menuApi.update(form.id, { ...form })
    else await menuApi.add({ ...form })
    ElMessage.success('已保存，重新登录后侧边栏生效')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function remove(row) {
  await ElMessageBox.confirm(
    `确认删除菜单「${row.name}」？已分配给角色的记录会一并清除。`, '删除菜单',
    { type: 'warning', confirmButtonText: '确认删除', cancelButtonText: '再想想' })
  await menuApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(load)
</script>
