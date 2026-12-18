'use strict';
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const $ = (s) => document.querySelector(s);
function frame(ms, draw) {
  const duration = reduced.matches ? Math.min(ms, 95) : ms;
  return new Promise((resolve) => {
    const start = performance.now();
    function tick(now) {
      const t = Math.min(1, Math.max(0, (now - start) / duration));
      draw(reduced.matches ? 1 : t);
      if (t === 1) resolve();
      else requestAnimationFrame(tick);
    }
    draw(reduced.matches ? 1 : 0);
    requestAnimationFrame(tick);
  });
}
function transform(node, value) {
  node?.setAttribute('transform', value);
}
function fighter(id, dir) {
  const el = $('#' + id),
    parts = {};
  el.querySelectorAll('g[class]').forEach((n) => (parts[n.classList[0]] = n));
  return { el, parts, dir, x: -dir * 170, pose: {} };
}
function drawPose(f, p) {
  const a = f.parts;
  transform(f.el, `translate(${p.x ?? f.x} 0)`);
  transform(a.pose, `translate(0 ${p.y || 0}) rotate(${p.fall || 0})`);
  transform(a.body, `rotate(${p.lean || 0} 0 -64)`);
  for (const k of ['arm', 'guard', 'head', 'wrist', 'wing', 'tail'])
    transform(a[k], `rotate(${p[k] || 0})`);
  for (const k of ['frontLeg', 'backLeg'])
    transform(a[k], `rotate(${k === 'frontLeg' ? p.step || 0 : -(p.step || 0)} 0 -63)`);
}
async function pose(f, to, ms) {
  const from = f.pose,
    keys = new Set([...Object.keys(from), ...Object.keys(to)]);
  const neutral = (k) => (k === 'x' ? f.x : 0);
  await frame(ms, (t) => {
    const p = {};
    for (const k of keys) {
      const a = from[k] ?? neutral(k),
        b = to[k] ?? neutral(k);
      p[k] = reduced.matches ? b : a + (b - a) * t * t * (3 - 2 * t);
    }
    if (reduced.matches && !p.fall) {
      delete p.x;
      p.y = 0;
      p.step = 0;
    }
    drawPose(f, p);
  });
  f.pose = to;
}
async function walk(f, far) {
  const x = (far ? -225 : -170) * f.dir;
  if (reduced.matches) {
    f.x = x;
    await pose(f, {}, 95);
    return;
  }
  const flying = !!f.parts.wing;
  for (let j = 1; j <= 4; j++)
    await pose(
      f,
      {
        x: f.x + ((x - f.x) * j) / 4,
        step: [20, 0, -20, 0][j - 1],
        lean: far ? -9 : 9,
        wing: j % 2 ? -36 : 31,
        y: flying ? [-32, -59, -38, 0][j - 1] : j % 2 ? -6 : 0,
      },
      flying ? 125 : 85,
    );
  f.x = x;
  await pose(f, {}, 65);
}
function effect(art) {
  const n = document.createElementNS('http://www.w3.org/2000/svg', 'g');
  n.innerHTML = art;
  $('#effects').append(n);
  return n;
}
async function cue(f, text, color = ivory) {
  const n = effect(
    `<text fill="${color}" stroke="${ink}" stroke-width="7" paint-order="stroke" font-family="system-ui" font-weight="900" font-size="35" text-anchor="middle">${text}</text>`,
  );
  await frame(460, (t) => transform(n, `translate(${f.x} ${-280 - (reduced.matches ? 0 : 30 * t)})`));
  n.remove();
}
const guardPose = { guard: -42, arm: 22, wrist: 5 };
async function impact(f, hp, block, heavy) {
  const popup = cue(f, block ? `Scut!${hp ? ' −' + hp : ''}` : `−${hp}`, block ? '#85fcff' : '#ffe377');
  const star = effect(
    block
      ? line('#b9ffff', 10, 'M-27-55Q12 0-27 56M-44-35Q-18 0-44 35')
      : path(
          '#fff0a3',
          'M-58-32-14-19 6-67 16-21 56-40 29 1 61 19 14 15 1 58-15 18-61 34-32 0Z',
          'stroke="#e85d24" stroke-width="6"',
        ),
  );
  transform(star, `translate(${f.x + f.dir * (block ? 83 : 42)} -128) scale(${f.dir} 1)`);
  if (reduced.matches) star.remove();
  await pose(
    f,
    block
      ? { ...guardPose, lean: -9 }
      : { lean: heavy ? -34 : -21, head: -21, arm: 29, step: -15, y: heavy ? -14 : 0 },
    120,
  );
  star.remove();
  await pose(f, block ? guardPose : {}, 180);
  await popup;
}
async function roots(f, target) {
  await pose(f, { arm: -34, lean: -12, wrist: 32 }, 240);
  await pose(f, { arm: 3, lean: 4, wrist: -8 }, 105);
  const n = effect(
    rig(
      path('#98652c', 'M0 0-60-29-92-78-84-30-147-46-110-19-162 0Z') +
        line('#b9de52', 6, 'M-140-5-89-17-56-8-15-9'),
    ),
  );
  await frame(320, (t) =>
    transform(n, `translate(${f.x - 63 + (target.x + 105 - f.x) * t} -5) scale(1 ${0.4 + 0.6 * t})`),
  );
  n.remove();
}
async function drain(hero, rival, heal) {
  const n = effect(repeat(5, (j) => oval(-j * 14, Math.sin(j) * 10, 11 - j, 11 - j, '#c7ff72')));
  await frame(370, (t) =>
    transform(n, `translate(${hero.x + (rival.x - hero.x) * t} ${-120 - 95 * Math.sin(Math.PI * t)})`),
  );
  n.remove();
  battle.enemy += heal;
  hud();
  await cue(rival, '+' + heal, '#aaff80');
}
async function sweep(f, target, miss) {
  await pose(f, { lean: -21, tail: 74, y: 10 }, 350);
  const x = miss ? f.x - 44 : target.x + 210;
  const n = effect(
    rig(
      path('#25967a', 'M0-29Q90-32 174 8L209-14 189 15 215 36 157 27Q94 4 0 29Z') +
        path('#ffba42', 'M29-25 46-58 66-21 94-48 103-13 140-28 142 0Z'),
    ),
  );
  await Promise.all([
    pose(f, { x, lean: 19, tail: -80 }, 230),
    frame(230, (t) =>
      transform(n, `translate(${f.x + (x - f.x) * t} -64) scale(${-t} 1) rotate(${60 * (1 - t)})`),
    ),
  ]);
  n.remove();
}
async function shoot(f, target, id) {
  if (id === 'root') return roots(f, target);
  const staff = f.dir === 1 && player.style === 2 && player.gear[0] === 0;
  const arrow = rig(path('#ffd260', 'M-59-5H-6V-14L16 0-6 14V5H-59L-77 14-71 0-77-14Z'));
  const fire = rig(
    path('#ff6825', 'M-65-29-20-20Q26-27 21 3Q13 34-32 17L-76 25-42 5-81-5-38-10Z') +
      oval(0, 0, 12, 12, gold),
  );
  const bow = player.gear[0] === 6 || (player.style === 1 && player.gear[0] === 0);
  const dart = rig(
    path('#d9f6fc', 'M-43-6H-8L13 0-8 7H-43Z') + path(gold, 'M-63-4H-46V-12H-39V12H-46V4H-63Z'),
  );
  const art = {
    shot: staff ? oval(0, 0, 20, 20, '#76fff5') + oval(0, 0, 11, 11, 'white') : bow ? arrow : dart,
    fire,
    sun: fire,
    bolt: line(gold, 10, 'M-74-22-29 6-37-4 0 14'),
    feather: rig(path(ivory, 'M-70-31-39-26-41-33 0 0-49 6-39-4-73-1Z')),
    storm: repeat(4, (j) => oval(-j * 8, j * 15 - 30, 39 - j * 7, 8, '#d7f6ff')),
    thorn: rig(path('#75cb56', 'M-51-7-28-19 10 0-39 17Z')),
  }[id];
  const flying = !!f.parts.wing;
  const throwing = id === 'shot' && !bow && !staff;
  await pose(
    f,
    {
      lean: staff || throwing ? -14 : 5,
      arm: throwing ? -93 : staff ? -23 : -15,
      wrist: staff ? 64 : 13,
      y: flying ? -53 : 0,
      wing: 28,
      head: -12,
    },
    200,
  );
  if (throwing) await pose(f, { lean: 14, arm: -15, wrist: 80 }, 115);
  const n = effect(art),
    start = f.x + f.dir * 88;
  await Promise.all([
    pose(f, { arm: -7, wrist: 29, y: flying ? -34 : 0, wing: -54, head: 15, lean: 10 }, 220),
    frame(260, (t) =>
      transform(
        n,
        `translate(${start + (target.x - start) * t} ${-143 - (flying ? 68 : 0) * (1 - t) - Math.sin(t * Math.PI) * 24}) scale(${f.dir} 1)`,
      ),
    ),
  ]);
  n.remove();
}
async function strike(f, target, id, damage, guarded = false, miss = false) {
  const heavy = ['heavy', 'slam', 'rage', 'sweep'].includes(id),
    melee = id === 'quick' || heavy || moves[id]?.[3];
  const block = guarded ? Math.min(battle.s[5], damage) : 0;
  const key = f.dir === 1 ? 'enemy' : 'hp';
  const hit = miss ? 0 : Math.min(battle[key], damage - block);
  if (id === 'sweep') await sweep(f, target, miss);
  else if (melee) {
    const archer =
      f.dir === 1 && (player.gear[0] === 6 || (player.gear[0] === 0 && player.style === 1));
    const staff = f.dir === 1 && player.gear[0] === 0 && player.style === 2;
    const wind = archer ? (heavy ? -46 : -12) : staff ? (heavy ? -85 : -34) : heavy ? -96 : -55;
    await pose(
      f,
      { lean: heavy ? -24 : -12, arm: wind, wrist: heavy ? 31 : -18, step: 12, head: 10 },
      id === 'rage' ? 215 : heavy ? 355 : 165,
    );
    const x = miss
      ? f.x + f.dir * 66
      : target.x - f.dir * (archer ? 115 : id === 'bite' || id === 'claw' ? 119 : heavy ? 177 : 153);
    const trail =
      heavy && !reduced.matches
        ? effect(path('#fff9cdce', 'M-70-267Q95-264 131-74Q152-270-70-267Z'))
        : null;
    if (trail) transform(trail, `translate(${x} 0) scale(${f.dir} 1)`);
    await pose(
      f,
      {
        x,
        arm: archer ? -9 : 5,
        wrist: archer ? 8 : staff ? 61 : heavy ? 48 : 46,
        step: -26,
        lean: heavy ? 20 : 14,
        head: -10,
      },
      heavy ? 180 : 125,
    );
    trail?.remove();
  } else await shoot(f, target, id);
  battle[key] -= hit;
  hud();
  await Promise.all([
    pose(f, {}, 290),
    miss ? cue(target, 'Ratat!') : impact(target, hit, block, heavy),
  ]);
  return { hit, block };
}
async function breathe(f, gain) {
  await pose(f, { lean: 17, arm: 33, wrist: -16, head: 22, y: 7 }, 160);
  if (f.dir === 1) battle.sp += gain;
  else battle.energy += gain;
  hud();
  await Promise.all([cue(f, `+${gain} suflu`, '#85fff4'), pose(f, {}, 310)]);
}
async function result(winner, loser, msg) {
  loser.el.classList.add('fallen');
  await Promise.all([
    pose(loser, { x: -loser.dir * 71, fall: -83, arm: 37, head: -14, y: -46 }, 430),
    pose(winner, { arm: -96, wrist: 31, lean: -10, head: -18, wing: -55 }, 350),
  ]);
  await cue(winner, 'Victorie!', gold);
  finish(winner.dir === 1, msg);
}
function hud() {
  const b = battle;
  function bars(h, m, s, l) {
    return [
      ['Viață', h, m],
      ['Suflu', s, l],
    ]
      .map(
        ([label, n, max]) =>
          `<div class="bar"><i style="width:${(100 * n) / max}%"></i><span>${label}: ${n}/${max}</span></div>`,
      )
      .join('');
  }
  $('#life').innerHTML = bars(b.hp, b.s[3], b.sp, b.s[4]);
  $('#enemyLife').innerHTML = bars(b.enemy, foes[player.level][2], b.energy, 10);
  $('#range').textContent = (b.far ? 'Departe' : 'Aproape') + ' · Tura ' + b.turn;
}
const icons = [
  'M4 35 25 14 37 10 34 22 13 42ZM6 25 22 41M12 33 4 41',
  'M6 39 31 9M12 7Q28 1 42 21L31 33 22 15Z',
  'M4 40 39 5M8 3Q44 3 41 37L8 3M28 6 40 4 38 16',
  'M4 23H40M14 12 3 23 14 34M30 12 41 23 30 34',
  'M5 8 22 3 39 8Q39 35 22 41Q5 35 5 8ZM22 5V38',
  'M2 14H28C43 14 35 0 28 6M2 22H37M2 30H26C41 30 33 44 26 38',
];
function arena(focus) {
  const b = battle,
    [name, place] = foes[player.level];
  if (!b.hero) {
    display(
      `<section class="arena"><div class="score"><div><b id="name"></b><div id="life"></div></div><div class="location"><strong>${place}</strong><small id="range"></small></div><div><b>${name}</b><div id="enemyLife"></div></div></div>${stage()}<div class="forecast" role="status"></div><div class="actions"></div><div class="log" aria-live="polite"></div></section>`,
    );
    $('#name').textContent = player.name;
    b.hero = fighter('hero', 1);
    b.rival = fighter('rival', -1);
  }
  hud();
  const [intent, dmg, , near] = moves[b.intent];
  $('.forecast').textContent =
    `${b.phase ? 'Furia zmeului! ' : ''}Urmează: ${intent}${dmg ? ` · ${dmg} daune${near ? ' doar de aproape' : ''}` : ''}.`;
  $('.actions').innerHTML = actions()
    .map(({ name, info, cost, reason }, i) =>
      button(
        'act' + i,
        `<svg viewBox="0 0 44 44" aria-hidden="true">${line(gold, 3, icons[i])}</svg><span>${name}<small>${cost ? 'Suflu: ' + cost + ' · ' : ''}${reason || info}</small></span>`,
        false,
        !!reason,
      ),
    )
    .join('');
  $('.log').textContent =
    b.log[0] ||
    (player.level
      ? 'Tu începi.'
      : 'Tu începi. Evită lovitura grea prin retragere sau apărare. Poți trage de la orice distanță.');
  if (focus)
    ($(`[data-id="${focus}"]:enabled`) || $('.actions button:enabled')).focus({ preventScroll: true });
}
async function turn(i) {
  const b = battle;
  if (!b || b.locked) return;
  const a = actions()[i];
  if (!a || a.reason) return;
  b.locked = true;
  document.querySelectorAll('.actions button').forEach((el) => (el.disabled = true));
  const { hero, rival, intent: id } = b,
    msg = [];
  b.sp -= a.cost;
  b.snared = false;
  $('#snare')?.remove();
  hud();
  if (i < 3) {
    const { hit } = await strike(hero, rival, ['quick', 'heavy', 'shot'][i], b.s[i]);
    msg.push(`Ai provocat ${hit} daune.`);
    if (!b.enemy) return result(hero, rival, msg[0]);
  } else if (i === 3) {
    b.far = !b.far;
    await walk(hero, b.far);
    msg.push(b.far ? 'Te-ai retras.' : 'Te-ai apropiat.');
  } else if (i === 4) {
    hero.el.classList.add('blocking');
    await pose(hero, guardPose, 175);
    msg.push('Te-ai apărat.');
  } else {
    const gain = Math.min(b.s[6], b.s[4] - b.sp);
    await breathe(hero, gain);
    msg.push(`Ai refăcut ${gain} puncte de suflu.`);
  }
  const [, damage, cost, near] = moves[id];
  b.energy -= cost;
  hud();
  if (id === 'rest') {
    await breathe(rival, 10 - b.energy);
    msg.push('Adversarul și-a refăcut tot suflul.');
  } else if (id === 'step' || id === 'back') {
    b.far = id === 'back';
    await Promise.all([walk(hero, b.far), walk(rival, b.far)]);
    msg.push(b.far ? 'Pasărea s-a retras.' : 'Adversarul s-a apropiat.');
  } else {
    b.index++;
    const miss = near && b.far;
    const { hit, block } = await strike(rival, hero, id, damage, i === 4, miss);
    if (miss) msg.push('Lovitura a ratat: ești prea departe.');
    else {
      if (block) msg.push(`Ai blocat ${block} daune.`);
      msg.push(`Ai primit ${hit} daune.`);
      if (!b.hp) return result(rival, hero, msg.join(' '));
      if (hit && id === 'bite') {
        const heal = Math.min(Math.ceil(hit / 2), foes[1][2] - b.enemy);
        await drain(hero, rival, heal);
        msg.push(`Strigoiul a recuperat ${heal} puncte de viață.`);
      }
      if (hit && id === 'root') {
        b.snared = true;
        const trap = effect(
          at(
            hero.x,
            -8,
            rig(
              path('#8e5925', 'M-62 7-77-64-48-26 4-17 73-43 50 0Z') +
                line('#cae66a', 6, 'M-52-54-29-12 37-29 71-56'),
            ),
          ),
        );
        trap.id = 'snare';
        msg.push('Rădăcinile te țin pe loc o tură.');
      }
    }
  }
  if (i === 4) {
    hero.el.classList.remove('blocking');
    await pose(hero, {}, 130);
  }
  if (player.level === 5 && !b.phase && b.enemy < foes[5][2] / 2) {
    b.phase = true;
    b.index = 0;
    rival.el.classList.add('furious');
    await cue(rival, 'Furie!', gold);
    msg.push('Zmeul ridică sceptrul! De acum lovește mai tare și cheamă jarul.');
  }
  b.log = [msg.join(' ')];
  b.turn++;
  plan();
  b.locked = false;
  arena('act' + i);
}
