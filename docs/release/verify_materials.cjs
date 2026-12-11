/* Check metadata limits, files and browser flows. No calls to real services. */
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const http = require('node:http');
const os = require('node:os');
const path = require('node:path');
const zlib = require('node:zlib');
const { execFileSync } = require('node:child_process');
const { chromium } = require(process.env.SCENT_CUE_PLAYWRIGHT || 'playwright');

const project = path.resolve(__dirname, '../..');
const python = process.env.SCENT_CUE_PYTHON || 'python';
const output = path.join(project, 'public');
const backend = 'https://scent-cue-validation.invalid';

async function verifyMetadata() {
  const values = JSON.parse(await fs.readFile(path.join(__dirname, 'store-text.json')));
  const limits = {
    name: 30,
    appleSubtitle: 30,
    applePromotionalText: 170,
    appleKeywords: 100,
    googleShortDescription: 80,
    description: 4000,
    googleReleaseNotes: 500,
    proName: 30,
    proAppleDescription: 45,
    proGoogleDescription: 200
  };
  assert.deepEqual(Object.keys(values), ['pt-PT', 'en']);
  for (const [locale, strings] of Object.entries(values)) {
    for (const [field, limit] of Object.entries(limits)) {
      const value = strings[field];
      const size = field === 'appleKeywords' ? Buffer.byteLength(value) : [...value].length;
      assert(size > 0 && size <= limit, locale + ' ' + field + ' length is ' + size);
    }
    assert(strings.appleKeywords.split(',').every(word => word.length > 2));
  }
  const expected = [
    ['google-icon.png', 512, 512, 6, 1024 * 1024],
    ['google-pro-icon.png', 512, 512, 6, 1024 * 1024],
    ['google-feature-pt-PT.png', 1024, 500, 2, 15 * 1024 * 1024],
    ['google-feature-en.png', 1024, 500, 2, 15 * 1024 * 1024]
  ];
  for (const [name, width, height, colour, maxBytes] of expected) {
    const png = await fs.readFile(path.join(__dirname, 'assets', name));
    assert.deepEqual([...png.subarray(0, 8)], [137, 80, 78, 71, 13, 10, 26, 10], name);
    assert.deepEqual([png.readUInt32BE(16), png.readUInt32BE(20), png[24], png[25]], [width, height, 8, colour], name);
    assert(png.length <= maxBytes);
  }
  const encoded = await fs.readFile(path.join(output, 'data/catalogue.json.gz'));
  assert(zlib.gunzipSync(encoded).equals(await fs.readFile(path.join(project, 'app/assets/catalogue/catalogue.json'))));
  for (const file of ['NOTICE.txt', 'photos.json']) {
    assert((await fs.readFile(path.join(output, 'data', file))).equals(await fs.readFile(path.join(project, 'app/assets/catalogue', file))));
  }
}

function listen(production) {
  const types = {
    '.html': 'text/html; charset=utf-8',
    '.js': 'application/javascript',
    '.css': 'text/css; charset=utf-8',
    '.svg': 'image/svg+xml',
    '.ttf': 'font/ttf',
    '.gz': 'application/gzip'
  };
  const server = http.createServer(async (req, res) => {
    try {
      const requested = new URL(req.url, 'http://localhost').pathname;
      const isProduction = requested.startsWith('/candidate/');
      const base = isProduction ? production : output;
      const name = isProduction ? requested.slice('/candidate/'.length) : requested.slice(1);
      const file = path.resolve(base, name || 'index.html');
      if (!file.startsWith(base + path.sep)) {
        res.writeHead(400).end();
        return;
      }
      const payload = await fs.readFile(file);
      res.setHeader('content-type', types[path.extname(file)] || 'application/octet-stream');
      res.end(payload);
    } catch {
      res.writeHead(404).end();
    }
  });
  return new Promise(resolve => server.listen(0, '127.0.0.1', () => resolve(server)));
}

async function verifyPages(browser, origin) {
  const paths = {
    'pt-PT': ['index.html', 'suporte.html', 'privacidade.html', 'termos.html', 'licencas.html', 'eliminar-conta.html'],
    en: ['index.html', 'support.html', 'privacy.html', 'terms.html', 'licenses.html', 'delete-account.html']
  };
  const page = await browser.newPage();
  const errors = [];
  const failures = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('response', response => {
    if (!response.ok()) failures.push(response.status() + ' ' + response.url());
  });
  await page.setViewportSize({ width: 320, height: 720 });
  for (const [locale, files] of Object.entries(paths)) {
    for (const [index, file] of files.entries()) {
      await page.goto(origin + '/' + locale + '/' + file);
      assert.equal(await page.locator('html').getAttribute('lang'), locale);
      assert.equal(await page.locator('main h1').count(), 1);
      assert.equal(await page.locator('nav [aria-current=page]').count(), 1);
      await page.evaluate(() => document.fonts.ready);
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), 'Overflow at 320px: ' + file);
      const other = locale === 'pt-PT' ? 'en' : 'pt-PT';
      await page.locator('a.language').click();
      assert.equal(await page.locator('html').getAttribute('lang'), other);
      assert(page.url().endsWith('/' + other + '/' + paths[other][index]));
    }
  }
  await page.setViewportSize({ width: 390, height: 820 });
  await page.goto(origin + '/pt-PT/eliminar-conta.html');
  assert(await page.locator('#delete-form').isHidden());
  assert(await page.locator('#unavailable').isVisible());
  await page.keyboard.press('Tab');
  assert.equal(await page.evaluate(() => document.activeElement.getAttribute('href')), '#content');
  for (const file of ['data/catalogue.json.gz', 'data/photos.json', 'data/NOTICE.txt']) {
    assert((await page.request.get(origin + '/' + file)).ok());
  }
  assert.deepEqual(failures, []);
  assert.deepEqual(errors, []);
  await page.close();
}

async function verifyDeletion(browser, origin) {
  const page = await browser.newPage({ viewport: { width: 390, height: 840 } });
  let scenario = 'credentials';
  const calls = [];
  await page.route(backend + '/**', async route => {
    const responseHeaders = { 'access-control-allow-origin': origin, 'access-control-allow-methods': 'POST, OPTIONS', 'access-control-allow-headers': 'authorization, apikey, content-type' };
    const request = route.request();
    if (request.method() === 'OPTIONS') {
      await route.fulfill({ status: 204, headers: responseHeaders });
      return;
    }
    const api = new URL(request.url());
    calls.push(api.pathname);
    if (api.pathname === '/auth/v1/token') {
      assert.equal(api.searchParams.get('grant_type'), 'password');
      assert.deepEqual(request.postDataJSON(), { email: 'account@example.invalid', password: 'sample-password' });
      await route.fulfill({
        status: scenario === 'credentials' ? 400 : 200,
        headers: responseHeaders,
        json: scenario === 'credentials' ? { code: 'invalid_credentials' } : { access_token: 'test-token' }
      });
      return;
    }
    assert.equal(request.headers().authorization, 'Bearer test-token');
    if (api.pathname === '/auth/v1/logout') {
      assert.equal(api.searchParams.get('scope'), 'local');
      await route.fulfill({ status: 204, headers: responseHeaders });
      return;
    }
    assert.equal(api.pathname, '/functions/v1/delete-account');
    assert.deepEqual(request.postDataJSON(), { confirmation: 'delete' });
    await route.fulfill({
      status: scenario === 'success' ? 200 : 503,
      headers: responseHeaders,
      json: scenario === 'success' ? { deleted: true } : { code: 'temporarily_unavailable' }
    });
  });
  const locale = [
    ['en/delete-account.html', 'We couldn’t sign you in', 'We couldn’t confirm deletion', 'Your account and associated data were deleted'],
    ['pt-PT/eliminar-conta.html', 'Não foi possível iniciar sessão', 'Não foi possível confirmar a eliminação', 'A tua conta e os dados associados foram eliminados']
  ];
  for (const [file, invalid, retry, success] of locale) {
    await page.goto(origin + '/candidate/' + file);
    await page.locator('#delete-form').waitFor();
    assert(await page.locator('#unavailable').isHidden());
    assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
    const fill = async () => {
      await page.locator('#email').fill('account@example.invalid');
      await page.locator('#password').fill('sample-password');
    };
    const verify = async (test, expected) => {
      scenario = test;
      await page.locator('button[type=submit]').click();
      await page.waitForFunction(text => document.querySelector('#request-status').textContent.includes(text), expected);
      assert.equal(await page.locator('#password').inputValue(), '');
    };
    calls.length = 0;
    await fill();
    await page.locator('button[type=submit]').click();
    assert.deepEqual(calls, []);
    await page.locator('#confirm').check();
    await verify('credentials', invalid);
    assert.deepEqual(calls, ['/auth/v1/token']);
    await fill();
    await verify('retry', retry);
    assert.deepEqual(calls.slice(1), ['/auth/v1/token', '/functions/v1/delete-account', '/auth/v1/logout']);
    await fill();
    await verify('success', success);
    assert(await page.locator('#delete-form').isHidden());
    assert.deepEqual(calls.slice(4), ['/auth/v1/token', '/functions/v1/delete-account']);
    assert(await page.evaluate(() => !localStorage.length && !sessionStorage.length && !document.cookie));
  }
  await page.close();
}

async function main() {
  await verifyMetadata();
  const tempRoot = await fs.realpath(os.tmpdir());
  const temp = await fs.mkdtemp(path.join(tempRoot, 'scent-cue-materials-'));
  let browser;
  let web;
  try {
    const config = path.join(temp, 'config.json');
    const candidate = path.join(temp, 'public');
    await fs.writeFile(config, JSON.stringify({
      mode: 'production',
      controllerName: 'Validation only',
      controllerAddress: 'Validation only',
      supportEmail: 'support@example.invalid',
      effectiveDate: '2000-01-01',
      backendOrigin: backend,
      publishableKey: 'sb_publishable_test',
      'pt-PT': { providers: 'Validação', retention: 'Validação' },
      en: { providers: 'Validation only', retention: 'Validation only' }
    }));
    execFileSync(python, [path.join(__dirname, 'build_public.py'), '--config', config, '--output', candidate]);
    web = await listen(candidate);
    const origin = 'http://127.0.0.1:' + web.address().port;
    browser = await chromium.launch({ channel: 'chrome' });
    await verifyPages(browser, origin);
    await verifyDeletion(browser, origin);
    console.log('Verified both store listings, 4 PNGs, catalogue/credits parity, 12 routes and deletion form states in PT and EN.');
  } finally {
    if (browser) await browser.close();
    if (web) await new Promise(resolve => web.close(resolve));
    const resolved = await fs.realpath(temp);
    assert.equal(path.dirname(resolved), tempRoot);
    assert(path.basename(resolved).startsWith('scent-cue-materials-'));
    await fs.rm(resolved, { recursive: true, force: true });
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
