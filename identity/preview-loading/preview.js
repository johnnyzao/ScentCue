"use strict";

const studies = [
  {
    slug: "vidro", name: "Vidro em corte", category: "01 / Luz rasante",
    lead: "Uma luz estreita lê o vidro antes de mostrar o frasco inteiro.",
    enter: "A faixa atravessa primeiro o corpo. Só depois a luz desenha o contorno.",
    wait: "O contorno fica visível. Um reflexo curto mexe-se no interior do vidro.",
    exit: "O reflexo apaga-se enquanto a coleção aparece na montra."
  },
  {
    slug: "prateleira", name: "Pouso na prateleira", category: "02 / Continuidade",
    lead: "O frasco encontra uma superfície que já pertence ao ecrã da coleção.",
    enter: "Uma aresta cresce a partir do centro. O frasco baixa e assenta nela.",
    wait: "O frasco fica em repouso. A aresta passa a plano, sem repetir o pouso.",
    exit: "A superfície mantém a altura. Terre desliza para o seu lugar e Armaf aparece ao lado."
  },
  {
    slug: "mouillette", name: "Prova em papel", category: "03 / Capilaridade",
    lead: "Uma gota toca na mouillette e a mancha torna a composição visível.",
    enter: "A tira entra inclinada. A gota toca-lhe e espalha-se pelas fibras.",
    wait: "Toranja, sílex e cedro ficam legíveis. Só a margem húmida respira.",
    exit: "A tira deita-se sobre a aresta enquanto a montra se revela."
  },
  {
    slug: "reflexos", name: "Reflexos em registo", category: "04 / Alinhamento óptico",
    lead: "Três reflexos desencontrados encontram a mesma posição e formam o frasco.",
    enter: "A tampa encaixa na vertical. Os lados do vidro aproximam-se na horizontal.",
    wait: "A forma fica suspensa. As linhas de registo perdem intensidade.",
    exit: "As guias desaparecem quando os frascos reais ocupam a montra."
  },
  {
    slug: "acorde", name: "Um só acorde", category: "05 / Convergência",
    lead: "Saída, coração e fundo formam um sinal temporário, sem fixar um logótipo.",
    enter: "Três traços chegam em sequência e convergem num só sinal.",
    wait: "O sinal mantém a forma. As linhas cedem ligeiramente sem se separar.",
    exit: "Os traços abrem na horizontal e prolongam a aresta da prateleira."
  }
];

const $ = selector => document.querySelector(selector);
const $$ = selector => [...document.querySelectorAll(selector)];
const stage = $("#stage");
const bottle = "../../app/assets/bottles/terre_0.png";
const armaf = "../../app/assets/bottles/armaf_0.png";
const outline = "M73 105Q75 96 113 92L129 90V52Q130 40 170 40Q210 39 210 52V88L236 87Q261 88 267 101L266 369Q264 387 248 389L95 393Q74 390 73 369Z";
const terre = '<image href="' + bottle + '" width="340" height="400"/>';

stage.innerHTML = `
  <defs>
    <radialGradient id="wall" cx=".28" cy=".2" r=".91">
      <stop stop-color="var(--shelf)" stop-opacity=".85"/><stop offset="1" stop-color="var(--stage)"/>
    </radialGradient>
    <linearGradient id="floor" x2="0" y2="1">
      <stop stop-color="var(--stage)"/><stop offset="1" stop-color="var(--shelf)"/>
    </linearGradient>
    <linearGradient id="beam-paint">
      <stop stop-color="var(--light)" stop-opacity="0"/><stop offset=".43" stop-color="var(--light)" stop-opacity=".35"/>
      <stop offset=".54" stop-color="var(--light)" stop-opacity=".94"/><stop offset="1" stop-color="var(--light)" stop-opacity="0"/>
    </linearGradient>
    <linearGradient id="stain-paint">
      <stop stop-color="var(--accent)" stop-opacity=".84"/><stop offset="1" stop-color="var(--shelf)" stop-opacity=".45"/>
    </linearGradient>
    <filter id="long-shadow" x="-.4" y="-2" width="1.8" height="5"><feGaussianBlur stdDeviation="3"/></filter>
    <clipPath id="bottle-shape"><path d="${outline}"/></clipPath>
    <clipPath id="scan-clip"><path id="scan-reveal"/></clipPath>
    <clipPath id="cap-clip"><rect width="340" height="96"/></clipPath>
    <clipPath id="left-clip"><rect y="96" width="172" height="304"/></clipPath>
    <clipPath id="right-clip"><rect x="172" y="96" width="168" height="304"/></clipPath>
    <path id="paper-shape" d="M-112 -15 Q-119 -15 -122 -10V10Q-119 15 -112 15L99 20Q112 20 120 17V-17Q111 -20 99 -20Z"/>
    <clipPath id="paper-clip"><use href="#paper-shape"/></clipPath>
  </defs>
  <rect id="base" width="352" height="232" fill="url(#wall)"/>
  <path id="frame-marks" d="M15 27V15h12m298 0h12v12m0 178v12h-12m-298 0H15v-12" class="guide" opacity=".3"/>
  <g id="final-slab">
    <path d="M0 196H352V215H0Z" fill="url(#floor)"/>
    <path d="M0 215H352V232H0Z" fill="var(--shelf)"/>
    <path d="M0 215.5H352" stroke="var(--accent)" opacity=".55"/>
  </g>
  <g id="final-terre">
    <ellipse cx="264" cy="201" rx="43" ry="3" fill="#121d23" opacity=".39" filter="url(#long-shadow)"/>
    <image href="${bottle}" x="189" y="26" width="150" height="176.47"/>
  </g>

  <g id="scene-0">
    <path d="M67 115H48m237 0h19M176 14V8m0 207v6" class="guide" opacity=".39"/>
    <g id="scan-object" transform="translate(101 19) scale(.441176)">
      <path d="${outline}" fill="var(--canvas)" opacity=".36"/>
      <g clip-path="url(#scan-clip)" class="glass" id="scan-glass">${terre}</g>
      <g clip-path="url(#bottle-shape)">
        <path id="scan-beam" d="M-38 39H38L-49 393H-125Z" fill="url(#beam-paint)"/>
        <path id="scan-echo" d="M0 94h19l-66 299h-19z" fill="url(#beam-paint)"/>
      </g>
      <path id="scan-outline" d="${outline}" class="guide" stroke-width="2.1" pathLength="1"/>
    </g>
  </g>

  <g id="scene-1">
    <path id="landing-datum" d="M176 31V194" class="guide" stroke-dasharray="2 6" opacity=".25"/>
    <rect id="slab-floor" y="196" height="19" fill="url(#floor)"/>
    <rect id="slab-face" y="215" height="17" fill="var(--shelf)"/>
    <path id="landing-line" stroke="var(--accent)" fill="none"/>
    <ellipse id="landing-shadow" cx="176" cy="201" rx="43" ry="3" fill="#121d23" filter="url(#long-shadow)"/>
    <image id="landing-bottle" href="${bottle}" x="-75" y="-176.47" width="150" height="176.47"/>
  </g>

  <g id="scene-2">
    <g id="paper">
      <use href="#paper-shape" fill="#14232a" opacity=".26" transform="translate(2 5)"/>
      <use href="#paper-shape" fill="var(--paper)" stroke="var(--light)" stroke-width=".7"/>
      <g clip-path="url(#paper-clip)">
        <path d="M-116 -8L116 -11M-116 -4L116 -3M-116 5L116 7M-116 10L116 11" fill="none" stroke="var(--paper-ink)" opacity=".12" stroke-dasharray="1 2.8"/>
        <path id="stain" d="M-8 1Q-9 -5 -3 -9T6 -12L12 -7Q22 -11 29 -6L40 -6Q50 -2 48 2Q49 8 38 8L24 12Q18 15 10 10Q4 14 -1 9Z" fill="url(#stain-paint)"/>
        <ellipse id="stain-pulse" cx="-87" cy="0" rx="6" ry="3" fill="none" stroke="var(--paper-ink)" opacity="0"/>
      </g>
      <path d="M-63 -10v20" stroke="var(--paper-ink)" opacity=".26" stroke-width=".8"/>
      <g fill="var(--paper-ink)" font-family="var(--sans)">
        <text x="-53" y="-3" font-size="7" letter-spacing="1.35" font-weight="850">COMPOSIÇÃO</text>
        <text x="-53" y="9" font-size="9" font-weight="850"><tspan id="note-0">Toranja</tspan><tspan id="note-1" x="-4">· Sílex</tspan><tspan id="note-2" x="35">· Cedro</tspan></text>
      </g>
      <text x="109" y="3" text-anchor="end" fill="var(--paper-ink)" opacity=".65" font-family="var(--sans)" font-size="7" font-weight="800">T.H.</text>
    </g>
    <g id="drop"><path d="M0 -9C-2 -4 -6 -1 -6 3a6 6 0 0 0 12 0C6 -1 2 -4 0 -9Z" fill="var(--accent)"/><path d="M-2 0q-2 2-1 4" fill="none" stroke="var(--light)" stroke-opacity=".75" stroke-linecap="round"/></g>
  </g>

  <g id="scene-3">
    <path id="reg-axis" d="M176 21v190m-68-99H244" class="guide" stroke-dasharray="3 5"/>
    <g id="reg-object" transform="translate(101 19) scale(.441176)">
      <path id="reg-outline" d="${outline}" fill="none" stroke="var(--accent)" stroke-width="1.5" stroke-dasharray="7 7"/>
      <g id="reg-cap" class="optical"><g clip-path="url(#cap-clip)">${terre}</g><path d="M134 53Q171 43 203 51" fill="none" stroke="var(--light)" stroke-width="3" opacity=".94"/></g>
      <g id="reg-left" class="optical"><g clip-path="url(#left-clip)">${terre}</g><path d="M81 157v188" stroke="var(--light)" stroke-width="3" opacity=".81"/></g>
      <g id="reg-right" class="optical"><g clip-path="url(#right-clip)">${terre}</g><path d="M259 146v192" stroke="var(--light)" stroke-width="3" opacity=".81"/></g>
    </g>
    <g id="reg-marks" class="guide"><path d="M140 47h-9m90 0h-9M101 134h-9m168 0h-9M176 192v9"/><circle cx="176" cy="112" r="3" opacity=".5"/></g>
  </g>

  <g id="scene-4">
    <g id="accord-labels" class="svg-label">
      <text x="44" y="77">SAÍDA</text><text x="44" y="118">CORAÇÃO</text><text x="44" y="159">FUNDO</text>
    </g>
    <g fill="none" stroke="var(--accent)" stroke-linecap="round">
      <path id="trace-0" stroke-width="1.25"/>
      <path id="trace-1" stroke-width="1.85"/>
      <path id="trace-2" stroke-width="2.45"/>
    </g>
    <g id="accord-datum" class="guide"><path d="M170 58h-9v9m62-9h9v9m0 103v9h-9m-62-9v-9h9" opacity=".58"/><path d="M176 50h40m-40 137h40" opacity=".27"/></g>
  </g>
  <g id="final-armaf">
    <ellipse cx="88" cy="201" rx="49" ry="3" fill="#121d23" opacity=".39" filter="url(#long-shadow)"/>
    <image href="${armaf}" x="13" y="26" width="150" height="176.47"/>
  </g>
`;

const ids = Object.fromEntries([...stage.querySelectorAll("[id]")].map(node => [node.id, node]));
const scenes = studies.map((_, i) => ids["scene-" + i]);
const caption = $("#captions"), total = $("#app-total"), phase = $("#phase"), seek = $("#seek");
const replay = $("#replay"), play = $("#play"), ready = $("#ready"), speed = $("#speed");
const captions = {enter:"Entrada", waiting:"Espera", exit:"Saída", complete:"Montra pronta"};
const enterEnd = 620, exitLength = 320;
const state = {index:0, delay:900, readyAt:900, time:720, playing:false, frame:0, last:0, rate:1, phase:""};

const clamp = (x, a=0, b=1) => Math.min(b, Math.max(a, x));
const step = (x, a, b) => clamp((x-a)/(b-a));
const mix = (a,b,t) => a+(b-a)*t;
const smooth = t => t*t*(3-2*t);
const out = t => 1-(1-t)**3;
const ease = (t,a,b) => smooth(step(t,a,b));
const op = (node,n) => node.setAttribute("opacity",clamp(n).toFixed(3));
const attr = (node,name,value) => node.setAttribute(name,value);
const tr = (node,x,y,extra="") => attr(node,"transform",`translate(${x.toFixed(2)} ${y.toFixed(2)}) ${extra}`);
const drawPath = (node,d) => attr(node,"d",d);
const end = () => state.readyAt+exitLength;
const seconds = ms => (ms/1000).toFixed(2).replace(".",",")+" s";

function glass(t,x) {
  const sweep = out(step(t,40,440));
  const contour = ease(t,260,605);
  const beamX = mix(52,392,sweep) + 37*x;
  const edge = beamX-9;
  drawPath(ids["scan-reveal"], `M0 88H${Math.max(0,edge)}L${Math.max(0,edge-63)} 400H0Z`);
  op(ids["scan-glass"], .04+.51*ease(t,45,485));
  tr(ids["scan-beam"],beamX,0);
  op(ids["scan-beam"], ease(t,27,105)*(1-ease(t,335,520))*.95);
  const drift = .5-.5*Math.cos(Math.max(0,t-490)/465);
  tr(ids["scan-echo"],143+91*drift,0);
  op(ids["scan-echo"],ease(t,430,700)*(.25+.35*drift));
  attr(ids["scan-outline"],"stroke-dasharray",`${contour} 2`);
  attr(ids["scan-outline"],"stroke-dashoffset",.85);
  op(ids["scan-outline"],contour*.89);
  tr(ids["scan-object"],mix(101,189,smooth(x)),mix(19,26,smooth(x)),"scale(.441176)");
  op(scenes[0],(1-out(x))*(.2+.8*ease(t,0,180)));
}

function land(t,x) {
  const edge = out(step(t,12,270));
  const depth = ease(t,290,740);
  const exit = smooth(x);
  const half = mix(123*edge,176,exit);
  const contact = 1-(1-step(t,65,475))**2.5;
  const ring = ease(t,465,500)*(1-ease(t,510,750));
  // The hero bottle and shadow survive the handoff. At x=1 they occupy the
  // exact position of the final Terre group rather than dissolving elsewhere.
  const cx = mix(176,264,exit);
  const cy = mix(mix(157,202.47,contact)-3*ring,202.47,exit);
  const floorWidth = 2*half;
  op(ids["landing-datum"],.22*(1-ease(t,180,405))*(1-exit));
  for (const id of ["slab-floor","slab-face"]) {
    attr(ids[id],"x",176-half); attr(ids[id],"width",floorWidth);
    op(ids[id],mix(depth*.94,1,exit));
  }
  drawPath(ids["landing-line"],`M${176-half} 215.5H${176+half}`);
  op(ids["landing-line"],mix(edge*.7+ring*.2,.55,exit));
  attr(ids["landing-shadow"],"cx",cx);
  op(ids["landing-shadow"],mix(.39*contact,.39,exit));
  tr(ids["landing-bottle"],cx,cy);
  op(ids["landing-bottle"],mix(ease(t,35,230),1,out(x)));
  op(scenes[1],1);
}

function blotter(t,x) {
  const pass = ease(t,10,205);
  const dropFall = step(t,90,330);
  const absorb = out(step(t,326,740));
  const exit = smooth(x);
  const sway = Math.sin(Math.max(0,t-605)/530);
  tr(ids.paper,mix(mix(119,176,pass),176,exit),mix(119,215,exit),
    `rotate(${mix(mix(-14,-8,pass),0,exit)}) scale(${mix(1,1.43,exit)} ${mix(1,.035,exit)})`);
  op(ids.paper,pass*(1-ease(x,.73,1)));
  tr(ids.drop,90,mix(48,131,dropFall**1.65),`scale(${mix(.83,1,dropFall)} ${mix(.8,1.2,dropFall)})`);
  op(ids.drop,ease(t,75,151)*(1-ease(t,312,348))*(1-exit));
  const stainX = mix(.06,3.54,absorb);
  tr(ids.stain,-87,0,`scale(${stainX} ${mix(.2,1.03,absorb)})`);
  op(ids.stain,absorb*.78);
  attr(ids["stain-pulse"],"rx",9+sway*3);
  op(ids["stain-pulse"],ease(t,455,690)*(.13+.09*sway));
  [440,500,565].forEach((start,i) => op(ids["note-"+i],ease(t,start,start+142)));
}

function registration(t,x) {
  const trace = ease(t,0,190);
  const cap = out(step(t,45,448));
  const left = out(step(t,132,520));
  const right = out(step(t,210,617));
  const exit = smooth(x);
  const still = .5+.5*Math.cos(Math.max(0,t-565)/460);
  tr(ids["reg-object"],mix(101,189,exit),mix(19,26,exit),"scale(.441176)");
  tr(ids["reg-cap"],0,mix(-42,0,mix(cap,1,out(x))));
  tr(ids["reg-left"],mix(-62,0,mix(left,1,out(x))),mix(7,0,mix(left,1,out(x))));
  tr(ids["reg-right"],mix(62,0,mix(right,1,out(x))),mix(-6,0,mix(right,1,out(x))));
  op(ids["reg-cap"],ease(t,24,138)*.96);
  op(ids["reg-left"],ease(t,110,239)*.88);
  op(ids["reg-right"],ease(t,161,290)*.90);
  op(ids["reg-axis"],trace*(.29+still*.19));
  op(ids["reg-marks"],trace*(.46+still*.32));
  op(ids["reg-outline"],trace*(1-.82*right)*.66);
  op(scenes[3],1-out(x));
}

function accord(t,x) {
  const drift = Math.sin(Math.max(0,t-575)/500);
  const exit = smooth(x);
  op(ids["accord-labels"],ease(t,0,100)*(1-ease(t,319,610))*(1-exit));
  op(ids["accord-datum"],ease(t,300,610)*(.71+.14*drift)*(1-exit));
  for (let i=0;i<3;i++) {
    const join = ease(t,95+i*67,475+i*57);
    const y = 74+41*i;
    const dy = (i-1)*11;
    const from = [105,y,156,y,210,y,270,y];
    const lock = [138,141+dy,166,141+dy,201,87+dy,233,87+dy];
    const floor = [0,215.5,112,215.5,240,215.5,352,215.5];
    const p = from.map((v,k) => mix(mix(v,lock[k]+(k%2&&k!==1&&k!==7?drift*1.6:0),join),floor[k],exit).toFixed(2));
    const node = ids["trace-"+i];
    drawPath(node,`M${p[0]} ${p[1]}C${p.slice(2).join(" ")}`);
    op(node,ease(t,i*65,125+i*65)*mix(1,.06,exit));
  }
}

const renderStudy = [glass,land,blotter,registration,accord];

function render() {
  const {time:t, readyAt, index} = state;
  const loaded = t>=readyAt;
  const finished = t>=end();
  const motionTime = Math.min(t,readyAt);
  const x = clamp((t-readyAt)/exitLength);
  const phaseKey = finished ? "complete" : loaded ? "exit" : t>=enterEnd ? "waiting" : "enter";
  const visibility = loaded ? .025+.975*ease(x,0,.92) : 0;
  const shared = index===1 && !finished;
  const opticalHandoff = (index===0 || index===3) && loaded && !finished;

  scenes.forEach((g,i) => {g.style.display = i===index && !finished ? "" : "none";});
  op(ids["final-slab"],shared ? 0 : visibility);
  op(ids["final-armaf"],visibility);
  op(ids["final-terre"],shared ? 0 : visibility);
  tr(ids["final-terre"],opticalHandoff ? mix(-88,0,smooth(x)) : 0,opticalHandoff ? mix(-7,0,smooth(x)) : 0);
  op(ids["frame-marks"],.3*(1-visibility));
  if (!finished) renderStudy[index](motionTime,x);
  caption.style.opacity = visibility;
  total.style.opacity = visibility;
  if (state.phase!==phaseKey) {
    state.phase=phaseKey;
    phase.dataset.phase=phaseKey;
    phase.lastElementChild.textContent=captions[phaseKey];
    $$("[data-jump]").forEach(b => b.setAttribute("aria-pressed",b.dataset.jump===phaseKey));
  }
  const busy = String(!loaded);
  if ($("#app-data").getAttribute("aria-busy")!==busy) {
    $("#app-data").setAttribute("aria-busy",busy);
    caption.setAttribute("aria-hidden",busy);
    total.setAttribute("aria-hidden",busy);
  }
  ready.disabled=loaded;
  seek.max=Math.round(end());
  seek.value=Math.round(t);
  seek.setAttribute("aria-valuetext",seconds(t)+" · "+captions[phaseKey]);
  $("#clock").textContent=seconds(t);
  const playLabel = state.playing && !finished ? "Pausa" : "Reproduzir";
  if (play.textContent!==playLabel) play.textContent=playLabel;
}

function stop() {
  cancelAnimationFrame(state.frame);
  state.playing=false;
}
function tick(now) {
  if (!state.playing) return;
  state.time=Math.min(end(),state.time+(now-state.last)*state.rate);
  state.last=now;
  if (state.time>=end()) stop();
  render();
  if (state.playing) state.frame=requestAnimationFrame(tick);
}
function start() {
  stop();
  state.last=performance.now();
  state.playing=true;
  render();
  state.frame=requestAnimationFrame(tick);
}
function restart() {
  state.readyAt=state.delay;
  state.time=0;
  start();
}
function choose(index) {
  state.index=index;
  $$("[data-study]").forEach(b => b.setAttribute("aria-pressed",Number(b.dataset.study)===index));
  const {name,category,lead,enter,wait,exit}=studies[index];
  $("#study-name").textContent=name;
  $("#category").textContent=category;
  $("#study-lead").textContent=lead;
  $("#beat-enter").textContent=enter;
  $("#beat-wait").textContent=wait;
  $("#beat-exit").textContent=exit;
}

function linkedStudy() {
  return studies.findIndex(study => "#"+study.slug===location.hash);
}
$$("[data-study]").forEach(b => b.addEventListener("click",() => {
  const index = Number(b.dataset.study);
  history.replaceState(null,"","#"+studies[index].slug);
  choose(index);
  restart();
}));
window.addEventListener("hashchange",() => {
  const index=linkedStudy();
  if(index!==-1) {choose(index);restart();}
});
$$("[data-delay]").forEach(b => b.addEventListener("click",() => {
  state.delay=Number(b.dataset.delay);
  $$("[data-delay]").forEach(option => option.setAttribute("aria-pressed",option===b));
  restart();
}));
replay.addEventListener("click",restart);
play.addEventListener("click",() => {
  if (state.playing) {stop();render();}
  else if (state.time>=end()) restart();
  else start();
});
ready.addEventListener("click",() => {
  // The simulation's ready signal interrupts any gesture at its current frame.
  // The output starts in this event handler, not when a loop happens to finish.
  state.readyAt=state.time;
  start();
});
seek.addEventListener("input",() => {stop();state.time=Number(seek.value);render();});
$$("[data-jump]").forEach(b => b.addEventListener("click",() => {
  stop();
  const target = b.dataset.jump;
  if (state.readyAt<=enterEnd && (target==="enter" || target==="waiting" || target==="exit")) state.readyAt=state.delay;
  const times = {enter:250, waiting:mix(enterEnd,state.readyAt,.5), exit:state.readyAt+exitLength*.42, complete:end()};
  state.time=Math.min(end(),times[target]);
  render();
}));
speed.addEventListener("click",() => {
  state.rate=state.rate===1?.5:1;
  speed.textContent=state.rate===1?"1×":"0,5×";
  speed.setAttribute("aria-pressed",state.rate===.5);
  speed.setAttribute("aria-label",state.rate===1?"Velocidade de reprodução normal":"Reprodução a meia velocidade");
});
$("#theme").addEventListener("click",event => {
  const root=document.documentElement;
  const day=root.dataset.theme==="night";
  root.dataset.theme=day?"day":"night";
  const label=day?"Modo Noite":"Modo Dia";
  const button=event.currentTarget;
  button.lastElementChild.textContent=label;
  button.setAttribute("aria-label",label);
  button.setAttribute("aria-pressed",day);
  $("meta[name=theme-color]").content=day?"#f0f2f1":"#1c2328";
});
document.addEventListener("visibilitychange",() => {
  if (document.hidden && state.playing) {stop();render();}
});
const initialStudy=linkedStudy();
choose(initialStudy===-1?2:initialStudy);
render();
if(initialStudy!==-1) restart();
