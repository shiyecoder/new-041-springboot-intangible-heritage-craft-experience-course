<template>
  <div class="dash" v-loading="loading">
    <div class="kpi-row">
      <div class="stat"><div class="k">本月约课</div><div class="v num">{{ kpi.monthBookings || 0 }}</div><div class="d">人次（去取消）</div></div>
      <div class="stat o"><div class="k">核销率</div><div class="v num">{{ kpi.verifyRate || 0 }}%</div><div class="d">到场 / 报名</div></div>
      <div class="stat g"><div class="k">课程收入</div><div class="v num">{{ money(kpi.courseIncome) }}</div><div class="d">含加购材料包</div></div>
      <div class="stat p"><div class="k">作品成交</div><div class="v num">{{ kpi.artworkSold || 0 }} 件</div><div class="d">{{ money(kpi.artworkAmount) }}</div></div>
      <div class="stat b"><div class="k">待结算分成</div><div class="v num">{{ money(kpi.pendingSettle) }}</div><div class="d">作者 70% 部分</div></div>
      <div class="stat"><div class="k">材料成本</div><div class="v num">{{ money(kpi.materialCost) }}</div><div class="d">占收入 {{ kpi.costRate || 0 }}%</div></div>
    </div>

    <div class="charts">
      <div class="card">
        <div class="card-h"><h2>近 6 个月约课人次</h2><div class="sp"></div><span class="muted" style="font-size:11.5px">人次</span></div>
        <div class="chart-b"><EChart :option="optBookings" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>近 6 个月核销率</h2><div class="sp"></div><span class="muted" style="font-size:11.5px">%</span></div>
        <div class="chart-b"><EChart :option="optVerify" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>工艺类型课程占比</h2></div>
        <div class="chart-b"><EChart :option="optCraft" /></div>
      </div>

      <div class="card">
        <div class="card-h"><h2>本月课程报名排行</h2><div class="sp"></div><span class="muted" style="font-size:11.5px">人次</span></div>
        <div class="chart-b"><EChart :option="optRank" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>本月材料成本构成</h2><div class="sp"></div><span class="muted" style="font-size:11.5px">按工艺</span></div>
        <div class="chart-b"><EChart :option="optCost" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>近 6 个月作品成交额</h2><div class="sp"></div><span class="muted" style="font-size:11.5px">元</span></div>
        <div class="chart-b"><EChart :option="optArt" /></div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import EChart from '@/components/EChart.vue'
import { statApi } from '@/api'
import { money } from '@/utils/format'

const loading = ref(false)
const kpi = ref({})
const charts = ref({ months: [], bookings: [], verifyRate: [], craftPie: [], courseRank: [], materialCost: [], artworkAmount: [] })

const AXIS = { axisLine: { lineStyle: { color: '#E3DFD6' } }, axisLabel: { color: '#949BA0', fontSize: 11 }, splitLine: { lineStyle: { color: '#F2EFE9' } } }
const COLORS = ['#2C4A63', '#B4552D', '#4B7F5A', '#9C5A70', '#8A6438']

const optBookings = computed(() => ({
  grid: { left: 8, right: 12, top: 16, bottom: 6, containLabel: true },
  tooltip: { trigger: 'axis' },
  xAxis: { type: 'category', data: charts.value.months, ...AXIS },
  yAxis: { type: 'value', ...AXIS },
  series: [{
    type: 'bar', data: charts.value.bookings, barWidth: '46%',
    itemStyle: { color: '#2C4A63', borderRadius: [5, 5, 0, 0] }
  }]
}))

const optVerify = computed(() => ({
  grid: { left: 8, right: 14, top: 16, bottom: 6, containLabel: true },
  tooltip: { trigger: 'axis', valueFormatter: v => v + '%' },
  xAxis: { type: 'category', data: charts.value.months, boundaryGap: false, ...AXIS },
  yAxis: { type: 'value', min: 0, max: 100, ...AXIS },
  series: [{
    type: 'line', data: charts.value.verifyRate, smooth: true, symbolSize: 6,
    lineStyle: { color: '#2C4A63', width: 2.2 },
    itemStyle: { color: '#B4552D' },
    areaStyle: { color: 'rgba(44,74,99,.08)' }
  }]
}))

const optCraft = computed(() => ({
  tooltip: { trigger: 'item' },
  legend: { bottom: 0, icon: 'roundRect', itemWidth: 8, itemHeight: 8, textStyle: { fontSize: 11, color: '#5F686E' } },
  series: [{
    type: 'pie', radius: ['46%', '70%'], center: ['50%', '44%'],
    data: charts.value.craftPie.map((x, i) => ({ ...x, itemStyle: { color: COLORS[i % COLORS.length] } })),
    label: { show: false },
    itemStyle: { borderColor: '#fff', borderWidth: 2 }
  }]
}))

const optRank = computed(() => {
  const list = [...(charts.value.courseRank || [])].reverse()
  return {
    grid: { left: 8, right: 26, top: 10, bottom: 6, containLabel: true },
    tooltip: { trigger: 'axis' },
    xAxis: { type: 'value', ...AXIS },
    yAxis: { type: 'category', data: list.map(x => x.name), ...AXIS, axisLabel: { color: '#5F686E', fontSize: 11.5 } },
    series: [{
      type: 'bar', data: list.map(x => x.value), barWidth: '48%',
      itemStyle: { color: '#B4552D', borderRadius: [0, 4, 4, 0] },
      label: { show: true, position: 'right', fontSize: 11, color: '#5F686E' }
    }]
  }
})

const optCost = computed(() => {
  const list = charts.value.materialCost || []
  return {
    tooltip: { trigger: 'item', valueFormatter: v => '¥' + Number(v).toFixed(2) },
    legend: { bottom: 0, icon: 'roundRect', itemWidth: 8, itemHeight: 8, textStyle: { fontSize: 11, color: '#5F686E' } },
    series: [{
      type: 'pie', roseType: 'radius', radius: ['28%', '68%'], center: ['50%', '44%'],
      data: list.map((x, i) => ({ ...x, itemStyle: { color: COLORS[i % COLORS.length] } })),
      label: { show: false },
      itemStyle: { borderColor: '#fff', borderWidth: 2 }
    }]
  }
})

const optArt = computed(() => ({
  grid: { left: 8, right: 14, top: 16, bottom: 6, containLabel: true },
  tooltip: { trigger: 'axis', valueFormatter: v => '¥' + Number(v).toFixed(2) },
  xAxis: { type: 'category', data: charts.value.months, ...AXIS },
  yAxis: { type: 'value', ...AXIS },
  series: [{
    type: 'bar', data: charts.value.artworkAmount, barWidth: '46%',
    itemStyle: { color: '#4B7F5A', borderRadius: [5, 5, 0, 0] }
  }]
}))

onMounted(async () => {
  loading.value = true
  try {
    const d = await statApi.dashboard()
    kpi.value = d.kpi || {}
    charts.value = d.charts || charts.value
  } finally { loading.value = false }
})
</script>

<style scoped>
.dash { display: flex; flex-direction: column; height: calc(100vh - 90px); }
.charts { flex: 1; display: grid; grid-template-columns: repeat(3, 1fr); grid-template-rows: 1fr 1fr; gap: 12px; min-height: 0; }
.charts .card { display: flex; flex-direction: column; padding: 12px 14px; margin-bottom: 0; min-height: 0; }
.charts .card-h { margin-bottom: 4px; }
.charts .card-h h2 { font-size: 14px; }
.chart-b { flex: 1; min-height: 0; }
</style>
