<template>
  <div class="wrap">
    <div class="page-title">我的作品</div>
    <div class="page-sub">共 {{ total }} 件 · 申请寄售后由工坊审核定价，通过即上架集市</div>

    <div class="filters">
      <el-radio-group v-model="consignStatus" @change="reload">
        <el-radio-button :value="null">全部</el-radio-button>
        <el-radio-button :value="0">未寄售</el-radio-button>
        <el-radio-button :value="1">审核中</el-radio-button>
        <el-radio-button :value="2">在售</el-radio-button>
        <el-radio-button :value="3">已驳回</el-radio-button>
      </el-radio-group>
      <div class="sp" style="flex: 1"></div>
      <el-button type="primary" @click="$router.push('/portal/upload')">
        <el-icon><Plus /></el-icon>上传作品
      </el-button>
    </div>

    <div class="list" v-loading="loading">
      <div v-for="a in rows" :key="a.id" class="aw">
        <img :src="a.cover || '/brand/hero.jpg'" alt="" @click="$router.push(`/portal/artwork/${a.id}`)">
        <div class="bd">
          <div class="r1">
            <b>{{ a.title }}</b>
            <el-tag size="small" effect="light" :type="consignTag(a.consignStatus)">{{ a.consignStatusText }}</el-tag>
            <div class="sp" style="flex: 1"></div>
            <span class="muted small">{{ $fromNow(a.createTime) }}</span>
          </div>
          <div class="r2 muted small">
            {{ a.craftType }} · 用时 {{ a.usedMinutes }} 分钟 ·
            {{ a.rating ? `传承人给了 ${a.rating} 星` : '等待传承人点评' }}
          </div>
          <div class="r3">
            <div v-if="a.consignStatus === 2" class="money-line">
              上架价 <b class="mono">{{ $money(a.price) }}</b>
              <span class="muted small">成交后你拿 {{ $money(a.price * 0.7) }}</span>
            </div>
            <div v-else-if="a.consignStatus === 1" class="money-line muted small">
              已申请 {{ $money(a.consignPrice) }}，等待工坊审核
            </div>
            <div v-else-if="a.consignStatus === 3" class="money-line muted small">
              审核未通过{{ a.remark ? '：' + a.remark : '' }}
            </div>
            <div class="sp" style="flex: 1"></div>
            <el-button v-if="a.status !== 2 && a.consignStatus !== 1 && a.consignStatus !== 2"
                       size="small" type="primary" plain @click="openConsign(a)">
              {{ a.consignStatus === 3 ? '重新申请寄售' : '申请寄售' }}
            </el-button>
            <el-button size="small" @click="$router.push(`/portal/artwork/${a.id}`)">查看</el-button>
          </div>
        </div>
      </div>
      <div v-if="!loading && !rows.length" class="empty">
        还没有上传过作品，<el-link type="primary" :underline="false" @click="$router.push('/portal/upload')">现在去传一件</el-link>
      </div>
    </div>

    <div class="pager">
      <span class="muted">第 {{ q.page }} 页</span>
      <el-pagination v-model:current-page="q.page" :page-size="q.size" :total="total"
                     layout="prev, pager, next" background @change="load" />
    </div>

    <el-dialog v-model="dlg" title="申请寄售" width="460px" destroy-on-close>
      <div v-if="cur" class="cs">
        <img :src="cur.cover || '/brand/hero.jpg'" alt="">
        <div>
          <b>{{ cur.title }}</b>
          <div class="muted small">{{ cur.craftType }} · 用时 {{ cur.usedMinutes }} 分钟</div>
        </div>
      </div>
      <el-form label-width="90px" style="margin-top: 16px">
        <el-form-item label="期望售价" required>
          <el-input-number v-model="price" :min="1" :precision="2" :step="50" style="width: 100%" />
        </el-form-item>
      </el-form>
      <p class="muted small" style="margin: 0">
        提交后由工坊结合同类作品定价审核，可能会调整最终上架价。
        成交后你获得 70%，平台抽成 30%。
      </p>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submitConsign">提交申请</el-button>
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
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const cur = ref(null)
const price = ref(200)
const consignStatus = ref(null)

const q = reactive({ page: 1, size: 6 })

function consignTag(s) { return { 0: 'info', 1: 'warning', 2: 'success', 3: 'danger' }[s] || 'info' }

async function load() {
  loading.value = true
  try {
    const d = await artworkApi.mine({
      page: q.page, size: q.size,
      consignStatus: consignStatus.value === null ? undefined : consignStatus.value
    })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function reload() { q.page = 1; load() }

function openConsign(a) {
  cur.value = a
  price.value = Number(a.consignPrice) || 200
  dlg.value = true
}

async function submitConsign() {
  if (!price.value || price.value <= 0) return ElMessage.warning('请填写期望售价')
  saving.value = true
  try {
    await artworkApi.consign(cur.value.id, { price: price.value })
    ElMessage.success('已提交寄售申请，等待工坊审核')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

onMounted(load)
</script>

<style scoped>
.list { display: flex; flex-direction: column; gap: 12px; min-height: 160px; }
.aw { display: flex; gap: 14px; background: #fff; border-radius: 14px; box-shadow: var(--sh); padding: 12px; }
.aw > img { width: 108px; height: 108px; border-radius: 10px; object-fit: cover; cursor: pointer; background: var(--brand-l); flex: none; }
.bd { flex: 1; min-width: 0; display: flex; flex-direction: column; justify-content: center; gap: 6px; }
.r1 { display: flex; align-items: center; gap: 8px; }
.r1 b { font-size: 15px; }
.r3 { display: flex; align-items: center; gap: 10px; }
.money-line { font-size: 13px; }
.money-line b { color: var(--accent); font-size: 16px; }
.small { font-size: 12px; }
.cs { display: flex; gap: 12px; align-items: center; }
.cs img { width: 76px; height: 76px; border-radius: 10px; object-fit: cover; background: var(--brand-l); }
</style>
