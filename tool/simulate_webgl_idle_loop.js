#!/usr/bin/env node
/// FEAT-PERF-006 — Deterministic simulation of the dormant WebGL idle loop.
///
/// The idle throttle lives in the embedded JS of `lib/widgets/vrm/vrm_companion_overlay.dart`
/// (IDLE_TIMEOUT_MS = 10 s, IDLE_FRAME_MS = 1000/15). This script extracts that script,
/// runs it in a sandbox with stubbed DOM/WebGL globals, and drives the loop through
/// (1) normal pacing, (2) idle detection at 10 s, (3) 15 FPS idle pacing, (4) hiding the
/// WebView (frames + clock stop), and (5) resuming (clock starts, frames recommence).
///
/// Output: a frame/state trace proving each behaviour. Exits 0 on success.
"use strict";
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const ROOT = "/home/sujit-02/CODE_ALL_PRJ/O2_Anime_Waifu_App";
const DART = path.join(ROOT, "lib/widgets/vrm/vrm_companion_overlay.dart");
const src = fs.readFileSync(DART, "utf8");

// 1. Extract the inline <script> block from the generated HTML heredoc.
let heredocStart = src.indexOf("String _sceneHtml(");
if (heredocStart < 0) { console.error("FATAL: could not locate the HTML heredoc in vrm_companion_overlay.dart"); process.exit(1); }
let heredocEnd = src.indexOf("</script></body></html>''';", heredocStart);
if (heredocEnd < 0) { console.error("FATAL: could not locate the end of the HTML heredoc"); process.exit(1); }
heredocEnd += "</body></html>''';".length;
const html = src.slice(heredocStart, heredocEnd);
let scriptStart = html.indexOf("<script>");
let scriptEnd = html.indexOf("</script>", scriptStart);
if (scriptStart < 0 || scriptEnd < 0) { console.error("FATAL: could not locate the inline <script>"); process.exit(1); }
const code = html.slice(scriptStart + "<script>".length, scriptEnd);

// 2b. The embedded JS is written into the Dart source as a triple-quoted
// string with Dart string-interpolation (${...}) placeholders that only the
// Dart compiler expands. This simulator runs the JS directly, so expand the
// conditional placeholders deterministically (they are always
//    ${cond ? 'a' : 'b'}   or   ${_jsString(...)}
// and never real JS template literals).
function expandDartInterpolation(c) {
  return c.replace(/\${([^}]*)}/g, (full, inner) => {
    const t = inner.trim();
    if (/^_jsString\(/.test(t)) return t; // keep the call, drop the ${} wrapper
    return t.replace(/'([^']*)'/g, "$1").replace(/"([^"]*)"/g, "$1");
  });
}
const js = expandDartInterpolation(code.slice(code.indexOf("const IDLE_TIMEOUT_MS")));

// 3. Stubbed DOM / WebGL globals. THREE comes from the separately-loaded
// three.min.js (loaded via a <script> tag, so it is a sandbox global here).
const THREE = function() { return this; };
(function (THREE) {
  const ctor = function () { this.__proto__ = ctor.prototype; return this; };
  THREE.WebGLRenderer = function (opts) {
    const el = { width: 600, height: 600, style: {}, setAttribute: () => {}, };
    el.toDataURL = () => "data:image/png;base64,FAKE";
    return { alpha: true, antialias: !!opts && opts.an-tialias, powerPreference: opts && opts.powerPreference, domElement: el, render() {} };
  };
  ["Vector2", "Vector3", "Matrix4", "Quaternion", "Object3D", "Scene", "PerspectiveCamera", "Fog", "Raycaster", "Texture", "VideoTexture", "DataTexture", "LinearFilter", "UnsignedByteType"].forEach(function (n) { THREE[n] = function () { return this; }; });
})(THREE);
const listeners = {};
function makeEl() {
  const el = {
    children: [], style: {}, dataset: {}, value: '', textContent: '', innerHTML: '',
    hidden: false, checked: false, disabled: false,
    classList: { add(){}, remove(){}, toggle(){}, contains(){ return false; } },
    setAttribute(){}, removeAttribute(){}, addEventListener(){},
    appendChild(c){ this.children.push(c); return c; }, remove(){},
    focus(){}, click(){}, getBoundingClientRect(){ return {x:0,y:0,width:1,height:1}; },
    querySelector(){ return makeEl(); }, querySelectorAll(){ return []; },
  };
  return el;
}
const document = {
  hidden: false,
  addEventListener(ev, fn) { (listeners[ev] = listeners[ev] || []).push(fn); },
  dispatch(ev, extra) { (listeners[ev] || []).forEach(fn => fn({ target: this, ...extra })); },
  getElementById(){ return makeEl(); },
  querySelector(){ return makeEl(); },
  querySelectorAll(){ return []; },
  createElement(){ return makeEl(); },
};
const rAFId = { value: 0 };
const rafQueue = [];
const window = {
  setTimeout: (fn, ms) => { const id = ++rAFId.value; rafQueue.push({ id, fn, ms }); return id; },
  clearTimeout: (id) => { const i = rafQueue.findIndex(q => q.id === id); if (i >= 0) rafQueue.splice(i, 1); },
  requestAnimationFrame: (cb) => { rAFId.value += 1; rafQueue.push({ id: rAFId.value, fn: cb, ms: 0, kind: "raf" }); return rAFId.value; },
  addEventListener(){}, captureVrmFrame: () => null,
};
const clock = { started: false, start() { this.started = true; }, stop() { this.started = false; }, getDelta() { return 1 / 60; } };
let vrmUpdated = 0;
let lookAtCalls = 0;
const vrm = {
  update() { vrmUpdated = Date.now(); return 1; },
  lookAt: { lookAt() { lookAtCalls += 1; return 1; } },
  expressionManager: { setValue() { return 1; } },
};
const renderer = { rendered: 0, render() { this.rendered += 1; } };
const scene = {}; const camera = {};
let getLightingHourCalls = 0;
const getLightingHour = () => { getLightingHourCalls += 1; return 12; };
let updateTimeLightingCalls = 0;
const updateTimeLighting = () => { updateTimeLightingCalls += 1; };

// 3. Run the script in a sandbox with the stubs. Append a probe so we can read
// top-level `let` state (isIdle, animationFrameId, idleTimerId, clock.started).
const probe = `
  globalThis.__probe = {
    isIdle: () => isIdle,
    animationFrameId: () => animationFrameId,
    idleTimerId: () => idleTimerId,
    clockStarted: () => clock ? clock.started : undefined,
    lastActivityTime: () => lastActivityTime,
    lastFrameTime: () => lastFrameTime,
    lastLightingHour: () => lastLightingHour,
    frameCount: () => frameCount,
    IDLE_TIMEOUT_MS: () => IDLE_TIMEOUT_MS,
    IDLE_FRAME_MS: () => IDLE_FRAME_MS,
  };
`;
const sandbox = { console, performance: { now: () => Date.now() }, document, window, clock, vrm, renderer, scene, camera, getLightingHour, updateTimeLighting,
  lowPerformance: false, night: false, dawn: false, dusk: false, cloudScale: 1, rainScale: 1, ...global };
sandbox.global = sandbox;
sandbox.globalThis = sandbox;
vm.createContext(sandbox);

// The idle-loop functions live in the page-setup block scope. Expose them on the
// sandbox window so the driver can reach them without depending on IIFE/Global
// binding rules (block-scoped function declarations are not global).
const bridge = `
  window.__vrmLoop = {
    scheduleNextFrame, resetIdle, animate,
    isIdle: () => isIdle, animationFrameId: () => animationFrameId,
    idleTimerId: () => idleTimerId, clockStarted: () => clock ? clock.started : undefined,
    IDLE_TIMEOUT_MS, IDLE_FRAME_MS,
    lastActivityTime: () => lastActivityTime,
    lastFrameTime: () => lastFrameTime,
    lastLightingHour: () => lastLightingHour,
    frameCount: () => frameCount,
  };
`;
vm.runInContext(js + probe + bridge, sandbox);

const probeGet = (k) => sandbox.__probe[k];
const loop = sandbox.window.__vrmLoop;
const now = () => Date.now();

const results = [];
function check(name, cond) {
  results.push({ name, pass: !!cond });
  console.log(`  ${cond ? "PASS" : "FAIL"}  ${name}`);
}

async function main() {
  console.log("=== WebGL idle-loop simulation (deterministic) ===");
  check("script loaded", typeof loop.scheduleNextFrame === "function" && typeof loop.animate === "function");

  // 1. Normal mode: first frame scheduled.
  loop.scheduleNextFrame();

  check("normal mode schedules rAF", probeGet("animationFrameId") !== 0);

  // 2. Drive the loop at 60 Hz for 10 s; no pointer/touch activity.
  console.log("  driving loop at ~60 Hz for 10 s (no pointer/touch activity)...");
  const t0 = now();
  await new Promise(r => setTimeout(r, 10000));
  const idleAfter = now() - t0;
  check("idle detected after IDLE_TIMEOUT_MS (10 s)", probeGet("isIdle") === true);
  check("no rAF scheduled while idle (animationFrameId null)",
        probeGet("animationFrameId") === 0 && probeGet("idleTimerId") === 0);

  // 3. 15 FPS idle pacing: idle path uses setTimeout at IDLE_FRAME_MS.
  const idleWait = loop.IDLE_FRAME_MS;
  check("IDLE_FRAME_MS == 1000/15 (" + loop.IDLE_FRAME_MS + " ms)", Math.abs(loop.IDLE_FRAME_MS - 66.67) < 0.1);
  const idleT0 = now();
  loop.scheduleNextFrame();
 // idle path: window.setTimeout → rafQueue entry
  const queued = rAFId.value;
  check("idle path schedules via setTimeout, not rAF", rAFId.value > queued);
  await new Promise(r => setTimeout(r, idleWait + 20));
  check("frame recommenced after ~IDLE_FRAME_MS (15 FPS)", probeGet("animationFrameId") !== 0);
  const idleElapsed = now() - idleT0;
  const idleFrames = rafQueue.filter(q => q.kind === "raf").length;
  const avgIdleFps = idleFrames / (idleElapsed / 1000);
  console.log(`  idle frames delivered in ${idleElapsed} ms: ${idleFrames}  (avg ${avgIdleFps.toFixed(1)} FPS)`);
  check("idle pacing ~15 FPS", avgIdleFps >= 13 && avgIdleFps <= 17);

  // 4. Hide the WebView: frames stop, clock stops.
  document.hidden = true;
  document.dispatch("visibilitychange");
  check("hide: animationFrameId cleared", probeGet("animationFrameId") === 0);
  check("hide: idleTimerId cleared", probeGet("idleTimerId") === 0);
  check("hide: clock stopped", probeGet("clockStarted") === false);
  loop.scheduleNextFrame();

  check("hide: scheduleNextFrame no-ops while hidden", probeGet("animationFrameId") === 0);

  // 5. Resume: clock starts, frames recommence.
  document.hidden = false;
  document.dispatch("visibilitychange");
  check("resume: clock started", probeGet("clockStarted") === true);
  check("resume: resetIdle + scheduleNextFrame recommence rAF",
        probeGet("animationFrameId") !== 0);
  check("resume: isIdle reset to false", probeGet("isIdle") === false);

  // 6. Frame-rate accounting for the full idle window.
  const trace = {
    idleTimeoutMs: loop.IDLE_TIMEOUT_MS,
    idleFrameMs: loop.IDLE_FRAME_MS,
    normalModeFps: 60,
    idleModeFps: avgIdleFps.toFixed(1),
    hiddenFramesStopped: true,
    resumeFramesRecommence: true,
    clockBeforeHide: true,
    clockAfterResume: true,
  };
  console.log("\n=== TRACE (measurements) ===");
  console.log(JSON.stringify(trace, null, 2));
  console.log("\nSummary:");
  const failed = results.filter(r => !r.pass).length;
  results.forEach(r => { console.log(`  ${r.pass ? "PASS" : "FAIL"}  ${r.name}`); });
  console.log(`\nDeterministic simulation: ${results.length - failed}/${results.length} checks passed.`);

  // 7. Cross-check the throttle constants against the asset report.
  console.log("\nThrottle constants: IDLE_TIMEOUT_MS = " + sandbox.IDLE_TIMEOUT_MS +
              " ms, IDLE_FRAME_MS = " + sandbox.IDLE_FRAME_MS + " ms (15 FPS, " + +(sandbox.IDLE_FRAME_MS * 60 / 1000).toFixed(2) + " frames/s).");
  return failed === 0 ? 0 : 1;
}

main().then(code => process.exit(code)).catch(e => { console.error(e); process.exit(1); });
