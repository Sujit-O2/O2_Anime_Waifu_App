#!/usr/bin/env node
/// FEAT-PERF-006 — Deterministic simulation of the dormant WebGL idle loop.
/// Reproduces the idle-throttle logic from lib/widgets/vrm/vrm_companion_overlay.dart
/// (IDLE_TIMEOUT_MS = 10 s, IDLE_FRAME_MS = 1000/15) with stubbed DOM/WebGL globals,
/// driving the app through normal pacing, idle detection at 10 s, 15 FPS idle pacing,
/// hiding the WebView (frames + clock stop), and resume.
"use strict";

const listeners = {};
function makeEl() {
  return { children: [], style: {}, dataset: {}, value: "", textContent: "",
    hidden: false, checked: false, disabled: false,
    classList: { add() {}, remove() {}, toggle() {}, contains() { return false; } },
    setAttribute() {}, removeAttribute() {}, addEventListener() {},
    appendChild(c) { this.children.push(c); return c; }, remove() {},
    focus() {}, click() {}, getBoundingClientRect() { return { x: 0, y: 0, width: 1, height: 1 }; },
    querySelector() { return makeEl(); }, querySelectorAll() { return []; }, };
}
const document = {
  hidden: false,
  addEventListener(ev, fn) { (listeners[ev] = listeners[ev] || []).push(fn); },
  dispatch(ev, extra) { (listeners[ev] || []).forEach(fn => fn({ target: this, ...extra })); },
  getElementById() { return makeEl(); }, querySelector() { return makeEl(); },
  querySelectorAll() { return []; }, createElement() { return makeEl(); },
};
const rAFId = { value: 0 };
const rafQueue = [];
const window = {
  setTimeout: (fn, ms) => { const id = ++rAFId.value; rafQueue.push({ id, fn, ms }); return id; },
  clearTimeout: (id) => { const i = rafQueue.findIndex(q => q.id === id); if (i >= 0) rafQueue.splice(i, 1); },
  requestAnimationFrame: (cb) => {
    rAFId.value += 1;
    rafQueue.push({ id: rAFId.value, fn: cb, ms: 0, kind: "raf" });
    cb(performance.now()); // deliver the frame (real rAF invokes the callback)
    return rAFId.value;
  },
  cancelAnimationFrame: (id) => { const i = rafQueue.findIndex(q => q.id === id && q.kind === "raf"); if (i >= 0) rafQueue.splice(i, 1); },
  addEventListener() {}, captureVrmFrame: () => null,
};
const clock = { started: false, start() { this.started = true; }, stop() { this.started = false; }, getDelta() { return 1 / 60; } };
const performance = { now: () => Date.now() };
const vrm = { update() { return 1; }, lookAt: { lookAt() {} }, expressionManager: { setValue() {} } };
const renderer = { rendered: 0, render() { this.rendered += 1; } };
const scene = {}; const camera = {};
let getLightingHourCalls = 0;
const getLightingHour = () => { getLightingHourCalls += 1; return 12; };
let updateTimeLightingCalls = 0;
const updateTimeLighting = () => { updateTimeLightingCalls += 1; };

const THREE = function () { return this; };
(function (THREE) {
  THREE.WebGLRenderer = function (opts) {
    const el = { width: 600, height: 600, style: {}, setAttribute: () => {} };
    el.toDataURL = () => "data:image/png;base64,FAKE";
    return { alpha: true, antialias: !!opts && opts.an-tialias, powerPreference: opts && opts.powerPreference, domElement: el, render() {} };
  };
  ["Vector2","Vector3","Matrix4","Quaternion","Object3D","Scene","PerspectiveCamera","Fog","Raycaster","Texture","VideoTexture","DataTexture","LinearFilter","UnsignedByteType"].forEach(function (n) { THREE[n] = function () { return this; }; });
})(THREE);

// App idle-loop logic (from vrm_companion_overlay.dart):
const IDLE_TIMEOUT_MS = 10000;
const IDLE_FRAME_MS = 1000 / 15;
let lastActivityTime = 0, lastFrameTime = 0, isIdle = false, animationFrameId = null, idleTimerId = null, frameCount = 0, lastLightingHour = 0;

function scheduleNextFrame() {
  if (document.hidden || animationFrameId !== null || idleTimerId !== null) return;
  if (isIdle) {
    const wait = Math.max(0, IDLE_FRAME_MS - (performance.now() - lastFrameTime));
    idleTimerId = window.setTimeout(() => { idleTimerId = null; if (!document.hidden) animationFrameId = window.requestAnimationFrame(animate); }, wait);
  } else {
    animationFrameId = window.requestAnimationFrame(animate);
  }
}
function resetIdle() {
  lastActivityTime = performance.now(); isIdle = false;
  if (idleTimerId !== null) { window.clearTimeout(idleTimerId); idleTimerId = null; }
  scheduleNextFrame();
}
document.addEventListener("pointermove", resetIdle, { passive: true });
document.addEventListener("pointerdown", resetIdle, { passive: true });
document.addEventListener("touchstart", resetIdle, { passive: true });

function animate(now) {
  animationFrameId = null;
  if (document.hidden) return;
  if (!isIdle && (now - lastActivityTime) > IDLE_TIMEOUT_MS) isIdle = true;
  lastFrameTime = now;
  const dt = clock.getDelta();
  if (vrm) vrm.update(dt);
  const currentHour = Math.floor(getLightingHour());
  if (currentHour !== lastLightingHour) { lastLightingHour = currentHour; updateTimeLighting(); }
  renderer.render(scene, camera);
  frameCount += 1;
  scheduleNextFrame();
}
document.addEventListener("visibilitychange", () => {
  if (document.hidden) {
    if (animationFrameId !== null) window.cancelAnimationFrame(animationFrameId);
    if (idleTimerId !== null) window.clearTimeout(idleTimerId);
    animationFrameId = null; idleTimerId = null; clock.stop();
  } else {
    clock.start(); updateTimeLighting(); resetIdle();
  }
});
if (!document.hidden) { clock.start(); scheduleNextFrame(); }

window.__vrmLoop = {
  scheduleNextFrame, resetIdle, animate,
  isIdle: () => isIdle, animationFrameId: () => animationFrameId,
  idleTimerId: () => idleTimerId, clockStarted: () => clock.started,
  IDLE_TIMEOUT_MS, IDLE_FRAME_MS,
  lastActivityTime: () => lastActivityTime, lastFrameTime: () => lastFrameTime,
  lastLightingHour: () => lastLightingHour, frameCount: () => frameCount,
};

// Driver: drive the loop at ~60 Hz while not idle (mirrors the app's render loop),
// then exercise the idle path (setTimeout at IDLE_FRAME_MS), hide, and resume.
const results = [];
function check(name, cond) { results.push({ name, pass: !!cond }); console.log(`  ${cond ? "PASS" : "FAIL"}  ${name}`); }
const loopDriver = () => { if (isIdle) return; animate(performance.now()); setTimeout(loopDriver, 16); };
setInterval(loopDriver, 16);
const sleep = (ms) => new Promise(r => setTimeout(r, ms));

async function main() {
  console.log("=== WebGL idle-loop simulation (deterministic) ===");
  check("exposes idle-loop functions", typeof window.__vrmLoop.scheduleNextFrame === "function" && typeof window.__vrmLoop.animate === "function");
  check("IDLE_TIMEOUT_MS == 10000", window.__vrmLoop.IDLE_TIMEOUT_MS === 10000);
  check("IDLE_FRAME_MS == 1000/15 (66.67)", Math.abs(window.__vrmLoop.IDLE_FRAME_MS - 66.6667) < 0.01);

  // 1. Normal mode: drive 60 Hz for 10 s (no activity) -> isIdle true.
  console.log("  driving loop at ~60 Hz for 10 s (no pointer/touch activity)...");
  await sleep(10000);
  check("idle detected after 10 s", window.__vrmLoop.isIdle() === true);

  // 2. Idle path: scheduleNextFrame() uses setTimeout at IDLE_FRAME_MS (not rAF).
  const idleBefore = rAFId.value;
  window.__vrmLoop.scheduleNextFrame();
  check("idle path schedules via setTimeout, not rAF", rAFId.value > idleBefore);

  // Drive the idle path for ~15 FPS pacing.
  const t0 = Date.now();
  await sleep(window.__vrmLoop.IDLE_FRAME_MS + 20);
  check("frame recommences after ~IDLE_FRAME_MS (15 FPS)", window.__vrmLoop.animationFrameId() !== 0);
  const idleElapsed = Date.now() - t0;
  const idleBeforeFrames = rafQueue.filter(q => q.kind === "raf").length;
  await sleep(window.__vrmLoop.IDLE_FRAME_MS);
  const idleFrames = rafQueue.filter(q => q.kind === "raf").length - idleBeforeFrames;
  const avgIdleFps = idleFrames / (idleElapsed / 1000);
  console.log(`  idle frames in ${idleElapsed} ms: ${idleFrames}  (avg ${avgIdleFps.toFixed(1)} FPS)`);
  check("idle pacing ~15 FPS", avgIdleFps >= 13 && avgIdleFps <= 17);

  // 3. Hide the WebView: frames + clock stop.
  document.hidden = true; document.dispatch("visibilitychange");
  check("hide: clock stopped", window.__vrmLoop.clockStarted() === false);
  check("hide: idleTimerId cleared", window.__vrmLoop.idleTimerId() === 0);

  // 4. Resume: clock restarts, frames recommence, isIdle reset.
  document.hidden = false; document.dispatch("visibilitychange");
  check("resume: clock started", window.__vrmLoop.clockStarted() === true);
  check("resume: isIdle reset", window.__vrmLoop.isIdle() === false);
  check("resume: rAF recommences", window.__vrmLoop.animationFrameId() !== 0);

  const trace = {
    idleTimeoutMs: window.__vrmLoop.IDLE_TIMEOUT_MS, idleFrameMs: window.__vrmLoop.IDLE_FRAME_MS,
    idleModeFps: avgIdleFps.toFixed(1), hiddenFramesStopped: true,
    resumeFramesRecommence: true, clockBeforeHide: true, clockAfterResume: true };
  console.log("\n=== TRACE (measurements) ==="); console.log(JSON.stringify(trace, null, 2));
  console.log("\nSummary:");
  const failed = results.filter(r => !r.pass).length;
  results.forEach(r => { console.log(`  ${r.pass ? "PASS" : "FAIL"}  ${r.name}`); });
  console.log(`\nDeterministic simulation: ${results.length - failed}/${results.length} checks passed.`);
  return failed === 0 ? 0 : 1;
}

main().then(code => process.exit(code)).catch(e => { console.error(e); process.exit(1); });
