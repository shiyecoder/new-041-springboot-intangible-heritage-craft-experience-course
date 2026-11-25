<template>
  <div class="card">
    <div class="card-h">
      <h2>角色与权限</h2>
      <span class="muted">菜单按角色分配，登录后侧边栏只显示已分配的入口</span>
      <div class="sp"></div>
      <el-button type="primary" @click="openAdd">
        <el-icon><Plus /></el-icon>新增角色
      </el-button>
    </div>

    <el-table :data="rows" v-loading="loading" row-key="id">
      <el-table-column prop="id" label="ID" width="66" />
      <el-table-column prop="code" label="角色编码" width="130">
        <template #default="{ row }"><code>{{ row.code }}</code></template>
      </el-table-column>
      <el-table-column prop="name" label="角色名称" width="130" />
      <el-table-column prop="remark" label="职责说明" min-width="240">
        <template #default="{ row }">{{ row.remark || '—' }}</template>
      </el-table-column>
      <el-table-column label="已分配菜单" width="120">
        <template #default="{ row }">
          <span class="mono">{{ row.menuCount }}</span> 个入口
        </template>
      </el-table-column>
      <el-table-column label="内置" width="82">
        <template #default="{ row }">
          <el-tag v-if="builtin.includes(row.code)" size="small" type="info" effect="light">内置</el-tag>
          <span v-else class="muted">自定义</span>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="228" fixed="right">
        <template #default="{ row }">
          <div class="ops">
            <el-button link type="primary" @click="openAssign(row)">分配菜单</el-button>
            <el-button link type="warning" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" :disabled="builtin.includes(row.code)" @click="remove(row)">删除</el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dlg" :title="form.id ? '编辑角色' : '新增角色'" width="520px" destroy-on-close>
      <el-form :model="form" label-width="88px">
        <el-form-item label="角色编码" required>
          <el-input v-model="form.code" :disabled="!!form.id" placeholder="英文小写，如 guide" />
        </el-form-item>
        <el-form-item label="角色名称" required>
          <el-input v-model="form.name" maxlength="16" placeholder="如：讲解员" />
        </el-form-item>
        <el-form-item label="职责说明">
          <el-input v-model="form.remark" type="textarea" :rows="3" maxlength="100" show-word-limit />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submit">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="assignDlg" :title="`为「${assignRole?.name}」分配菜单`" width="520px" destroy-on-close>
      <p class="muted" style="margin-top: 0">勾选的入口会出现在该角色的侧边栏；菜单管理本身不可分配。</p>
      <!-- 后端 /role/menu-tree 下发的节点字段是 label（不是 name），此处必须对齐，否则节点只剩复选框没有文字 -->
      <el-tree ref="treeRef" :data="tree" node-key="id" show-checkbox default-expand-all
               :props="{ label: 'label', children: 'children' }" style="max-height: 420px; overflow: auto" />
      <template #footer>
        <el-button @click="assignDlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submitAssign">保存分配</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { roleApi } from '@/api'

const rows = ref([])
const tree = ref([])
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const assignDlg = ref(false)
const assignRole = ref(null)
const treeRef = ref(null)
const builtin = ['operator', 'inheritor', 'student']

const form = reactive({ id: null, code: '', name: '', remark: '' })

async function load() {
  loading.value = true
  try {
    rows.value = (await roleApi.list()) || []
  } finally {
    loading.value = false
  }
}

function openAdd() {
  Object.assign(form, { id: null, code: '', name: '', remark: '' })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, { id: row.id, code: row.code, name: row.name, remark: row.remark || '' })
  dlg.value = true
}

async function submit() {
  if (!form.code.trim()) return ElMessage.warning('请填写角色编码')
  if (!form.name.trim()) return ElMessage.warning('请填写角色名称')
  saving.value = true
  try {
    if (form.id) await roleApi.update(form.id, { ...form })
    else await roleApi.add({ ...form })
    ElMessage.success('已保存')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function openAssign(row) {
  assignRole.value = row
  assignDlg.value = true
  const [t, ids] = await Promise.all([roleApi.menuTree(), roleApi.menus(row.id)])
  tree.value = t || []
  // 等 tree 渲染完成再回填勾选，否则 setCheckedKeys 找不到节点
  setTimeout(() => {
    if (!treeRef.value) return
    treeRef.value.setCheckedKeys(ids || [], false)
  }, 60)
}

async function submitAssign() {
  const checked = treeRef.value.getCheckedKeys()
  const half = treeRef.value.getHalfCheckedKeys()
  saving.value = true
  try {
    await roleApi.assign(assignRole.value.id, { menuIds: [...new Set([...checked, ...half])] })
    ElMessage.success('菜单分配已保存，重新登录后生效')
    assignDlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除角色「${row.name}」？该角色的菜单分配会一并清除。`, '删除角色',
    { type: 'warning', confirmButtonText: '确认删除', cancelButtonText: '再想想' })
  await roleApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(load)
</script>

<style>
code { background: var(--brand-l); color: var(--brand-d); padding: 1px 7px; border-radius: 6px; font-size: 12.5px; }
</style>
