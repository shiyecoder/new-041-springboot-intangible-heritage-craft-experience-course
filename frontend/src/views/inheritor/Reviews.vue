<template>
  <div class="card">
    <div class="card-h">
      <h2>作品点评</h2>
      <span class="muted">共 {{ total }} 件 · 学员在自己课上产出的作品，由传承人打星点评</span>
      <div class="sp"></div>
      <el-radio-group v-model="rated" size="small" @change="reload">
        <el-radio-button :value="null">全部</el-radio-button>
        <el-radio-button :value="0">待点评</el-radio-button>
        <el-radio-button :value="1">已点评</el-radio-button>
      </el-radio-group>
    </div>

    <div class="grid">
      <div v-for="a in rows" :key="a.id" class="wcard">
        <img :src="a.cover || '/brand/hero.jpg'" alt="">
        <div class="b">
          <b>{{ a.title }}</b>
          <div class="muted" style="font-size: 12px">
            {{ a.authorName }} · {{ a.craftType }} · 用时 {{ a.usedMinutes }} 分钟
          </div>
          <div class="foot">
            <span v-if="a.rating" class="stars">
              <el-rate :model-value="a.rating" disabled size="small" />
            </span>
            <span v-else class="muted" style="font-size: 12px">待点评</span>
            <div class="sp"></div>
            <el-button size="small" type="primary" plain @click="openComment(a)">
              {{ a.rating ? '修改点评' : '去点评' }}
            </el-button>
          </div>
          <div v-if="a.comment" class="cmt">{{ a.comment }}</div>
        </div>
      </div>
      <div v-if="!rows.length && !loading" class="empty" style="grid-column: 1 / -1">
        暂无作品。学员上传作品后这里会自动出现。
      </div>
    </div>

    <div class="pager">
      <span class="muted">第 {{ q.page }} / {{ pages }} 页</span>
      <el-pagination v-model:current-page="q.page" v-model:page-size="q.size" :page-sizes="[8, 16, 24]"
                     :total="total" layout="sizes, prev, pager, next" @change="load" />
    </div>

    <el-dialog v-model="dlg" title="作品点评" width="520px" destroy-on-close>
      <div v-if="cur" class="rev">
        <img :src="cur.cover || '/brand/hero.jpg'" alt="">
        <div>
          <b>{{ cur.title }}</b>
          <div class="muted">{{ cur.authorName }} · {{ cur.craftType }}</div>
        </div>
      </div>
      <el-form label-width="72px" style="margin-top: 16px">
        <el-form-item label="评分" required>
          <el-rate v-model="form.rating" :max="5" show-text :texts="['待改进', '合格', '不错', '很好', '优秀']" />
        </el-form-item>
        <el-form-item label="评语">
          <el-input v-model="form.comment" type="textarea" :rows="4" maxlength="160" show-word-limit
                    placeholder="指出亮点与可改进的地方，学员会在作品详情页看到" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submit">提交点评</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { artworkApi } from '@/api'

const rows = ref([])
const total = ref(0)
const pages = ref(1)
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const cur = ref(null)
const rated = ref(null)

const q = reactive({ page: 1, size: 8 })
const form = reactive({ rating: 5, comment: '' })

async function load() {
  loading.value = true
  try {
    const d = await artworkApi.reviewList({
      page: q.page, size: q.size,
      rated: rated.value === null ? undefined : rated.value
    })
    rows.value = d.records || []
    total.value = d.total || 0
    pages.value = d.pages || 1
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }

function openComment(a) {
  cur.value = a
  form.rating = a.rating || 5
  form.comment = a.comment || ''
  dlg.value = true
}

async function submit() {
  if (!form.rating) return ElMessage.warning('请先打星')
  saving.value = true
  try {
    await artworkApi.comment(cur.value.id, { rating: form.rating, comment: form.comment })
    ElMessage.success('点评已提交，学员可在作品详情页看到')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

onMounted(load)
</script>

<style scoped>
.grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; }
.wcard { background: #fff; border: 1px solid var(--line); border-radius: 14px; overflow: hidden; }
.wcard img { width: 100%; aspect-ratio: 1/0.92; object-fit: cover; display: block; background: var(--brand-l); }
.wcard .b { padding: 10px 12px 12px; }
.wcard .b b { display: block; font-size: 13.5px; }
.wcard .foot { display: flex; align-items: center; gap: 6px; margin-top: 6px; }
.wcard .foot .sp { flex: 1; }
.cmt { margin-top: 8px; font-size: 12px; color: var(--t2); background: #F8F6F1; border-radius: 8px; padding: 6px 8px; }
.rev { display: flex; gap: 14px; align-items: center; }
.rev img { width: 96px; height: 96px; border-radius: 10px; object-fit: cover; background: var(--brand-l); }
</style>
