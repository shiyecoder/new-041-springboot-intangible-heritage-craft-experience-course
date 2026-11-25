<template>
  <div class="wrap">
    <el-page-header :content="course.name || '课程详情'" @back="$router.push('/portal/courses')" style="margin-bottom: 16px" />

    <div class="top" v-loading="loading">
      <img class="cover" :src="course.cover || '/brand/hero.jpg'" alt="">
      <div class="info">
        <div class="tags">
          <span class="chip">{{ course.craftType }}</span>
          <span class="chip">{{ course.difficultyText }}</span>
          <span class="chip">{{ course.duration }} 分钟</span>
          <span class="chip">每场 {{ course.capacity }} 人</span>
        </div>
        <h1>{{ course.name }}</h1>
        <p class="intro">{{ course.intro || '传承人会在课上带着大家从选材、成型到成品一步步完成，零基础也能做出满意的作品。' }}</p>
        <div class="meta">
          <div><span>材料费</span><b class="mono">{{ $money(course.materialFee) }}</b><i>每人，含耗材</i></div>
          <div><span>授课传承人</span><b>{{ course.inheritorName }}</b><i>{{ course.craftType }}方向</i></div>
          <div><span>可约场次</span><b class="mono">{{ slots.length }}</b><i>近两个月内</i></div>
        </div>
      </div>
    </div>

    <div class="cols">
      <div class="left">
        <div class="card">
          <div class="card-h">
            <h2>选择上课时间</h2>
            <div class="sp"></div>
            <el-date-picker v-model="month" type="month" placeholder="切换月份" value-format="YYYY-MM"
                            style="width: 160px" @change="loadSlots" />
          </div>
          <div class="days">
            <div v-for="(group, day) in grouped" :key="day" class="day">
              <div class="day-h">
                <b>{{ day }}</b>
                <span class="muted">{{ weekday(day) }}</span>
              </div>
              <div class="slots">
                <div v-for="s in group" :key="s.id" class="slot"
                     :class="{ on: picked && picked.id === s.id, off: s.remain <= 0 }"
                     @click="pick(s)">
                  <b class="mono">{{ $fmtTime(s.startTime) }} - {{ $fmtTime(s.endTime) }}</b>
                  <span>{{ s.remain > 0 ? `余 ${s.remain} 位` : '已满' }}</span>
                </div>
              </div>
            </div>
          </div>
          <div v-if="!slots.length" class="empty">
            当前月份没有可约场次，试试切换其他月份。
          </div>
        </div>

        <div class="card" style="margin-top: 14px">
          <div class="card-h"><h2>加购材料包（可选）</h2><span class="muted">课后可带走继续练习</span></div>
          <div class="mats">
            <div v-for="m in materials" :key="m.id" class="mat" :class="{ on: extra[m.id] > 0 }">
              <img :src="m.image || '/brand/hero.jpg'" alt="">
              <div class="mi">
                <b>{{ m.name }}</b>
                <div class="muted small">{{ m.spec }} · 库存 {{ m.stock }}</div>
              </div>
              <div class="sp"></div>
              <span class="mono price">{{ $money(m.price) }}</span>
              <el-input-number v-model="extra[m.id]" :min="0" :max="Math.min(5, m.stock)" size="small"
                               :disabled="m.stock <= 0" style="width: 96px" />
            </div>
            <div v-if="!materials.length" class="empty">暂无在售材料包</div>
          </div>
        </div>
      </div>

      <div class="right">
        <div class="card order">
          <div class="card-h"><h2>确认约课</h2></div>
          <el-form label-position="top">
            <el-form-item label="上课场次" required>
              <div class="picked" v-if="picked">
                <b>{{ $fmt(picked.startTime) }}</b>
                <span class="muted">至 {{ $fmtTime(picked.endTime) }} · 余 {{ picked.remain }} 位</span>
              </div>
              <div class="picked placeholder" v-else>请先在左侧选择上课时间</div>
            </el-form-item>
            <el-form-item label="参加人数" required>
              <el-input-number v-model="form.qty" :min="1" :max="Math.max(1, picked?.remain || 1)"
                               style="width: 100%" />
            </el-form-item>
            <el-form-item label="学员姓名" required>
              <el-input v-model="form.studentName" maxlength="16" placeholder="到店核验时用" />
            </el-form-item>
            <el-form-item label="手机号" required>
              <el-input v-model="form.phone" maxlength="11" placeholder="11 位手机号，用于核销与爽约统计" />
            </el-form-item>
            <el-form-item label="备注">
              <el-input v-model="form.remark" type="textarea" :rows="2" maxlength="60"
                        placeholder="如：带一位小朋友，需要围裙" />
            </el-form-item>
          </el-form>

          <div class="bill">
            <div class="line"><span>课时材料费</span><b class="mono">{{ $money(quote.materialFee) }}</b></div>
            <div class="line"><span>加购材料</span><b class="mono">{{ $money(quote.extraFee) }}</b></div>
            <div class="line total"><span>合计</span><b class="mono">{{ $money(quote.amount) }}</b></div>
          </div>

          <el-button type="primary" size="large" style="width: 100%; margin-top: 12px"
                     :loading="submitting" :disabled="!picked" @click="submit">
            确认约课
          </el-button>
          <p class="tip">
            开课前 24 小时可全额取消；之后取消退还 70%，扣 30% 作为材料损耗。<br>
            近 30 天爽约满 2 次将暂停约课 30 天。
          </p>
        </div>
      </div>
    </div>

    <el-result v-if="done" icon="success" title="约课成功"
               :sub-title="`约课号 ${done.bookingNo}，到店出示即可核销`" class="done">
      <template #extra>
        <el-button type="primary" @click="$router.push('/portal/bookings')">查看我的约课</el-button>
        <el-button @click="resetAll">再约一场</el-button>
      </template>
    </el-result>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import { bookingApi, materialApi, publicApi, slotApi } from '@/api'

const route = useRoute()
const course = ref({})
const slots = ref([])
const materials = ref([])
const picked = ref(null)
const loading = ref(false)
const submitting = ref(false)
const month = ref('')
const done = ref(null)

const form = reactive({ studentName: '', phone: '', qty: 1, remark: '' })
const extra = reactive({})
const quote = reactive({ materialFee: 0, extraFee: 0, amount: 0 })

/** 按日期分组，日期头显示「10-31 周五」 */
const grouped = computed(() => {
  const g = {}
  for (const s of slots.value) {
    const d = String(s.startTime).slice(0, 10)
    if (!g[d]) g[d] = []
    g[d].push(s)
  }
  return g
})

function weekday(day) {
  const d = new Date(day.replace(/-/g, '/'))
  return ['周日', '周一', '周二', '周三', '周四', '周五', '周六'][d.getDay()] || ''
}

function pick(s) {
  if (s.remain <= 0) return
  picked.value = s
  form.qty = Math.min(form.qty, s.remain) || 1
  refreshQuote()
}

function extraList() {
  return Object.entries(extra)
    .filter(([, q]) => q > 0)
    .map(([id, qty]) => ({ materialId: Number(id), qty }))
}

async function refreshQuote() {
  if (!picked.value) return
  try {
    const r = await bookingApi.quote({
      slotId: picked.value.id, qty: form.qty, materials: extraList()
    })
    quote.materialFee = r.materialFee
    quote.extraFee = r.extraFee
    quote.amount = r.amount
  } catch (e) { /* 报价失败时保留上次数字，提交时后端会再校验 */ }
}

watch([() => form.qty, () => JSON.stringify(extra)], refreshQuote)

async function loadSlots() {
  const list = await slotApi.available(course.value.id, month.value || undefined)
  slots.value = list || []
  if (picked.value && !slots.value.some(s => s.id === picked.value.id)) picked.value = null
}

async function submit() {
  if (!picked.value) return ElMessage.warning('请先选择上课时间')
  if (!form.studentName.trim()) return ElMessage.warning('请填写学员姓名')
  if (!/^1\d{10}$/.test(form.phone.trim())) return ElMessage.warning('请填写正确的 11 位手机号')
  submitting.value = true
  try {
    done.value = await bookingApi.create({
      slotId: picked.value.id,
      studentName: form.studentName.trim(),
      phone: form.phone.trim(),
      qty: form.qty,
      materials: extraList(),
      remark: form.remark
    })
    ElMessage.success('约课成功')
    window.scrollTo({ top: 0, behavior: 'smooth' })
  } finally {
    submitting.value = false
  }
}

function resetAll() {
  done.value = null
  picked.value = null
  form.remark = ''
  for (const k of Object.keys(extra)) delete extra[k]
  loadSlots()
}

onMounted(async () => {
  loading.value = true
  try {
    course.value = await publicApi.course(route.params.id)
    slots.value = course.value.slots || []
    materials.value = (await materialApi.list({ craftType: course.value.craftType })) || []
    for (const m of materials.value) extra[m.id] = 0
  } finally {
    loading.value = false
  }
})
</script>

<style scoped>
.top { display: grid; grid-template-columns: 460px 1fr; gap: 22px; background: #fff; border-radius: 16px; box-shadow: var(--sh); overflow: hidden; }
.cover { width: 100%; height: 300px; object-fit: cover; display: block; background: var(--brand-l); }
.info { padding: 22px 24px 22px 0; }
.info h1 { font-size: 25px; margin: 10px 0 8px; }
.tags { display: flex; gap: 8px; }
.intro { color: var(--t2); font-size: 13.5px; line-height: 1.85; margin: 0 0 18px; }
.meta { display: flex; gap: 40px; }
.meta span { display: block; font-size: 12px; color: var(--t3); }
.meta b { font-size: 19px; display: block; line-height: 1.4; }
.meta i { font-size: 11.5px; color: var(--t3); font-style: normal; }

.cols { display: grid; grid-template-columns: 1fr 366px; gap: 16px; margin-top: 16px; align-items: start; }
/* 日期分组两列排布，避免一天一个场次把左栏拉得很长 */
.days { display: grid; grid-template-columns: 1fr 1fr; gap: 4px 18px; }
.day { margin-bottom: 14px; }.day-h { display: flex; align-items: baseline; gap: 8px; margin-bottom: 8px; }
.day-h b { font-size: 13.5px; }
.slots { display: flex; flex-wrap: wrap; gap: 8px; }
.slot {
  border: 1px solid var(--line); border-radius: 10px; padding: 8px 12px; cursor: pointer;
  transition: .15s; background: #fff; min-width: 168px;
}
.slot b { display: block; font-size: 13px; }
.slot span { font-size: 11.5px; color: var(--t3); }
.slot:hover { border-color: var(--brand); }
.slot.on { border-color: var(--accent); background: var(--accent-l); }
.slot.on span { color: var(--accent); }
.slot.off { opacity: .45; cursor: not-allowed; background: #FAF8F4; }

.mats { display: flex; flex-direction: column; gap: 8px; }
.mat { display: flex; align-items: center; gap: 10px; border: 1px solid var(--line); border-radius: 10px; padding: 8px 10px; }
.mat.on { border-color: var(--accent); background: var(--accent-l); }
.mat img { width: 46px; height: 38px; border-radius: 8px; object-fit: cover; background: var(--brand-l); }
.mat .sp { flex: 1; }
.mat .price { font-size: 13px; }
.small { font-size: 12px; }

.order { position: sticky; top: 80px; }
.picked { background: #F8F6F1; border-radius: 10px; padding: 9px 12px; width: 100%; }
.picked b { font-size: 13.5px; display: block; }
.picked.placeholder { color: var(--t3); font-size: 13px; }
.bill { margin-top: 6px; border-top: 1px dashed var(--line); padding-top: 10px; }
.bill .line { display: flex; justify-content: space-between; font-size: 13px; padding: 3px 0; color: var(--t2); }
.bill .line.total { font-size: 15px; color: var(--t1); font-weight: 600; margin-top: 4px; }
.bill .line.total b { color: var(--accent); font-size: 20px; }
.tip { font-size: 11.5px; color: var(--t3); line-height: 1.7; margin: 10px 0 0; }
.done { margin-top: 16px; }
</style>
