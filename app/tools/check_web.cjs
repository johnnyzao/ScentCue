// Exercise a local Flutter Web release, without a real account or data.
const { chromium } = require(process.env.SCENT_CUE_PLAYWRIGHT || 'playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const origin = 'http://127.0.0.1:8795/';
const output = path.resolve(__dirname, '../../docs/release/web-review');

async function review(browser, en) {
  const page = await browser.newPage({
    viewport: en ? {width:412,height:915} : {width:430,height:980},
    locale: en ? 'en-GB' : 'pt-PT',
    colorScheme: en ? 'dark' : 'light',
    acceptDownloads: true,
  });
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.setDefaultTimeout(12000);
  const t = (pt, eng) => en ? eng : pt;
  const wait = ms => page.waitForTimeout(ms);
  const press = async (label,role='button',duration=550) => {
    const target = page.getByRole(role,{name:label,exact:typeof label==='string'}).first();
    await target.click({force:true});
    await wait(duration);
  };
  async function capture(file) {
    if (!process.argv.includes('--capture')) return;
    await fs.mkdir(output,{recursive:true});
    await page.mouse.move(2,2);
    await wait(600);
    await page.screenshot({path:path.join(output,file+'.png')});
  }
  async function activate() {
    await page.locator('flt-semantics-placeholder').evaluate(el=>el.click());
    await wait(350);
  }
  try {
    // Exercise delayed catalogue loading while the empty state is usable.
    await page.route('**/*catalogue*.json*',async route=>{
      await wait(1200);
      await route.continue();
    });
    const start = Date.now();
    await page.goto(origin);
    await page.waitForSelector('flutter-view');
    await activate();
    const add = t('Adicionar o primeiro perfume','Add your first fragrance');
    await page.getByRole('button',{name:add}).waitFor();
    console.log(t('PT','EN'), 'first action (ms)',Date.now()-start);
    await wait(1400);
    const cover = process.argv.includes('--cover');
    await page.getByRole('button',{name:/Chanel .* Coco Mademoiselle/}).waitFor();
    await wait(1150);
    await capture(t('pt-PT-inicio','en-start'));
    if(cover){
      await press(/Chanel .* Coco Mademoiselle/,'button',1700);
      await press(t('Guardar perfume','Save fragrance'));
    } else {
      await press(add);
      await press(/Aventus Creed/);
    }
    await press(t('Amostra','Sample'),'checkbox',200);
    for(const [label,value] of [
      ['Volume (ml)',t('1,75','1.75')],
      [t('Preço pago (€)','Price paid (€)'),t('7,99','7.99')],
      [t('Impressão privada','Private notes'),cover ? t('Laranja e rosa','Orange and rose') : t('Notas de ananás','Fresh pineapple')],
    ]){
      await press(label,'textbox',220);
      await page.keyboard.type(value);
      await wait(150);
    }
    await press(t('Guardar em Coleção','Save to collection'),'button',1950);
    await page.context().setOffline(true);
    await press(t('Usei hoje','Wore today'));
    await press(t('Diário','Diary'));
    const count = t('1 uso registado','1 wear logged');
    assert((await page.locator('body').ariaSnapshot()).includes(count));
    await page.context().setOffline(false);
    await page.reload();
    await page.waitForSelector('flutter-view');
    await wait(2100);
    await activate();
    await capture(t('pt-PT-hoje','en-today'));
    await press(t('Diário','Diary'));
    assert((await page.locator('body').ariaSnapshot()).includes(count));
    await capture(t('pt-PT-diario','en-diary'));
    if(!en){
      await press('Voltar');
      // Leave the back button before the settings tooltip appears under the pointer.
      await page.mouse.move(2, 2);
      await press('Definições');
      const download = page.waitForEvent('download');
      await press('Guardar cópia JSON');
      const file = await download;
      const buffer = await fs.readFile(await file.path());
      await file.delete();
      const doc = JSON.parse(buffer);
      assert.equal(doc.schema,2);
      assert.equal(doc.entries.length,1);
      const sample = doc.entries[0];
      assert.equal(sample.catalogId,cover?'openfume-chanel-coco-mademoiselle':'aventus');
      assert.equal(sample.volume,1.75);
      assert.equal(sample.priceCents,799);
      assert.equal(Object.keys(sample.wears).length,1);
      await press('Apagar coleção local');
      await press('Confirmar');
      const picker = page.waitForEvent('filechooser');
      await press('Restaurar cópia JSON');
      await (await picker).setFiles({name:'Scent-Cue.json',mimeType:'application/json',buffer});
      await press('Confirmar');
      await press('Voltar');
      await press('Diário');
      assert((await page.locator('body').ariaSnapshot()).includes(count));
    }
    assert.deepEqual(errors,[]);
    console.log(t('PT · restauro JSON e diário','EN · offline wear and reload'),'OK');
  } finally {
    await page.context().close();
  }
}

(async()=>{
  const browser = await chromium.launch({channel:'chrome',headless:true});
  try {for(const en of [false,true]) await review(browser,en);}
  finally {await browser.close();}
})().catch(error=>{console.error(error);process.exitCode=1;});
