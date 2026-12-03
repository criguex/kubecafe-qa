// Renderiza las escenas cuadro a cuadro con un solo navegador y arma GIF y MP4 con ffmpeg.
// Uso: node docs/scenes/export.mjs  (requiere playwright y ffmpeg)
import { chromium } from 'playwright';
import { execFileSync } from 'node:child_process';
import { mkdirSync, rmSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const assets = join(here, '..', 'assets');
const FPS = 12;
const jobs = [
  { scene: 'how-it-works', lang: 'es', out: 'how-it-works', duration: 15 },
  { scene: 'how-it-works', lang: 'en', out: 'how-it-works.en', duration: 15 },
  { scene: 'bdd', lang: 'es', out: 'bdd', duration: 15 },
  { scene: 'bdd', lang: 'en', out: 'bdd.en', duration: 15 },
  { scene: 'explained', lang: 'es', out: 'explained', duration: 20 },
  { scene: 'explained', lang: 'en', out: 'explained.en', duration: 20 },
];
const only = process.argv.slice(2);
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 960, height: 540 }, deviceScaleFactor: 1 });
for (const job of jobs.filter((j) => !only.length || only.includes(j.out))) {
  const frames = join(here, 'frames');
  rmSync(frames, { recursive: true, force: true });
  mkdirSync(frames);
  await page.goto(`file://${join(here, job.scene + '.html')}?lang=${job.lang}&t=0`);
  const n = Math.round(job.duration * FPS) + FPS;
  for (let i = 0; i < n; i++) {
    await page.evaluate((t) => window.render(t), Math.min(job.duration, i / FPS));
    await page.screenshot({ path: join(frames, `f${String(i).padStart(4, '0')}.png`) });
  }
  const input = ['-y', '-loglevel', 'error', '-framerate', String(FPS), '-i', join(frames, 'f%04d.png')];
  execFileSync('ffmpeg', [...input, '-vf', 'split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=5', '-loop', '0', join(assets, job.out + '.gif')]);
  execFileSync('ffmpeg', [...input, '-pix_fmt', 'yuv420p', '-movflags', '+faststart', join(assets, job.out + '.mp4')]);
  rmSync(frames, { recursive: true, force: true });
  console.log(job.out, n, 'cuadros');
}
await browser.close();
