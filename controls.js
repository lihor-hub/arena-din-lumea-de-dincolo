'use strict';
let audio,
  muted = false;
function sound(name) {
  if (muted || !window.AudioContext) return;
  try {
    audio ??= new AudioContext();
    if (audio.state === 'suspended') audio.resume().catch(() => {});
    const notes = {
      swing: [420, 95],
      block: [1030, 1430, 810],
      hit: [160, 47],
      win: [392, 494, 587, 784],
      step: [112, 82],
      notice: [110, 165, 221],
      forge: [1400, 1950, 1300],
      bells: [392, 494, 587],
    }[name];
    if (!notes) return;
    notes.forEach((hz, j) => {
      const wave = audio.createOscillator(),
        gain = audio.createGain();
      const bell = name === 'notice' || name === 'bells';
      const t =
        audio.currentTime +
        j * (name === 'bells' ? 0.54 : name === 'forge' ? 0.16 : name === 'win' ? 0.135 : 0.052);
      wave.type = name === 'hit' ? 'sawtooth' : name === 'block' ? 'sine' : 'triangle';
      wave.frequency.setValueAtTime(hz, t);
      wave.frequency.exponentialRampToValueAtTime(bell || name === 'win' ? hz : hz * 0.45, t + 0.115);
      gain.gain.setValueAtTime(0.0001, t);
      gain.gain.exponentialRampToValueAtTime(0.09, t + 0.006);
      gain.gain.exponentialRampToValueAtTime(0.0001, t + (bell ? 1.8 : name === 'win' ? 0.32 : 0.17));
      wave.connect(gain).connect(audio.destination);
      wave.start(t);
      wave.stop(t + (bell ? 1.85 : 0.34));
    });
  } catch {
    muted = true;
  }
}
const emblems = [
  path('#e0f9ff', 'M12 30 30 5 41 2 38 14 17 34Z') +
    path(gold, 'M3 25 8 21 24 37 19 41 14 35 7 42 2 37 10 30Z'),
  path('#a76433', 'M4 36 31 8 37 14 9 42Z') +
    path('#e5f7ff', 'M8 11Q30-4 42 23L32 32 19 16Z') +
    line('#6290ab', 3, 'M16 11Q27 8 36 22'),
  line('#fff0c3', 2, 'M6 4 40 37') +
    line(gold, 5, 'M6 4Q38 3 40 37') +
    line('#fff', 3, 'M4 39 36 7') +
    path('#d8efff', 'M26 5 40 3 38 18Z'),
  path('#c5763f', 'M6 5H25L21 23 32 29Q43 27 42 39H4L5 27 11 21Z') + line(gold, 4, 'M9 10H23M8 33H38'),
  path('#81cbdc', 'M5 8 22 3 39 8Q39 35 22 41Q5 35 5 8Z') +
    path(gold, 'M22 8 28 17 35 21 27 25 22 34 17 25 10 21 17 17Z'),
  line('#d5fff2', 4, 'M3 14H27C44 14 33-1 27 7M5 22H37M3 30H25C42 30 33 46 26 38'),
];
function vessel(key, label, n, max, color) {
  const jar = 'M20 6H44V17C44 23 57 23 57 42Q57 64 32 64Q7 64 7 42C7 24 20 24 20 17Z';
  return `<span class="vessel" aria-label="${label}: ${n} din ${max}" title="${label}: ${n}/${max}"><svg viewBox="0 0 64 68" aria-hidden="true"><defs><clipPath id="${key}">${path('white', jar)}</clipPath></defs>${path('#29202c', jar)}<rect clip-path="url(#${key})" x="0" width="64" y="${65 - (53 * n) / max}" height="60" fill="${color}"/>${line('#ffd780', 3, jar)}${line('#fffbcd', 4, 'M16 4H48M18 15H46M20 31Q15 35 16 42')}${path(ivory, 'M32 37 38 44 32 51 26 44Z')}</svg><strong>${n}/${max}</strong></span>`;
}
function hud() {
  const b = battle;
  function pair(prefix, h, m, s, l) {
    return (
      vessel(prefix + 'red', 'Viață', h, m, '#de302a') +
      vessel(prefix + 'blue', 'Suflu', s, l, '#008d94')
    );
  }
  $('#life').innerHTML = pair('me', b.hp, b.s[3], b.sp, b.s[4]);
  $('#enemyLife').innerHTML = pair('them', b.enemy, foes[bossId()][2], b.energy, 10);
  $('#range').textContent = (b.far ? 'Departe' : 'Aproape') + ' · ' + b.turn;
}
function showHint(btn, touch = false) {
  const a = actions()[Number(btn.dataset.id.at(-1))];
  $('#hint').textContent =
    `${a.name} · Suflu: ${a.cost} · ${a.reason || a.info}${touch && !a.reason ? ' · Apasă din nou' : ''}`;
  $('#hint').hidden = false;
}
function selectAction(btn, e) {
  if (!battle || battle.locked) return;
  const pointer = e.pointerType || btn.dataset.pointer;
  if (e.detail !== 0 && (pointer === 'touch' || pointer === 'pen')) {
    if (!btn.classList.contains('armed')) {
      $('.armed')?.classList.remove('armed');
      btn.classList.add('armed');
      showHint(btn, true);
      return;
    }
  }
  if (btn.getAttribute('aria-disabled') === 'true') {
    showHint(btn);
    return;
  }
  sound('init');
  turn(Number(btn.dataset.id.at(-1)));
}
function mountArena(b) {
  const [name, place] = foes[bossId()];
  display(`<section class="arena" aria-label="${place}">${stage()}
 <button class="utility" id="sound" aria-label="Efecte sonore" title="Efecte sonore" aria-pressed="${!muted}">♫</button>
 <button class="utility" id="pause" aria-label="Pauză și instrucțiuni">Ⅱ</button>
 <div class="forecast" role="status"></div><div id="hint" hidden></div>
 <div class="crest left"><b id="name"></b><div id="life"></div></div><div class="crest right"><b>${name}</b><div id="enemyLife"></div></div>
 <div class="seal"><strong>${place}</strong><span id="range"></span></div>
 ${[3, 4, 5, 0, 1, 2].map((i) => `<button data-id="act${i}" class="medal"><svg viewBox="-2 -2 48 48" aria-hidden="true" stroke="#241328" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${emblems[i]}</svg></button>`).join('')}
 <dialog class="panel" id="guide"><h2>Răgaz</h2><p>Ulciorul roșu arată viața, cel turcoaz arată suflul. Tu acționezi primul. Retrage-te din calea loviturilor grele sau ridică scutul.</p><p>Atinge o pecete pentru detalii și încă o dată ca să acționezi. Cu tastatura, folosește Tab și Enter.</p><p id="recap"></p><button id="duelMusic">Muzică: ${silentMusic ? 'oprită' : 'pornită'}</button><form method="dialog"><button class="primary">Înapoi la duel</button></form></dialog></section>`);
  $('#name').textContent = player.name;
  b.hero = fighter('hero', 1);
  b.rival = fighter('rival', -1);
  $('#sound').onclick = (e) => {
    muted = !muted;
    rememberSound();
    e.currentTarget.setAttribute('aria-pressed', !muted);
    if (!muted) sound('block');
  };
  $('#duelMusic').onclick = (e) => {
    switchMusic();
    e.currentTarget.textContent = `Muzică: ${silentMusic ? 'oprită' : 'pornită'}`;
  };
  $('#pause').onclick = () => {
    if (!b.locked) {
      $('#recap').textContent = b.log[0] || '';
      $('#guide').showModal();
    }
  };
  for (const el of document.querySelectorAll('.medal')) {
    el.onpointerdown = (e) => {
      el.dataset.pointer = e.pointerType;
    };
    el.onkeydown = (e) => {
      if (e.repeat && ['Enter', ' '].includes(e.key)) e.preventDefault();
    };
    el.onpointerenter = (e) => {
      if (e.pointerType === 'mouse' && !b.locked) showHint(el);
    };
    el.onpointerleave = (e) => {
      if (e.pointerType === 'mouse') $('#hint').hidden = true;
    };
    el.onfocus = () => {
      if (el.matches(':focus-visible') && !b.locked) showHint(el);
    };
    el.onblur = () => {
      $('#hint').hidden = true;
      el.classList.remove('armed');
    };
  }
}
function arena() {
  const b = battle;
  if (!b.hero) mountArena(b);
  hud();
  const [intent, dmg, , near] = moves[b.intent];
  $('.forecast').textContent =
    `${b.phase ? 'Furie! ' : ''}${intent}${dmg ? ` · ${dmg} daune${near ? ' de aproape' : ''}` : ''}`;
  actions().forEach(({ name, cost, info, reason }, i) => {
    const btn = $(`[data-id="act${i}"]`),
      row = i % 3,
      side = i < 3 ? 1 : -1;
    const x = i < 3 ? b.rival.x : b.hero.x;
    btn.tabIndex = 0;
    btn.style.setProperty('--x', `${Math.abs(x) / 12}%`);
    btn.style.setProperty('--side', side);
    btn.style.setProperty('--row', row - 1);
    btn.classList.toggle('outside', row === 1);
    btn.classList.toggle('attack', i < 3);
    btn.setAttribute('aria-label', `${name}. Suflu: ${cost}. ${reason || info}`);
    btn.setAttribute('aria-disabled', String(!!reason));
  });
  $('.arena').classList.remove('resolving');
  $('#pause').disabled = false;
  if (document.activeElement.matches('.medal:focus-visible')) showHint(document.activeElement);
}
function reward(title, line, buttons) {
  const box = document.createElement('section');
  box.className = 'reward';
  box.innerHTML = `<h2>${title}</h2><div>${line}</div><div class="row">${buttons}</div>`;
  $('.arena').append(box);
  box.querySelector('button.primary').focus({ preventScroll: true });
}
