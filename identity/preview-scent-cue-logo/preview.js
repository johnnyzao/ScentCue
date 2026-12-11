"use strict";

const svg = body => '<svg viewBox="0 0 64 64" aria-hidden="true" focusable="false">'+body+"</svg>";
const main = "var(--symbol-main)", second = "var(--symbol-secondary)", ground = "var(--symbol-cut)";

const concepts = [
  {
    id:"vidro", num:"01", short:"Vidro", title:"C no vidro", theme:"Letra no frasco",
    description:"O C de Cue é recortado no vidro de um frasco de ombros chanfrados, com tampa curta e gargalo visível.",
    tradeoff:"A silhueta diz «perfume» sem precisar do nome. Em tamanho pequeno, o C passa a ser um detalhe, não um requisito para reconhecer o frasco.",
    draw:() => svg(`
      <path d="M25 5h14a2 2 0 0 1 2 2v8H23V7a2 2 0 0 1 2-2Z" fill="${second}"/>
      <path d="M27 17h10v5h-10z" fill="${main}"/>
      <path fill="${main}" fill-rule="evenodd" d="M20 21h24l10 9v23a5 5 0 0 1-5 5H15a5 5 0 0 1-5-5V30Zm22 12-3.1 3.1a8.5 8.5 0 0 0-5.8-2.2c-4.8 0-8.1 3.2-8.1 7.3 0 4.3 3.5 7.5 8.1 7.5 2.5 0 4.7-1 6.2-2.5l3 2.9a13.6 13.6 0 0 1-9.2 3.4c-7.4 0-12.9-4.7-12.9-11.3 0-6.5 5.5-11.2 12.9-11.2 3.6 0 6.4 1.3 8.9 3Z"/>
      <path d="M16 55h32" stroke="${second}" stroke-width="1.2" opacity=".8"/>
    `)
  },
  {
    id:"spray", num:"02", short:"Spray", title:"Primeiro spray", theme:"Atomizador exposto",
    description:"O frasco aparece destapado. O bico e dois traços de pulverização mostram o gesto de usar perfume.",
    tradeoff:"É a opção que mais depressa se distingue de um frasco de bebidas. O desenho em contorno é mais leve, por isso o teste de um só tom é o mais exigente.",
    draw:() => svg(`
      <path d="M26 8h12a2 2 0 0 1 2 2v9H23v-8a3 3 0 0 1 3-3Z" fill="${main}"/>
      <circle cx="35.1" cy="12.8" r="1.6" fill="${ground}"/>
      <path d="M26 21h11v4H26ZM18 26h25a6 6 0 0 1 6 6v20a6 6 0 0 1-6 6H18a6 6 0 0 1-6-6V32a6 6 0 0 1 6-6Z" fill="none" stroke="${main}" stroke-width="3.6" stroke-linejoin="round"/>
      <path d="M43 10 54 5m-10 10 15 1" stroke="${second}" stroke-width="2.8" stroke-linecap="round"/>
      <path d="M24 43h13" stroke="${second}" stroke-width="2.5" stroke-linecap="round"/>
    `)
  },
  {
    id:"facetas", num:"03", short:"Facetas", title:"Vidro lapidado", theme:"A luz no frasco",
    description:"Um frasco baixo e facetado de base espessa. A face lateral ganha contraste como vidro a apanhar luz, sem acrescentar brilhos.",
    tradeoff:"É a leitura mais material da paleta Aço e ardósia. Funciona bem em cheio, mas depende da tampa para não parecer apenas uma pedra lapidada.",
    draw:mono => svg(`
      <path d="M22 6h20l3 5v8H19v-8Z" fill="${second}"/>
      <path d="M27 19h10v5H27Z" fill="${main}"/>
      <path d="M19 23h26l10 11-5 17-10 8H24l-10-8-5-17Z" fill="${main}"/>
      <path d="m45 23 10 11-5 17-10 8 4-15-6-12Z" fill="${mono?ground:second}" opacity="${mono?".77":".85"}"/>
      <path d="m10 34 14 9 3 12" fill="none" stroke="${mono?ground:second}" stroke-width="1.7" opacity=".8"/>
    `)
  },
  {
    id:"pera", num:"04", short:"Pera", title:"Pera de pulverização", theme:"A perfumaria clássica",
    description:"Um frasco redondo com atomizador de pera, ligado por um tubo curto. A assimetria vem da ferramenta, sem ornamentos florais.",
    tradeoff:"É a proposta mais reconhecível como objeto de perfumaria clássica. Encaixa se quisermos um lado mais intemporal do que tecnológico.",
    draw:() => svg(`
      <path d="M19 10h14a2 2 0 0 1 2 2v6H17v-6a2 2 0 0 1 2-2Z" fill="${main}"/>
      <path d="M21 18h10v7H21Z" fill="${main}"/>
      <path d="M26 24c12 0 19 7.5 19 18.5 0 6.3-3.1 11.6-8 15H15C10.1 54.1 7 48.8 7 42.5 7 31.5 14 24 26 24Z" fill="${main}"/>
      <path d="M35 14c7 0 9 3 11 7l2 3" fill="none" stroke="${second}" stroke-width="3" stroke-linecap="round"/>
      <ellipse cx="52" cy="32" rx="6.8" ry="10.2" transform="rotate(-32 52 32)" fill="${second}"/>
      <path d="M18 45h16" stroke="${ground}" stroke-width="2.3" stroke-linecap="round"/>
    `)
  },
  {
    id:"rotulo", num:"05", short:"Rótulo", title:"Rótulo SC", theme:"Monograma no frasco",
    description:"As iniciais S e C ocupam o lugar do rótulo num frasco clássico. O contorno do vidro e a tampa mantêm a ligação à perfumaria.",
    tradeoff:"É a opção mais próxima de um selo de marca. A partir de 24 px, as iniciais acrescentam assinatura. A 16 px, conta sobretudo a silhueta.",
    draw:() => svg(`
      <path d="M22 6h20v10H22Z" fill="${second}"/>
      <path d="M27 17h10v5H27Z" fill="${main}"/>
      <path d="M17 23h30a6 6 0 0 1 6 6v23a6 6 0 0 1-6 6H17a6 6 0 0 1-6-6V29a6 6 0 0 1 6-6Z" fill="none" stroke="${main}" stroke-width="3.2"/>
      <path d="M19 29h26v23H19Z" fill="${main}"/>
      <g fill="${ground}" font-family="Newsreader, Georgia, serif" font-weight="650" font-size="18" style="font-variation-settings:'opsz' 12,'wght' 650">
        <text x="21" y="46.2">S</text><text x="31.2" y="46.2">C</text>
      </g>
    `)
  }
];

const originalFacet = concepts.find(item => item.id==="facetas");
const facets = {
  original: {...originalFacet, num:"03A",theme:"Desenho original"},
  curva: {
    num:"03B", theme:"Curva de vidro",
    description:"O vidro mantém os ombros facetados, mas ganha uma curva larga de luz. A curva acompanha o corpo do frasco em vez de desenhar uma letra.",
    tradeoff:"O corte continua aberto em uma só tinta. A tampa e o gargalo seguram a leitura de perfume mesmo quando o reflexo se simplifica a 16 px.",
    draw:mono => svg(`
      <path d="M23 7h18l3 4v7H20v-7Z" fill="${second}"/>
      <path d="M27 18h10v6H27Z" fill="${main}"/>
      <path fill="${main}" fill-rule="evenodd" d="M21 23h21l11 9-4 16q-2 5-10 10H24q-8-4-10-10L10 32Zm-3.1 8.6c1.6 9.2 7.5 17 18.9 21.7-5.3.8-12-1.6-16.2-6.1-3.7-3.9-5.4-8.5-5.5-13Z"/>
      ${mono?"":`<path d="m42 23 11 9-4 16q-2 5-10 10l5.2-13-3.4-11Z" fill="${second}" opacity=".79"/>`}
    `)
  },
  bisel: {
    num:"03C", theme:"Bisel de aço",
    description:"A base é mais baixa e a face frontal mais ampla. Um só bisel oblíquo recorta a lateral e dá espessura ao vidro.",
    tradeoff:"É o desenho mais sóbrio da série. Faz lembrar um frasco pesado e perde menos pormenor que o original em escalas pequenas.",
    draw:mono => svg(`
      <path d="M21 9h22l2 3v6H19v-6Z" fill="${second}"/>
      <path d="M25 18h14v6H25Z" fill="${main}"/>
      <path d="M19 23h25l11 9v17l-9 8H18L9 49V32Z" fill="${main}"/>
      <path d="M44 23l11 9v17l-9 8h-8l7-10 1.7-12Z" fill="${mono?ground:second}" opacity="${mono?"1":".83"}"/>
      ${mono?"":`<path d="M12 34v13l7 6" fill="none" stroke="${second}" stroke-width="1.8" opacity=".8"/>`}
    `)
  },
  spray: {
    num:"03D", theme:"Facetas em spray",
    description:"A tampa dá lugar ao atomizador e a duas marcas curtas de pulverização. O corpo mantém a geometria de vidro lapidado.",
    tradeoff:"É o que diz «perfume» mais depressa. O gesto fica legível sem estrelas nem linhas decorativas a competir com o frasco.",
    draw:mono => svg(`
      <path d="M19 10h13a2 2 0 0 1 2 2v9H17v-8a3 3 0 0 1 2-3Z" fill="${main}"/>
      <path d="M23 21h7v5h-7z" fill="${main}"/>
      <circle cx="30" cy="14.3" r="1.7" fill="${ground}"/>
      <path d="M38 12 53 6m-15 11 18 2" stroke="${second}" stroke-width="2.8" stroke-linecap="round"/>
      <path d="M17 25h23l11 11-5 15-9 7H22l-9-7-5-15Z" fill="${main}"/>
      <path d="m40 25 11 11-5 15-9 7 3.2-13-3.7-9Z" fill="${mono?ground:second}" opacity="${mono?".84":".82"}"/>
    `)
  }
};

const root = document.documentElement;
const choices = document.querySelector("#choices");
const marks = [...document.querySelectorAll("[data-mark]")];
const colorButtons = [...document.querySelectorAll("[data-color]")];
const inkButtons = [...document.querySelectorAll("[data-ink-mode]")];
const facetControls = document.querySelector("#facet-controls");
const facetButtons = [...document.querySelectorAll("[data-facet]")];
let active = originalFacet;
let activeFacet = "curva";

for (const item of concepts) {
  const b = document.createElement("button");
  b.type="button";
  b.className="choice";
  b.dataset.concept=item.id;
  b.setAttribute("aria-label",item.title);
  b.innerHTML=`<span class="mark"></span><span class="num">${item.num}</span><span class="label">${item.short}</span>`;
  choices.append(b);
}
const selectors = [...choices.querySelectorAll("button")];

function render() {
  const mono = root.dataset.ink==="mono";
  const isFacet = active===originalFacet;
  const shown = isFacet ? facets[activeFacet] : active;
  facetControls.hidden = !isFacet;
  for (const b of facetButtons) b.setAttribute("aria-pressed",String(b.dataset.facet===activeFacet));
  for (const [i, b] of selectors.entries()) {
    b.setAttribute("aria-pressed",String(concepts[i]===active));
    b.querySelector(".mark").innerHTML=(concepts[i]===originalFacet?facets[activeFacet]:concepts[i]).draw(mono);
  }
  const markup=shown.draw(mono);
  for (const node of marks) node.innerHTML=markup;
  document.querySelector("#route").textContent=shown.num+" / "+shown.theme+(isFacet && activeFacet==="curva" && !mono ? " · Aprovada" : "");
  document.querySelector("#concept").textContent=active.title;
  document.querySelector("#description").textContent=shown.description;
  document.querySelector("#tradeoff").textContent=shown.tradeoff;
}

function choose(id) {
  const isFacetLink=id.startsWith("facetas-");
  const next=concepts.find(item=>item.id===(isFacetLink?"facetas":id));
  if (!next) return;
  if(isFacetLink) {
    const variant=id.slice("facetas-".length);
    if(Object.hasOwn(facets,variant)) activeFacet=variant;
  }
  active=next;
  render();
}

selectors.forEach(button => button.addEventListener("click",() => {
  const id=button.dataset.concept;
  choose(id);
  history.replaceState(null,"","#"+(id==="facetas"?"facetas-"+activeFacet:id));
}));
facetButtons.forEach(button => button.addEventListener("click",() => {
  const variant=button.dataset.facet;
  choose("facetas-"+variant);
  history.replaceState(null,"","#facetas-"+variant);
}));
window.addEventListener("hashchange",() => choose(location.hash.slice(1)));
colorButtons.forEach(button => button.addEventListener("click",() => {
  const light=button.dataset.color==="light";
  root.dataset.theme=light?"light":"dark";
  document.querySelector('meta[name="theme-color"]').content=light?"#f0f2f1":"#1c2328";
  colorButtons.forEach(b => b.setAttribute("aria-pressed",String(b===button)));
}));
inkButtons.forEach(button => button.addEventListener("click",() => {
  root.dataset.ink=button.dataset.inkMode;
  inkButtons.forEach(b => b.setAttribute("aria-pressed",String(b===button)));
  render();
}));

render();
choose(location.hash.slice(1));
