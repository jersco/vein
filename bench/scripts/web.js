// web.js URL OUT.png: what the first load of a web build fetches, each file compressed with gzip -9 and brotli, and a
// picture of what then stands on the page.
const zlib = require('zlib');
const { chromium } = require('playwright');
const [url, picture] = process.argv.slice(2);
(async () => {
  const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: 400, height: 800 } });
  const files = [];
  page.on('response', (r) => files.push(r.body().then((b) => ({ url: r.url(), raw: b.length, gzip: zlib.gzipSync(b, { level: 9 }).length,
    br: zlib.brotliCompressSync(b).length })).catch(() => null)));
  await page.goto(url, { waitUntil: 'networkidle', timeout: 600000 });
  await page.waitForTimeout(8000);
  await page.screenshot({ path: picture });
  const got = (await Promise.all(files)).filter(Boolean);
  const sum = (k) => got.reduce((n, f) => n + f[k], 0);
  for (const f of got.sort((a, b) => b.br - a.br)) console.log(`FILE ${f.br} ${f.gzip} ${f.raw} ${f.url}`);
  console.log(`TOTAL files=${got.length} raw=${sum('raw')} gzip=${sum('gzip')} brotli=${sum('br')}`);
  await browser.close();
})();
