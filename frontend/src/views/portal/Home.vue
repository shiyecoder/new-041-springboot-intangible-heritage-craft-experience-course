<template>
  <div class="wrap">
    <section class="hero">
      <img :src="'/brand/hero.jpg'" alt="">
      <div class="hero-mask"></div>
      <div class="hero-txt">
        <div class="chips">
          <span v-for="t in overview.craftTypes" :key="t" class="chip light">{{ t }}</span>
        </div>
        <h1>{{ overview.studioName || '云染非遗工坊' }}</h1>
        <p>跟着传承人上手一门老手艺：扎染、陶艺、竹编、木作、剪纸。<br>
          课程可线上约、作品可上传展售，成交后作者拿七成。</p>
        <div class="hero-btns">
          <el-button type="primary" size="large" @click="$router.push('/portal/courses')">预约体验课</el-button>
          <el-button size="large" plain @click="$router.push('/portal/artworks')">逛逛作品墙</el-button>
        </div>
      </div>
      <div class="hero-stat">
        <div><b class="num">{{ overview.courseTotal || 0 }}</b><span>门体验课程</span></div>
        <div><b class="num">{{ overview.inheritorTotal || 0 }}</b><span>位传承人</span></div>
        <div><b class="num">{{ overview.artworkTotal || 0 }}</b><span>件学员作品</span></div>
      </div>
    </section>

    <div class="sec-h">
      <h2>热门体验课程</h2>
      <span class="muted">按材料费从低到高，适合第一次上手</span>
      <div class="sp"></div>
      <el-link type="primary" :underline="false" @click="$router.push('/portal/courses')">全部课程 →</el-link>
    </div>

    <div class="cards">
      <div v-for="c in home.courses" :key="c.id" class="pcard" @click="$router.push(`/portal/course/${c.id}`)">
        <img :src="c.cover || '/brand/hero.jpg'" alt="">
        <div class="b">
          <div class="row1">
            <span class="chip">{{ c.craftType }}</span>
            <span class="muted">{{ c.difficultyText }}</span>
            <div class="sp"></div>
            <b class="mono" style="color: var(--accent)">{{ $money(c.materialFee) }}</b>
          </div>
          <h3>{{ c.name }}</h3>
          <div class="muted small">{{ c.inheritorName }} 授课 · {{ c.duration }} 分钟 · {{ c.capacity }} 人小班</div>
          <div class="nextslot" v-if="c.nextSlot">
            <Icon name="clock" :size="13" />
            最近场次 {{ $fmt(c.nextSlot.startTime) }} · 余 {{ c.nextSlot.remain }} 位
          </div>
          <div class="nextslot empty-slot" v-else>暂无开放场次，可关注下月排期</div>
        </div>
      </div>
      <div v-if="!home.courses || !home.courses.length" class="empty" style="grid-column: 1 / -1">
        课程正在筹备中，请稍后再来。
      </div>
    </div>

    <div class="sec-h">
      <h2>学员作品墙</h2>
      <span class="muted">用一节课的时间做出来的东西</span>
      <div class="sp"></div>
      <el-link type="primary" :underline="false" @click="$router.push('/portal/artworks')">看更多 →</el-link>
    </div>

    <div class="wall">
      <div v-for="a in home.artworks" :key="a.id" class="art" @click="$router.push(`/portal/artwork/${a.id}`)">
        <img :src="a.cover || '/brand/hero.jpg'" alt="">
        <div class="b">
          <b>{{ a.title }}</b>
          <div class="m">
            <Icon name="user" :size="12" />{{ a.authorName }}
            <div class="sp"></div>
            <Icon name="star" :size="12" />{{ a.likes }}
          </div>
        </div>
      </div>
    </div>

    <div class="two">
      <div class="card">
        <div class="card-h">
          <h2>工坊公告</h2>
          <div class="sp"></div>
          <el-link type="primary" :underline="false" @click="$router.push('/portal/notices')">全部</el-link>
        </div>
        <div v-for="n in home.notices" :key="n.id" class="notice">
          <span class="dot" :style="{ background: 'var(--accent)' }"></span>
          <div class="nt">
            <b>{{ n.title }}</b>
            <div class="muted small">{{ $fmtDate(n.publishAt || n.createTime) }}</div>
          </div>
        </div>
        <div v-if="!home.notices || !home.notices.length" class="empty">暂无公告</div>
      </div>

      <div class="card">
        <div class="card-h">
          <h2>材料包</h2>
          <span class="muted">可随课程加购</span>
        </div>
        <div v-for="m in home.materials" :key="m.id" class="mat">
          <img :src="m.image || '/brand/hero.jpg'" alt="">
          <div>
            <b>{{ m.name }}</b>
            <div class="muted small">{{ m.spec }}</div>
          </div>
          <div class="sp"></div>
          <b class="mono">{{ $money(m.price) }}</b>
        </div>
        <div v-if="!home.materials || !home.materials.length" class="empty">暂无材料包</div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { publicApi } from '@/api'

const home = reactive({ courses: [], artworks: [], notices: [], materials: [] })
const overview = ref({})

onMounted(async () => {
  const d = await publicApi.home()
  overview.value = d.overview || {}
  home.courses = d.courses || []
  home.artworks = d.artworks || []
  home.notices = d.notices || []
  home.materials = d.materials || []
})
</script>

<style scoped>
.hero { position: relative; height: 348px; border-radius: 18px; overflow: hidden; box-shadow: var(--sh2); }
.hero > img { width: 100%; height: 100%; object-fit: cover; display: block; }
.hero-mask {
  position: absolute; inset: 0;
  background: linear-gradient(90deg, rgba(20, 38, 52, .9) 8%, rgba(20, 38, 52, .55) 52%, rgba(20, 38, 52, .1) 100%);
}
.hero-txt { position: absolute; left: 46px; top: 62px; color: #fff; max-width: 560px; }
.hero-txt h1 { font-size: 32px; letter-spacing: 1px; margin: 12px 0 10px; }
.hero-txt p { color: #D6E2EA; line-height: 1.85; font-size: 13.5px; margin: 0 0 20px; }
.chips { display: flex; gap: 8px; }
.chip.light { background: rgba(255, 255, 255, .18); color: #fff; }
.hero-btns { display: flex; gap: 12px; }
.hero-btns .el-button { --el-button-bg-color: var(--accent); --el-button-border-color: var(--accent); }
.hero-btns .el-button.is-plain { background: transparent; color: #fff; border-color: rgba(255, 255, 255, .5); }
.hero-stat {
  position: absolute; right: 34px; bottom: 26px; display: flex; gap: 34px;
  color: #fff; text-align: right;
}
.hero-stat b { font-size: 26px; display: block; line-height: 1.2; }
.hero-stat span { font-size: 12px; color: #C6D5DF; }

.cards { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; }
.pcard h3 { font-size: 15px; font-weight: 600; margin: 6px 0 3px; }
.pcard .row1 { display: flex; align-items: center; gap: 8px; }
.pcard .row1 .sp { flex: 1; }
.small { font-size: 12px; }
.nextslot {
  display: flex; align-items: center; gap: 5px; margin-top: 9px; font-size: 12px;
  color: var(--brand); background: var(--brand-l); border-radius: 8px; padding: 5px 8px;
}
.nextslot.empty-slot { color: var(--t3); background: #F5F3EE; }

.two { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; margin-top: 24px; }
.notice { display: flex; gap: 8px; align-items: center; padding: 9px 0; border-bottom: 1px dashed var(--line); }
.notice:last-child { border-bottom: none; }
.nt b { font-size: 13.5px; font-weight: 500; }
.mat { display: flex; align-items: center; gap: 10px; padding: 8px 0; border-bottom: 1px dashed var(--line); }
.mat:last-child { border-bottom: none; }
.mat img { width: 46px; height: 40px; border-radius: 8px; object-fit: cover; background: var(--brand-l); }
.mat .sp { flex: 1; }
</style>
