"use strict";

window.MOTION = { width: 1280, height: 720, duration: 12, fps: 30, keyframes: [0, 1.2, 2.45, 3.3, 3.92, 6.5, 8.5, 10.8, 12] };
const { duration } = window.MOTION;
const $ = (id) => document.getElementById(id);
const clamp = (n) => Math.min(1, Math.max(0, n));
const lerp = (a, b, q) => a + (b - a) * q;
const smooth = (q) => q * q * (3 - 2 * q);
const span = (t, from, to) => clamp((t - from) / (to - from));
const mix = (t, from, to) => smooth(span(t, from, to));
const opacity = (el, value) => el.setAttribute("opacity", value);
const rgb = (a, b, q) => `rgb(${a.map((v, i) => Math.round(lerp(v, b[i], q))).join(" ")})`;
const marks = $("opening-mark"), day = $("mark-day"), night = $("mark-night");
const openingName = $("opening-name"), closingName = $("closing-name");
const rings = $("rings"), paper = $("paper-front"), sheet = $("paper-sheet"), annotations = $("annotations");
const bridge = $("bridge"), pen = $("pen"), callout = $("callout");
const signature = [...document.querySelectorAll("#signature path")].map((path) => ({
  path, length: path.getTotalLength(), from: Number(path.dataset.from), to: Number(path.dataset.to)
}));
const bridgeLength = bridge.getTotalLength();
const inkLight = [167, 190, 199], inkDark = [53, 84, 95];
const play = $("play"), restart = $("restart"), seek = $("seek"), time = $("time");
const reduced = matchMedia("(prefers-reduced-motion: reduce)");

function stroke(path, length, q) {
  path.setAttribute("stroke-dasharray", `${length} ${length + 1}`);
  path.setAttribute("stroke-dashoffset", length * (1 - q));
  path.setAttribute("visibility", q > 0 ? "visible" : "hidden");
}

// Each state is fully specified by t. The SVG tail and pen use the very same path.
window.renderAt = function (seconds) {
  const t = Math.max(0, Math.min(duration, seconds));
  const markIn = mix(t, 0, .66);
  const paperQ = mix(t, 2.52, 4.12);
  const bridgeQ = span(t, 2.45, 3.92);
  const dayQ = mix(t, 2.62, 3.08);
  const lineInk = rgb(inkLight, inkDark, mix(t, 2.88, 3.43));
  const markScale = lerp(.90, 1, markIn);
  marks.setAttribute("transform", `translate(640 263) scale(${markScale}) translate(-92 -92)`);
  opacity(marks, markIn * (1 - mix(t, 3.08, 3.68)));
  opacity(day, dayQ);
  opacity(night, 1 - dayQ);
  opacity(rings, mix(t, .14, .92) * (1 - mix(t, 2.18, 3.03)));
  opacity(openingName, mix(t, .19, .84) * (1 - mix(t, 2.2, 2.72)));
  paper.setAttribute("r", 786 * paperQ);
  sheet.setAttribute("clip-path", paperQ >= 1 ? "none" : "url(#paper-mask)");
  annotations.style.color = rgb([175, 189, 193], [75, 98, 107], mix(t, 3.73, 4.10));
  opacity(annotations, mix(t, .05, .6) * (1 - .92 * mix(t, 2.85, 3.2) + .92 * mix(t, 3.68, 4.12)));

  bridge.setAttribute("stroke", lineInk);
  opacity(bridge, mix(t, 2.45, 2.54) * (1 - .87 * mix(t, 3.99, 5.85)));
  stroke(bridge, bridgeLength, bridgeQ);
  const point = bridge.getPointAtLength(bridgeLength * bridgeQ);
  pen.setAttribute("cx", point.x);
  pen.setAttribute("cy", point.y);
  pen.setAttribute("fill", lineInk);
  opacity(pen, mix(t, 2.41, 2.54) * (1 - mix(t, 3.76, 4.04)));
  for (const { path, length, from, to } of signature) {
    stroke(path, length, span(t, from, to));
  }
  opacity(callout, mix(t, 4.15, 5.36));
  opacity(closingName, mix(t, 8.84, 9.64));
  if (document.body.dataset.export === "true") {
    // Let Chrome commit the updated SVG display list before the renderer captures it.
    return new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
  }
};

const preload = (url) => {
  const image = new Image();
  image.src = url;
  return image.decode();
};
window.ready = Promise.all([
  document.fonts.load('500 82px Newsreader'),
  document.fonts.load('800 17px Manrope'),
  preload("assets/curva-day.svg"),
  preload("assets/curva-night.svg")
]);

let position = reduced.matches ? duration : 0;
let anchor = 0, animation = 0, playing = false;

function present(t) {
  position = Math.max(0, Math.min(duration, t));
  window.renderAt(position);
  seek.value = position;
  seek.setAttribute("aria-valuetext", `${position.toFixed(2).replace(".", ",")} de 12 segundos`);
  time.value = `${position.toFixed(2).padStart(5, "0")} / 12.00 s`;
}

function pause() {
  playing = false;
  cancelAnimationFrame(animation);
  play.textContent = position >= duration ? "Repetir" : "Reproduzir";
}

function tick(now) {
  if (!playing) return;
  present((now - anchor) / 1000);
  if (position >= duration) pause();
  else animation = requestAnimationFrame(tick);
}

play.addEventListener("click", async () => {
  if (playing) { pause(); return; }
  await window.ready;
  if (playing || document.body.dataset.export === "true") return;
  if (position >= duration) present(0);
  anchor = performance.now() - position * 1000;
  playing = true;
  play.textContent = "Pausar";
  animation = requestAnimationFrame(tick);
});
function jump(t) { pause(); present(t); pause(); }
restart.addEventListener("click", () => jump(0));
seek.addEventListener("input", () => jump(Number(seek.value)));
for (const button of document.querySelectorAll("[data-seek]")) {
  button.addEventListener("click", () => jump(Number(button.dataset.seek)));
}
reduced.addEventListener("change", (event) => {
  if (event.matches && document.body.dataset.export !== "true") jump(duration);
});
jump(position);
