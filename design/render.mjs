/**
 * 把 design/mocks/*.html 渲染成 design/pages/*.png（1920×1080）
 * 运行：cd frontend && node ../design/render.mjs
 */
import { createRequire } from 'module'
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const HERE = path.dirname(fileURLToPath(import.meta.url))
// design/ 目录没有 node_modules，借用 frontend 的依赖
const require = createRequire(path.join(HERE, '..', 'frontend', 'package.json'))
const puppeteer = require('puppeteer-core')
const MOCKS = path.join(HERE, 'mocks')
const OUT = path.join(HERE, 'pages')
const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'

fs.mkdirSync(OUT, { recursive: true })

const browser = await puppeteer.launch({
  executablePath: CHROME,
  headless: 'new',
  args: ['--no-sandbox', '--disable-gpu', '--hide-scrollbars',
         '--force-device-scale-factor=1', '--force-color-profile=srgb']
})
const page = await browser.newPage()
await page.setViewport({ width: 1920, height: 1080 })

for (const f of fs.readdirSync(MOCKS).filter(x => x.endsWith('.html')).sort()) {
  const url = 'file:///' + path.join(MOCKS, f).replace(/\\/g, '/')
  await page.goto(url, { waitUntil: 'networkidle0' })
  await new Promise(r => setTimeout(r, 300))
  const png = path.join(OUT, f.replace(/\.html$/, '.png'))
  await page.screenshot({ path: png })
  console.log('[shot]', path.basename(png))
}
await browser.close()
console.log('done ->', OUT)
