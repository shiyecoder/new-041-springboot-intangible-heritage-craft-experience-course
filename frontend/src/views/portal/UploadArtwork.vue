<template>
  <div class="wrap">
    <div class="page-title">上传作品</div>
    <div class="page-sub">把课上的成品拍下来传上来，传承人会给你点评；想卖的话还能申请寄售</div>

    <div class="cols">
      <div class="card">
        <div class="card-h"><h2>作品信息</h2></div>
        <el-form :model="form" label-width="96px">
          <el-form-item label="作品名称" required>
            <el-input v-model="form.title" maxlength="30" show-word-limit placeholder="如：草木染方巾" />
          </el-form-item>
          <el-row :gutter="16">
            <el-col :span="12">
              <el-form-item label="工艺类型" required>
                <el-select v-model="form.craftType" style="width: 100%" placeholder="请选择">
                  <el-option v-for="t in craftTypes" :key="t" :label="t" :value="t" />
                </el-select>
              </el-form-item>
            </el-col>
            <el-col :span="12">
              <el-form-item label="制作用时">
                <el-input-number v-model="form.usedMinutes" :min="10" :max="600" :step="10" style="width: 100%" />
              </el-form-item>
            </el-col>
          </el-row>
          <el-form-item label="来源课程">
            <el-select v-model="form.bookingId" clearable style="width: 100%" placeholder="选择这次作品对应的约课（可选）">
              <el-option v-for="b in myBookings" :key="b.id"
                         :label="`${b.courseName} · ${$fmtDate(b.startTime)}`" :value="b.id" />
            </el-select>
            <div class="muted small">绑定约课后，该课程的传承人就能在「作品点评」里看到并给你打分。</div>
          </el-form-item>
          <el-form-item label="补充说明">
            <el-input v-model="form.remark" type="textarea" :rows="3" maxlength="120" show-word-limit
                      placeholder="用了什么技法、遇到什么难点、想改进的地方" />
          </el-form-item>
        </el-form>

        <div class="card-h" style="margin-top: 6px">
          <h2>作品照片</h2>
          <span class="muted">至少 1 张，最多 4 张，建议 3:4 竖图</span>
        </div>
        <div class="ups">
          <div v-for="(img, i) in form.images" :key="i" class="up">
            <img :src="img" alt="">
            <span class="del" @click="form.images.splice(i, 1)">×</span>
          </div>
          <el-upload v-if="form.images.length < 4" :show-file-list="false" :http-request="upload"
                     accept="image/*" class="up add">
            <div class="add-in">
              <el-icon><Plus /></el-icon>
              <span>上传照片</span>
            </div>
          </el-upload>
        </div>

        <div class="acts">
          <el-button type="primary" size="large" :loading="saving" @click="submit">提交作品</el-button>
          <el-button size="large" @click="$router.push('/portal/my-artworks')">我的作品</el-button>
        </div>
      </div>

      <div class="card side">
        <div class="card-h"><h2>上传须知</h2></div>
        <ul>
          <li>只上传自己在工坊课程里完成的作品，避免版权争议。</li>
          <li>照片要能看清整体与细节，光线均匀、背景干净。</li>
          <li>提交后先进入作品墙展示，24 小时内由工坊抽查。</li>
          <li>想出售时在「我的作品」里申请寄售并填写价格，工坊审核通过后才会上架集市。</li>
          <li>成交后作者拿 <b>70%</b>，工坊留 30% 覆盖场地与运营成本。</li>
        </ul>
        <div class="mini">
          <div v-for="x in tips" :key="x.t" class="mi">
            <Icon :name="x.i" :size="16" />
            <div>
              <b>{{ x.t }}</b>
              <div class="muted small">{{ x.d }}</div>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { artworkApi, bookingApi, UPLOAD_URL } from '@/api'

const router = useRouter()
const saving = ref(false)
const myBookings = ref([])
const craftTypes = ref(['扎染', '陶艺', '竹编', '木作', '剪纸'])

const tips = [
  { i: 'star', t: '好作品会被点赞', d: '点赞多的作品排在作品墙前排' },
  { i: 'scissors', t: '传承人点评', d: '绑定约课后会自动进入点评列表' },
  { i: 'wallet', t: '寄售分成', d: '成交七三分，结算单可在工坊后台看到' }
]

const form = reactive({ title: '', craftType: '', usedMinutes: 120, bookingId: null, remark: '', images: [] })

async function upload(opt) {
  const fd = new FormData()
  fd.append('file', opt.file)
  fd.append('bizType', 'artwork')
  const res = await fetch(UPLOAD_URL, {
    method: 'POST',
    headers: { Authorization: 'Bearer ' + localStorage.getItem('token') },
    body: fd
  }).then(r => r.json())
  if (res.code !== 200) return ElMessage.error(res.message || '上传失败')
  form.images.push(res.data.url)
}

async function submit() {
  if (!form.title.trim()) return ElMessage.warning('请填写作品名称')
  if (!form.craftType) return ElMessage.warning('请选择工艺类型')
  if (!form.images.length) return ElMessage.warning('请至少上传一张照片')
  saving.value = true
  try {
    await artworkApi.create({
      title: form.title.trim(), craftType: form.craftType, usedMinutes: form.usedMinutes,
      bookingId: form.bookingId || null, remark: form.remark, images: form.images
    })
    ElMessage.success('作品已提交，已出现在作品墙')
    router.push('/portal/my-artworks')
  } finally {
    saving.value = false
  }
}

onMounted(async () => {
  try {
    const d = await bookingApi.mine({ page: 1, size: 50, status: 1 })
    myBookings.value = d.records || []
  } catch (e) { /* 没有已核销的约课也能上传 */ }
})
</script>

<style scoped>
.cols { display: grid; grid-template-columns: 1fr 330px; gap: 16px; align-items: start; }
.small { font-size: 12px; }
.ups { display: flex; gap: 12px; flex-wrap: wrap; }
.up { position: relative; width: 132px; height: 164px; border-radius: 12px; overflow: hidden; background: var(--brand-l); }
.up img { width: 100%; height: 100%; object-fit: cover; display: block; }
.up .del {
  position: absolute; right: 6px; top: 6px; width: 22px; height: 22px; border-radius: 50%;
  background: rgba(0, 0, 0, .55); color: #fff; display: grid; place-items: center; cursor: pointer; font-size: 14px;
}
.up.add { border: 1px dashed var(--line); background: #FAF8F4; }
.add-in { width: 100%; height: 100%; display: grid; place-items: center; color: var(--t3); font-size: 12.5px; gap: 4px; }
.acts { display: flex; gap: 12px; margin-top: 20px; }
.side ul { margin: 0; padding-left: 18px; color: var(--t2); font-size: 13px; line-height: 2; }
.mini { margin-top: 16px; display: flex; flex-direction: column; gap: 12px; }
.mi { display: flex; gap: 10px; align-items: flex-start; color: var(--brand); }
.mi b { font-size: 13px; color: var(--t1); display: block; }
</style>
