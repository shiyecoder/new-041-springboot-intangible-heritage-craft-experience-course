<template>
  <svg class="ic" :width="size" :height="size" :style="{ verticalAlign: '-2px' }">
    <use :href="`/icons.svg#i-${name}`" />
  </svg>
</template>

<script setup>
/**
 * 图标组件：直接复用 design/icons.svg 的 sprite，保证设计稿与实现 1:1。
 * 路径内 stroke="currentColor"，因此颜色跟随父级 color。
 */
defineProps({
  name: { type: String, default: 'dashboard' },
  size: { type: [Number, String], default: 18 }
})
</script>

<style scoped>
.ic { display: inline-block; flex: none; }
</style>
