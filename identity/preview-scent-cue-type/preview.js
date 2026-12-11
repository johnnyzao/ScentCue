"use strict";

const types = {
  news: {
    name: "Newsreader", specimen: "Medium 500",
    detail: "Curvas abertas e contraste moderado. Dá ao nome um tom editorial sem o tornar demasiado delicado no tamanho de cabeçalho.",
    url: "https://productiontype.com/font/newsreader/newsreader-display"
  },
  source: {
    name: "Source Serif 4", specimen: "Semibold 600",
    detail: "A mais firme das opções abertas. O peso das letras dá autoridade ao cabeçalho, com menos delicadeza de rótulo.",
    url: "https://github.com/adobe-fonts/source-serif"
  },
  instrument: {
    name: "Instrument Serif", specimen: "Regular 400",
    detail: "A silhueta estreita perto de uma etiqueta de perfume. Compara os traços finos no logótipo grande e no cabeçalho mais pequeno.",
    url: "https://github.com/Instrument/instrument-serif"
  },
  fraunces: {
    name: "Fraunces", specimen: "Medium 500",
    detail: "A fonte atual da app, aqui como referência. Tem mais volume e um desenho mais expressivo nos remates.",
    url: "../../identity/index.html#tipografia"
  },
  tiempos: {
    name: "Tiempos Headline", specimen: "Ficheiro local",
    detail: "Compara a firmeza de Tiempos no cabeçalho e o equilíbrio dos remates no logótipo maior.",
    url: "https://klim.co.nz/fonts/tiempos-headline/", family: "Imported Tiempos", index: "05"
  },
  canela: {
    name: "Canela", specimen: "Ficheiro local",
    detail: "Compara as terminações alargadas de Canela no logótipo e verifica quanta personalidade mantêm à escala de cabeçalho.",
    url: "https://commercialtype.com/catalog/canela/regular", family: "Imported Canela", index: "06"
  }
};

const root = document.documentElement;
const grid = document.querySelector("#type-grid");
const detail = document.querySelector("#type-detail");
const source = document.querySelector("#type-source");
const result = document.querySelector("#file-result");
const buttons = selector => [...document.querySelectorAll(selector)];
const available = new Set(["news","source","instrument","fraunces"]);
const imported = new Map();
let active = "news", wordmark = "Scent Cue";

function select(id) {
  if (!available.has(id)) return;
  root.classList.remove("type-"+active);
  active = id;
  root.classList.add("type-"+active);
  buttons("[data-type]").forEach(b => b.setAttribute("aria-pressed",String(b.dataset.type===id)));
  const {name,specimen,detail: copy,url} = types[id];
  const emphasis = document.createElement("strong");
  emphasis.textContent = name+" · "+specimen+".";
  detail.replaceChildren(emphasis," "+copy);
  source.href = url;
}

function switchCase(lower) {
  wordmark=lower?"scent cue":"Scent Cue";
  buttons("[data-wordmark]").forEach(node => node.textContent=wordmark);
  buttons("[data-case]").forEach(b => b.setAttribute("aria-pressed",String((b.dataset.case==="lower")===lower)));
}

grid.addEventListener("click",event => {
  const button = event.target.closest("[data-type]");
  if (!button) return;
  select(button.dataset.type);
  history.replaceState(null,"","#"+active);
});
window.addEventListener("hashchange",() => select(location.hash.slice(1)));
buttons("[data-case]").forEach(b => b.addEventListener("click",() => switchCase(b.dataset.case==="lower")));
buttons("[data-color]").forEach(b => b.addEventListener("click",() => {
  const theme = b.dataset.color;
  root.dataset.theme = theme;
  document.querySelector('meta[name="theme-color"]').content=theme==="light"?"#f0f2f1":"#1c2328";
  buttons("[data-color]").forEach(other => other.setAttribute("aria-pressed",String(other===b)));
}));

function addSpecimen(id) {
  if (available.has(id)) return;
  const {name,index} = types[id];
  const b = document.createElement("button");
  b.type="button";
  b.className="specimen type-"+id;
  b.dataset.type=id;
  b.setAttribute("aria-pressed","false");
  const items = [["spec-index",index],["spec-name",name],["sample",wordmark],["spec-role","Ficheiro local"]];
  for (const [className,copy] of items) {
    const span = document.createElement("span");
    span.className=className;
    span.textContent=copy;
    if(className==="sample") span.dataset.wordmark="";
    b.append(span);
  }
  grid.append(b);
  available.add(id);
}

buttons("[data-import]").forEach(input => input.addEventListener("change",async () => {
  const file = input.files[0];
  if (!file) return;
  const id = input.dataset.import;
  const {family,name} = types[id];
  const marker = Symbol(id);
  input.pendingLoad=marker;
  result.textContent="A ler o ficheiro local…";
  try {
    const loaded = await new FontFace(family,await file.arrayBuffer()).load();
    if (input.pendingLoad!==marker) return;
    if (imported.has(id)) document.fonts.delete(imported.get(id));
    document.fonts.add(loaded);
    imported.set(id,loaded);
    addSpecimen(id);
    select(id);
    result.textContent=name+" está no comparador. O ficheiro foi usado apenas nesta página.";
    grid.querySelector('[data-type="'+id+'"]').focus({preventScroll:true});
  } catch {
    if (input.pendingLoad!==marker) return;
    result.textContent="O browser não conseguiu ler este ficheiro de fonte. Experimenta WOFF2, WOFF, TTF ou OTF.";
  } finally {
    if(input.pendingLoad===marker) input.value="";
  }
}));

const linked = location.hash.slice(1);
select(available.has(linked)?linked:"news");
