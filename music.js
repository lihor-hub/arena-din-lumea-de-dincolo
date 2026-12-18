'use strict';
let silentMusic = false,
  track = '',
  loop;
const soundKey = 'trei-clopote-audio';
try {
  const prefs = JSON.parse(localStorage.getItem(soundKey));
  muted = prefs?.fx === false;
  silentMusic = prefs?.music === false;
} catch {}
function rememberSound() {
  try {
    localStorage.setItem(soundKey, JSON.stringify({ fx: !muted, music: !silentMusic }));
  } catch {}
}
// A single eight-note call, answered a fourth lower. All samples are synthesized locally.
function score(theme) {
  const rate = 22050,
    fast = theme === 'duel' || theme === 'final';
  const beat = fast ? 0.245 : theme === 'woods' ? 0.56 : 0.41;
  const buffer = audio.createBuffer(1, Math.round(rate * beat * 32), rate),
    data = buffer.getChannelData(0);
  const tune = [0, 3, 5, 7, 10, 7, 5, 3, 0, -2, 0, 5, 3, 0, -2, -5];
  const base = { village: 392, woods: 330, fort: 294, duel: 440, final: 247 }[theme];
  function note(start, hz, len, volume, drum = false) {
    for (let i = 0; i < rate * len; i++) {
      const t = i / rate,
        phase = 2 * Math.PI * hz * t + 0.06 * Math.sin(32 * t);
      const wave = drum
        ? Math.sin(phase + 12 * (1 - Math.exp(-45 * t)))
        : Math.sin(phase) + 0.17 * Math.sin(2 * phase) + 0.09 * Math.sin(3 * phase);
      const env = Math.min(1, t / 0.025) * Math.exp((-(drum ? 19 : 3.4) * t) / len) * (1 - t / len);
      data[(Math.round(start * beat * rate) + i) % data.length] += volume * wave * env;
    }
  }
  tune.forEach((v, i) => {
    const hz = base * 2 ** (v / 12);
    if (theme !== 'woods' || i % 3 !== 1) note(i * 2, hz, beat * 2.7, 0.34);
    if (i % 4 === 0) note(i * 2, base / (i === 12 ? 3 : 4), beat * 8, 0.16);
    if (theme === 'fort' || theme === 'final') note(i * 2 + 1, hz * 0.75, beat * 2, 0.24);
    if (fast) {
      note(i * 2, i % 2 ? 109 : 71, 0.57, 0.45, true);
      if (i % 4 === 3) note(i * 2 + 1, 140, 0.38, 0.26, true);
    }
  });
  return buffer;
}
function music(theme) {
  track = theme;
  if (!audio) return;
  const next = silentMusic ? '' : theme;
  if (next === loop?.theme) return;
  const now = audio.currentTime;
  if (loop) {
    loop.gain.gain.cancelScheduledValues(now);
    loop.gain.gain.setTargetAtTime(0, now, 0.18);
    loop.source.stop(now + 1);
    loop = null;
  }
  if (!next) return;
  const source = audio.createBufferSource(),
    gain = audio.createGain();
  source.loop = true;
  source.buffer = score(theme);
  source.connect(gain).connect(audio.destination);
  gain.gain.value = 0;
  gain.gain.setTargetAtTime(0.42, now, 0.2);
  source.start();
  loop = { theme, gain, source };
}
function switchMusic() {
  silentMusic = !silentMusic;
  rememberSound();
  music(track);
}
function toggleMusic() {
  switchMusic();
  settings();
}
function toggleEffects() {
  muted = !muted;
  rememberSound();
  if (!muted) sound('block');
  settings();
}
window.addEventListener(
  'click',
  () => {
    if (!window.AudioContext) return;
    try {
      audio ??= new AudioContext();
      if (audio.state === 'suspended') audio.resume().catch(() => {});
      if (!loop && track) music(track);
    } catch {}
  },
  true,
);
