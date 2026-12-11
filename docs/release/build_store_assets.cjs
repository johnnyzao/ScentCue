/* Render Play graphics from the Scent Cue identity and catalogue note assets.
   Run with Playwright, Google Chrome and Python/Pillow available. */
const path = require('node:path');
const fs = require('node:fs/promises');
const { chromium } = require(process.env.SCENT_CUE_PLAYWRIGHT || 'playwright');
const { execFileSync } = require('node:child_process');

const project = path.resolve(__dirname, '../..');
const output = path.join(__dirname, 'assets');
const relative = (...parts) => path.join(project, ...parts);
const textFile = file => fs.readFile(file, 'utf8');
const dataUrl = async (file, type) => 'data:' + type + ';base64,' + (await fs.readFile(file)).toString('base64');

async function save(page, width, height, markup, name, omitBackground = false) {
  await page.setViewportSize({ width, height });
  await page.setContent(markup);
  await page.evaluate(async () => {
    await document.fonts.ready;
    await Promise.all([...document.images].map(image => image.decode()));
  });
  return page.screenshot({
    path: name === null ? undefined : path.resolve(output, name),
    animations: 'disabled',
    omitBackground
  });
}

function markMarkup(logo, scale, background) {
  const fill = background === null ? 'transparent' : background;
  return '<!doctype html><meta charset="utf-8"><style>' +
    '*{box-sizing:border-box}body{margin:0;display:grid;place-items:center;height:100vh;background:' + fill +
    '}svg{width:' + scale + '%;height:' + scale + '%}</style>' + logo;
}

function androidMark(logo, size, scale, colours) {
  const paths = [...logo.matchAll(/<path\b([^>]+)\/>/g)]
    .map(match => Object.fromEntries([...match[1].matchAll(/([\w-]+)="([^"]+)"/g)]
      .map(attribute => [attribute[1], attribute[2]])));
  if (paths.length !== 4) throw new Error('Review the four Curva de vidro layers before regenerating.');
  const vectorPaths = paths.map((shape, index) => {
    const fill = colours[index] || shape.fill;
    const fillType = shape['fill-rule'] === 'evenodd' ? ' android:fillType="evenOdd"' : '';
    const alpha = shape.opacity ? ' android:fillAlpha="' + shape.opacity + '"' : '';
    return '        <path android:fillColor="' + fill + '"' + fillType + alpha +
      '\n            android:pathData="' + shape.d + '" />';
  }).join('\n');
  return '<?xml version="1.0" encoding="utf-8"?>\n<!-- Curva de vidro 03B -->\n' +
    '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n' +
    '    android:width="' + size + 'dp" android:height="' + size + 'dp"\n' +
    '    android:viewportWidth="64" android:viewportHeight="64">\n' +
    '    <group android:pivotX="32" android:pivotY="32" android:scaleX="' + scale +
    '" android:scaleY="' + scale + '">\n' + vectorPaths + '\n    </group>\n</vector>\n';
}

async function buildNativeImages(page, light, dark) {
  const ios = relative('app', 'ios', 'Runner', 'Assets.xcassets');
  const android = relative('app', 'android', 'app', 'src', 'main', 'res');
  const web = relative('app', 'web');
  const icon = markMarkup(dark, 72, '#1c2328');
  const icons = path.join(ios, 'AppIcon.appiconset');
  const catalog = JSON.parse(await textFile(path.join(icons, 'Contents.json')));
  const appleSizes = new Map(catalog.images.map(image => {
    const side = parseFloat(image.size) * parseInt(image.scale, 10);
    return [image.filename, side];
  }));
  for (const [file, side] of appleSizes) {
    await save(page, side, side, icon, path.join(icons, file));
  }
  for (const [density, side] of [['mdpi', 48], ['hdpi', 72], ['xhdpi', 96], ['xxhdpi', 144], ['xxxhdpi', 192]]) {
    await save(page, side, side, icon, path.join(android, 'mipmap-' + density, 'ic_launcher.png'));
  }
  const vectors = path.join(android, 'drawable');
  await fs.writeFile(path.join(vectors, 'brand_launcher.xml'), androidMark(dark, 108, 0.68, []));
  await fs.writeFile(path.join(vectors, 'brand_launcher_mono.xml'), androidMark(dark, 108, 0.68, Array(4).fill('#FFFFFFFF')));
  const splashColours = ['@color/splash_accent', '@color/splash_ink', '@color/splash_ink', '@color/splash_accent'];
  await fs.writeFile(path.join(vectors, 'brand_splash.xml'), androidMark(dark, 288, 0.48, splashColours));
  for (const [suffix, logo] of [['', light], ['-dark', dark]]) {
    for (const factor of [1, 2, 3]) {
      const side = 100 * factor;
      const file = 'LaunchImage' + suffix + (factor === 1 ? '' : '@' + factor + 'x') + '.png';
      await save(page, side, side, markMarkup(logo, 85, null), path.join(ios, 'LaunchImage.imageset', file), true);
    }
  }
  for (const side of [192, 512]) {
    await save(page, side, side, icon, path.join(web, 'icons', 'Icon-' + side + '.png'));
    await save(page, side, side, markMarkup(dark, 64, '#1c2328'), path.join(web, 'icons', 'Icon-maskable-' + side + '.png'));
  }
  await save(page, 48, 48, icon, path.join(web, 'favicon.png'));
  await fs.writeFile(path.join(web, 'favicon.svg'),
    dark.replace('</title>', '</title>\n  <rect width="64" height="64" fill="#1C2328"/>'));
}

async function main() {
  const logo = await textFile(relative('identity', 'assets', 'brand', 'scent-cue', 'curva-night.svg'));
  const font = await dataUrl(relative('app', 'assets', 'fonts', 'newsreader.ttf'), 'font/ttf');
  const notes = await Promise.all(['bergamota', 'cedro', 'baunilha'].map(
    note => dataUrl(relative('app', 'assets', 'notes', note + '.webp'), 'image/webp')
  ));
  await fs.mkdir(output, { recursive: true });
  const browser = await chromium.launch({ channel: 'chrome' });
  try {
    const page = await browser.newPage({ deviceScaleFactor: 1 });
    if (process.argv.includes('--native')) {
      const light = await textFile(relative('identity', 'assets', 'brand', 'scent-cue', 'curva-day.svg'));
      await buildNativeImages(page, light, logo);
      return;
    }
    const base = '<!doctype html><meta charset="utf-8"><style>*{box-sizing:border-box}body{margin:0;overflow:hidden}';
    await save(page, 512, 512, base + 'body{background:#1c2328;display:grid;place-items:center;height:100vh}svg{width:72%;height:72%}</style>' + logo, 'google-icon.png', true);
    await save(page, 512, 512, base + 'body{background:#35545f;display:grid;place-items:center;height:100vh}svg{width:66%;height:66%}</style>' +
      '<svg viewBox="0 0 64 64" aria-hidden="true"><rect fill="#a7bec7" x="9" y="34" width="12" height="19" rx="3"/><rect fill="#dae4e6" x="26" y="23" width="12" height="30" rx="3"/><rect fill="#f0f2f1" x="43" y="11" width="12" height="42" rx="3"/></svg>', 'google-pro-icon.png', true);
    execFileSync(process.env.SCENT_CUE_PYTHON || 'python', [
      '-c',
      'from PIL import Image\nimport sys\nfor path in sys.argv[1:]:\n    with Image.open(path) as source:\n        icon = source.convert("RGBA")\n    icon.save(path, format="PNG", optimize=True)',
      ...['google-icon.png', 'google-pro-icon.png'].map(file => path.join(output, file))
    ]);
    for (const [locale, headline] of [['pt-PT', 'A tua coleção<br>de perfumes'], ['en', 'Your fragrance<br>collection']]) {
      const strip = notes.map((url, index) => '<div class="note n' + index + '"><img alt="" src="' + url + '"></div>').join('');
      const graphic = base + '@font-face{font-family:News;src:url(' + font + ') format("truetype");font-weight:400 700}' +
        'body{background:#1c2328;color:#f0f2f1;position:relative;width:1024px;height:500px;display:grid;align-items:center}' +
        '.title{width:500px;padding-left:68px;z-index:2;position:relative}.title span{font:500 24px/1 News,Georgia;color:#c3d0d5}.title h1{font:500 68px/.97 News,Georgia;margin:24px 0 0;letter-spacing:-1.9px}' +
        '.plates{position:absolute;inset:0 0 0 475px;display:grid;grid-template-columns:repeat(3,1fr);gap:4px;transform:skewX(-11deg);transform-origin:top right;padding-right:2px}' +
        '.note{overflow:hidden}.note img{width:145%;height:100%;margin-left:-20%;object-fit:cover;transform:skewX(11deg) scale(1.02)}.n0 img{object-position:49% 50%}.n1 img{object-position:52% 50%}.n2 img{object-position:54% 50%}' +
        '.shade{position:absolute;inset:0;z-index:1;background:linear-gradient(90deg,#1c2328 0%,#1c2328 39%,#1c232800 68%),linear-gradient(0deg,#1c232860,transparent 58%)}' +
        '</style><div class="plates">' + strip + '</div><div class="shade"></div><div class="title"><span>Scent Cue</span><h1>' + headline + '</h1></div>';
      await save(page, 1024, 500, graphic, 'google-feature-' + locale + '.png');
    }
  } finally {
    await browser.close();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
