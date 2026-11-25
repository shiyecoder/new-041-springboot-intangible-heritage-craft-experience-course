import { ref, computed, watch } from 'vue'

/**
 * 卡片式列表的前端分页
 * 适用场景：课程、作品墙、材料包等卡片列表，服务端一次返回全量（数据量有限），
 * 由前端切片分页，保证页面统一有「页码 + 每页条数」控件；表格类列表仍走服务端分页。
 *
 * @param {import('vue').Ref<Array>} source 全量数据
 * @param {number} size 默认每页条数
 */
export function usePager(source, size = 8) {
  const page = ref(1)
  const pageSize = ref(size)

  const total = computed(() => (source.value || []).length)

  const view = computed(() => {
    const start = (page.value - 1) * pageSize.value
    return (source.value || []).slice(start, start + pageSize.value)
  })

  // 数据刷新后页码越界时回到第一页，避免出现空白页
  watch(total, (t) => {
    const maxPage = Math.max(1, Math.ceil(t / pageSize.value))
    if (page.value > maxPage) page.value = 1
  })

  function reset() {
    page.value = 1
  }

  return { page, pageSize, total, view, reset }
}
