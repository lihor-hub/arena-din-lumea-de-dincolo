'use strict';
const regions = ['Valea Sânzienelor', 'Codrul de hotar', 'Ținutul de Aramă', 'Lumea de Dincolo'];
const themes = ['village', 'woods', 'fort', 'woods'];
const beyondSites = [
  ['west', 65, 430, '← Spre cetate'],
  ['ford', 480, 430, 'Vadul umbrelor'],
  ['throne', 914, 320, 'Straja porții'],
];
const woodsSites = [
  ['west', 65, 430, '← Spre sat'],
  ['manor', 285, 309, 'Conacul lui Radu'],
  ['spring', 563, 658, 'Izvorul cerbului'],
  ['ruts', 535, 430, 'Răscruce'],
  ['cart', 802, 304, 'Luminișul'],
  ['east', 1035, 430, 'Spre cetate →'],
];
const fortSites = [
  ['west', 65, 430, '← Spre codru'],
  ['fort', 226, 288, 'Cetatea lui Mircea'],
  ['ilinca', 445, 320, 'Foișor'],
  ['plume', 610, 430, 'Trei pene'],
  ['nest', 566, 656, 'Cuibul din Nori'],
  ['ravine', 765, 430, 'Prăpastia Focului'],
  ['gate', 946, 271, 'Poarta de Aramă'],
];
const villageSites = [
  ['toader', 235, 316, 'Casa judelui'],
  ['forge', 485, 315, 'Fierărie'],
  ['shop', 245, 653, 'Prăvălie'],
  ['square', 440, 648, 'Piața satului'],
  ['bridge', 765, 430, 'Podul de Piatră'],
  ['grave', 925, 247, 'Cimitir'],
  ['east', 1040, 430, 'Spre conac →'],
];
let field,
  tickId,
  target,
  keys = new Set();
function sites() {
  return [villageSites, woodsSites, fortSites, beyondSites][player.region];
}
function goal() {
  const r = areaFor(player.q);
  return r > player.region
    ? player.region === 2
      ? 'gate'
      : 'east'
    : r < player.region
      ? 'west'
      : task().at;
}
function randomStream(seed) {
  return () => {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    return seed / 4294967296;
  };
}
function pine(x, y, size) {
  return at(
    x,
    y,
    oval(4, -4, 30, 10, '#203c3059') +
      path('#68392a', 'M-6 0V-44H6V0Z') +
      path(
        '#174f42',
        'M0-102-24-54-14-58-33-31-19-35-41-13Q0-3 40-13L20-34 34-32 14-58 24-54Z',
        'stroke="#183932" stroke-width="3"',
      ) +
      path('#49894f', 'M0-99-22-55-8-61-27-33-7-40-29-17 1-27Z'),
    `scale(${size})`,
  );
}
function cottage(color, forge = false) {
  return rig(
    path('#f4cc8a', 'M-68-104H68V-23H-68Z') +
      path('#9e6142', 'M-75-38H74V-23H-75Z') +
      path('#744831', 'M-54-166H-30V-108H-54Z') +
      path(color, 'M-86-99-13-165 6-166 87-98 80-88-84-88Z') +
      line('#ffcf7c', 5, 'M-72-101 0-154 72-101') +
      path('#56373b', 'M-19-23V-78H19V-23Z') +
      [-44, 44]
        .map((x) =>
          at(x, -62, path('#376375', 'M-13-14H13V14H-13Z') + line('#ffe0a2', 3, 'M0-14V14M-13 0H13')),
        )
        .join('') +
      (forge
        ? path('#ff8027', 'M-13-32-12-60-6-52 3-72 14-44 10-32Z') + path('#ffeb84', 'M-8-32 0-51 8-32Z')
        : ''),
  );
}
function bell() {
  return rig(
    path('#754a32', 'M-52-22V-130H52V-22H36V-112H-36V-22Z') +
      path('#ad452f', 'M-69-126 0-169 69-126Z') +
      path('#f2ae3d', 'M-30-56Q-18-62-20-94Q0-125 20-94Q18-62 30-56Z') +
      line('#fff49c', 5, 'M-16-63H14'),
  );
}
function villager(x, y, color, hat = true) {
  return at(
    x,
    y,
    oval(0, 0, 20, 6, '#38252755') +
      rig(
        path('#42273a', 'M-12 0V-24H12V0H3L0-10-4 0Z') +
          path(color, 'M-18-10-12-38H12L18-10Z') +
          line(gold, 3, 'M-13-18H13') +
          oval(0, -46, 16, 16, '#ffb878') +
          line(ink, 3, 'M-6-46V-43M6-46V-43') +
          path(
            hat ? '#482532' : color,
            hat
              ? 'M-23-51-13-56-10-68H10L14-56 23-51Z'
              : 'M-18-34Q-26-71 0-68Q24-66 18-34L11-50 0-58-12-50Z',
          ),
      ),
  );
}
function neighbors() {
  const smith = at(
    0,
    0,
    villager(0, 0, '#7c3d2c') +
      rig(
        path('#ffe7c0', 'M-12-43 4-36 13-42 9-27 4-21Z') +
          line(ink, 5, 'M11-28 25-41') +
          path('#a7bece', 'M18-55 38-42 32-32 12-45Z'),
      ),
  );
  const woman =
    villager(0, 0, '#ad3350', false) +
    rig(
      line('#71212c', 3, 'M-10-49-4-53M4-53 10-49M-4-38Q0-42 4-38') +
        at(
          10,
          -30,
          joint(
            'point',
            line(ink, 12, 'M0 0H24') +
              line('#ad3350', 8, 'M0 0H24') +
              oval(26, 0, 6, 6, '#efaa6b') +
              line('#efaa6b', 5, 'M27-2H38'),
          ),
        ),
    );
  const flags =
    line('#7d3e2e', 3, 'M213 543Q354 602 516 541') +
    repeat(11, (i) =>
      at(
        224 + i * 28,
        545 + 26 * Math.sin((i * Math.PI) / 10),
        path(['#bb3036', '#ffd256', '#295391'][i % 3], 'M-10 0H10L1 21Z'),
      ),
    );
  return (
    at(427, 322, `<g id="manea">${smith}</g>`) +
    (player.q < 2 ? at(534, 401, `<g id="worried">${woman}</g>`) : player.q >= 5 ? flags : '')
  );
}
function bossFigure(i) {
  return at(0, 0, rig(opponent(i)), 'scale(-.44 .44)');
}
function portal(sealed) {
  return rig(
    path('#ae542c', 'M-71 0V-115L0-164 71-115V0H39V-86Q0-145-39-86V0Z') +
      path(sealed ? '#826659' : '#452342', 'M-39 0V-86Q0-145 39-86V0Z') +
      line(gold, 6, 'M-56-6V-103L0-141 56-103V-6') +
      (sealed
        ? line('#3e3132', 5, 'M-38-37H38M-38-66H38M0-37V0M-13-66V-37')
        : oval(0, -47, 17, 26, '#ffb148')),
  );
}
function wagon() {
  return rig(
    path('#773b2a', 'M-59-63H59L43-21H-45Z') +
      [-30, 30]
        .map(
          (x) =>
            oval(x, -15, 21, 21, '#d99c57') +
            oval(x, -15, 6, 6, '#582e27') +
            oval(x, -71, 25, 24, '#edc68d'),
        )
        .join('') +
      path('#686376', 'M-12-58V-121L10-133 19-58Z') +
      line(gold, 4, 'M-6-88 4-108 11-90Z'),
  );
}
function keep() {
  return rig(
    path('#7b8296', 'M-90-12V-122H90V-12Z') +
      path('#332539', 'M-22-12V-67Q0-98 22-67V-12Z') +
      [-74, 74]
        .map((x) =>
          at(
            x,
            0,
            path('#aca1a0', 'M-26-12V-145H26V-12Z') +
              path('#952d36', 'M-39-139 0-205 39-139Z') +
              line(ink, 10, 'M0-115V-92'),
          ),
        )
        .join('') +
      at(0, -95, bell(), 'scale(.58)'),
  );
}
function siteArt(id) {
  const q = player.q;
  switch (id) {
    case 'toader':
      return cottage('#94392a') + villager(27, 0, '#2f6d85');
    case 'shop':
      return cottage('#266763') + villager(-29, 0, '#b5353d', false);
    case 'forge':
      return (
        cottage('#4c4967', q >= 2) +
        (q >= 2
          ? `<g id="luca">${villager(37, 0, '#d58236')}</g>`
          : line('#ffb377', 7, 'M-23-70 20-32M20-70-23-32'))
      );
    case 'ruts':
      return at(
        0,
        -29,
        repeat(3, (j) => oval(-22 + j * 21, 0, 9, 5, '#66361e')) +
          line('#66361e', 4, 'M-27 14H29M-27 24H29'),
      );
    case 'plume':
      return rig(
        repeat(3, (j) =>
          at(
            0,
            -12,
            path(['#fdd475', '#ad84df', '#eefffd'][j], 'M0 0Q-25-38 0-67Q23-37 0 0Z'),
            `rotate(${(j - 1) * 35})`,
          ),
        ),
      );
    case 'ford':
      return rig(
        path('#845994', 'M-30-10-25-79 0-103 29-78 32-10Z') +
          line('#98ffe0', 6, 'M-19-42Q0-72 19-42M-19-28Q0-58 19-28'),
      );
    case 'throne':
      return portal(false) + (q === 16 ? bossFigure(5) : '');
    case 'manor':
      return (
        at(-37, -6, cottage('#88312b'), 'scale(1.13)') +
        at(63, -18, bell(), 'scale(.75)') +
        villager(11, 0, '#a72f2b') +
        (q >= 10 ? at(-116, -19, wagon(), 'scale(.72)') : '')
      );
    case 'spring':
      return oval(0, -48, 66, 34, '#457973') + oval(0, -53, 47, 19, '#9bede0') + pine(-54, -84, 0.82);
    case 'cart':
      return q >= 9 || q < 7 || needsClue()
        ? pine(0, -30, 0.94)
        : wagon() + (q === 7 ? at(58, 0, bossFigure(2)) : '');
    case 'fort':
      return keep() + villager(15, 0, '#862a6a');
    case 'ilinca':
      return cottage('#405c8a') + (q < 12 ? villager(12, 0, '#844baa', false) : '');
    case 'nest':
      return (
        rig(
          path('#5a4b60', 'M-109-20-67-108 41-136 95-35 47-8Z') +
            oval(0, -62, 86, 36, '#aa6327') +
            line('#ffd677', 8, 'M-73-73 21-45 89-66M-70-50 38-79') +
            oval(-18, -87, 15, 23, ivory) +
            oval(21, -90, 15, 28, ivory),
        ) +
        (q === 12 && !needsClue() ? bossFigure(4) : q === 13 ? at(0, -53, oval(0, 0, 9, 37, gold)) : '')
      );
    case 'ravine':
      return q === 14 ? bossFigure(3) : '';
    case 'gate':
      return portal(player.decision === 'seal');
    case 'square':
      return (
        bell() +
        (q >= 19 ? oval(0, -49, 7, 16, gold) : '') +
        (q >= 5
          ? `<g id="hora">${villager(-63, 3, '#b54644', false)}${villager(54, -4, '#236569')}${villager(11, 10, '#904374', false)}</g>`
          : '')
      );
    case 'bridge':
      return q < 2 ? `<g id="sentry">${bossFigure(0)}</g>` : '';
    case 'grave':
      return (
        [-60, 0, 60]
          .map((x, i) =>
            at(
              x,
              -48 - (i % 2) * 28,
              rig(path('#afafb9', 'M-9 0V-39H-25V-54H-9V-73H9V-54H25V-39H9V0Z')),
            ),
          )
          .join('') + (q === 4 ? bossFigure(1) : '')
      );
    default:
      return at(
        0,
        0,
        rig(
          path('#986038', 'M-6 0V-81H6V0Z') +
            path('#efc178', 'M-46-76H26L48-58 26-40H-46Z') +
            line('#742f24', 5, 'M-24-59H23M11-68 24-59 11-50'),
        ) + (id === 'east' && q < (player.region ? 10 : 6) ? line('#843a22', 9, 'M-15-30H46') : ''),
        id === 'west' ? 'scale(-1 1)' : '',
      );
  }
}
function siteLabel(id, label) {
  if (id === 'forge') return player.q < 2 ? 'Fierărie · închisă' : 'Luca · Fierărie';
  return label;
}
function beyond(rand, trees) {
  let art = path('#24204e', 'M-300-300H1400V1100H-300Z');
  art += repeat(280, () => oval(rand() * 1100, rand() * 800, 2, 2, '#d7c6ff'));
  art += oval(383, 155, 104, 104, '#dca4e5') + oval(351, 117, 95, 95, '#24204e');
  for (const x of [142, 221, 351, 757, 860, 1003]) {
    const y = 520 + rand() * 152;
    art += at(
      x,
      y,
      rig(
        path('#5f487e', 'M-46 6-14-115 0-137 21-80 44 5Z') +
          path('#69bec8', 'M-14-115 0-137 21-80 3-99Z'),
      ),
    );
    trees.push([x, y]);
  }
  art += line('#835580', 76, 'M38 430H910V320') + line('#cb93a1', 61, 'M38 430H910V320');
  art +=
    path('#103568', 'M550-200H709V1100H550Z') +
    repeat(31, (j) => line('#397faa', 4, `M553 ${j * 27}q35-16 74 0t80 0`));
  if (!needsClue()) art += repeat(4, (j) => rig(oval(567 + 41 * j, 430, 23, 36, '#98ffe0')));
  return art;
}
function ground(nodes, trees) {
  const rand = randomStream(6137 + player.region);
  const r = player.region;
  if (r === 3) return beyond(rand, trees);
  let art = path(['#88ac59', '#56835a', '#ae9a69'][r], 'M-300-300H1400V1100H-300Z');
  art += repeat(530, () =>
    at(
      Math.floor(rand() * 1100),
      Math.floor(rand() * 800),
      rand() > 0.24 ? line('#638e48', 2, 'M-5-6 0 0 4-8') : oval(0, 0, 3, 3, '#ffe381'),
    ),
  );
  const road = (d) => line('#9a8547', 74, d) + line('#efd091', 66, d) + line('#e6bb76', 44, d);
  art += road('M55 430H1090');
  for (const [, x, y] of nodes)
    if (y !== 430 && !(r === 2 && x === 566 && (player.q < 12 || (player.q === 12 && needsClue())))) {
      const bend = x < 400 ? -12 : 10;
      art += road(
        y < 430
          ? `M${x} 430Q${x + bend} ${(430 + y) / 2} ${x} ${y}`
          : `M${x + 97} 430 Q${x + 98 + bend} 465 ${x + 98} ${y - 20} Q${x + 98} ${y + 34} ${x} ${y + 34}`,
      );
    }
  if (r === 0)
    art +=
      path('#2b93a1', 'M695 0H835V800H695Z') +
      repeat(42, (j) => line('#84d5cb', 3, `M${703 + rand() * 96} ${18 * j}l22 4`));
  if (r === 2)
    art +=
      path('#531e2b', 'M695 0H835V800H695Z') +
      repeat(17, (j) =>
        at(
          765,
          j * 50,
          path('#ed5328', 'M-66 0-23-41 4-10 53-64 66 0 32 22 3 6-37 34Z') +
            line(gold, 7, 'M-51-1-20-12 23 10 54-22'),
        ),
      );
  if (r === 1 && player.q < 9) {
    art += line('#966238', 5, 'M286 349V421H535M302 350V441H535');
    if ((player.q === 7 && !needsClue()) || player.q === 8)
      art += line('#70442a', 6, 'M535 421H790V348M535 441H807V348');
  }
  if (r === 2 && player.q === 12 && !needsClue())
    art += repeat(8, (j) => at(652 + j * 2, 435 + j * 23, path(ivory, 'M-9-9Q13-13 9 10L0 0-6 7Z')));
  if (r !== 1)
    art += rig(
      path('#928075', 'M668 360H862V500H668Z') +
        repeat(6, (j) => at(672 + 31 * j, 378, path('#e3ba89', 'M0 0H29V104H0Z'))) +
        line('#5c4240', 11, 'M673 368H857M673 492H857'),
    );
  if (r === 2 && player.q < 14) art += line('#361922', 17, 'M696 372V489');
  if (player.q === 1) art += repeat(9, (j) => oval(481 + j * 22, 430 + (j % 2) * 10, 8, 4, '#93502f'));
  for (let i = 0; i < (r === 1 ? 550 : 240); i++) {
    const x = Math.floor(rand() * 1100),
      y = Math.floor(rand() * 800);
    if (
      Math.abs(y - 430) < 105 ||
      (r !== 1 && Math.abs(x - 765) < 92) ||
      nodes.some(
        ([, nx, ny]) =>
          Math.abs(nx - x) < 119 && y >= Math.min(ny - 183, 430) && y <= Math.max(ny + 86, 430),
      ) ||
      trees.some(([a, b]) => Math.hypot(a - x, b - y) < 49)
    )
      continue;
    trees.push([x, y]);
    art += pine(x, y, 0.62 + rand() * 0.45);
  }
  return art;
}
function makeMap() {
  const nodes = sites(),
    trees = [],
    base = ground(nodes, trees);
  const landmarks = nodes
    .map(([id, x, y, label]) => {
      const text = siteLabel(id, label),
        w = text.length * 8.2 + 18;
      return at(
        x,
        y,
        siteArt(id) +
          `<g transform="translate(${id === 'east' ? -17 : id === 'west' ? 17 : 0} 0)"><rect x="${-w / 2}" y="11" width="${w}" height="25" rx="8" fill="#35202a" stroke="${goal() === id ? gold : '#965c35'}" stroke-width="2"/><text text-anchor="middle" y="29" fill="${id === goal() ? gold : ivory}" font-family="Georgia" font-size="16" font-weight="bold">${text}</text></g>` +
          (id === goal()
            ? `<g class="mark">${path(gold, 'M-20-5 0 10 20-5 0-36Z', 'stroke="#542330" stroke-width="3"')}<text font-size="27" font-weight="900" text-anchor="middle" fill="#462131">!</text></g>`
            : ''),
      );
    })
    .join('');
  const companion =
    player.q === 9
      ? at(-71, 3, wagon(), 'scale(.65)')
      : player.q >= 12
        ? villager(-47, 1, '#844baa', false)
        : '';
  return {
    nodes,
    trees,
    html: `<svg class="land" viewBox="0 0 1100 800" aria-hidden="true">${base}${landmarks}${player.region === 0 ? neighbors() : ''}<g id="walker">${companion}<g id="facing">${oval(0, 0, 35, 8, '#25151c66')}${at(0, 0, rig(person(player.style, player.gear)), 'scale(.36)')}</g></g></svg>`,
  };
}
function canStand(x, y) {
  if (x < 38 || x > 1064 || y < 78 || y > 761) return false;
  if (player.region === 3 && x > 540 && x < 720 && (needsClue() || Math.abs(y - 430) > 29))
    return false;
  if ((player.region === 0 || player.region === 2) && x > 688 && x < 842 && Math.abs(y - 430) > 45)
    return false;
  if ((player.q < 2 || (player.region === 2 && player.q === 14)) && x > 704) return false;
  if (player.region === 2 && player.q < 14 && x > 679) return false;
  if (
    field.nodes.some(([, nx, ny]) => ny !== 430 && Math.abs(nx - x) < 78 && y < ny - 14 && y > ny - 140)
  )
    return false;
  return !field.trees.some(([tx, ty]) => Math.abs(tx - x) < 17 && Math.abs(ty - y) < 18);
}
const dirs = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] };
const shortcuts = { a: 'ArrowLeft', d: 'ArrowRight', w: 'ArrowUp', s: 'ArrowDown' };
function stopWalk() {
  cancelAnimationFrame(tickId);
  keys.clear();
  field = null;
  target = null;
  game.classList.remove('exploring');
}
function react(x, y) {
  if (player.region !== 0) return;
  const smith = $('#manea');
  smith.classList.toggle('watching', Math.hypot(x - 427, y - 322) < 165);
  smith.classList.toggle('leftward', x < 427);
  $('#worried')?.classList.toggle('pointing', Math.hypot(x - 534, y - 401) < 190);
  const sentry = $('#sentry');
  if (sentry) {
    const near = Math.hypot(x - 765, y - 430) < 185;
    if (near && !sentry.classList.contains('alert')) sound('notice');
    sentry.classList.toggle('alert', near);
  }
}
function paint() {
  const { x, y } = player,
    { width: w, height: h } = field.viewport.getBoundingClientRect();
  const z = Math.max(0.77, Math.min(1.35, Math.max(w / 1100, h / 800)));
  const offset = (v, size, max) =>
    Math.round(
      size > max * z ? (size - max * z) / 2 : Math.min(0, Math.max(size - max * z, size / 2 - v * z)),
    );
  field.map.style.transform = `translate(${offset(x, w, 1100)}px,${offset(y, h, 800)}px) scale(${z})`;
  transform(field.walker, `translate(${x} ${y})`);
  react(x, y);
  const dist = ([, a, b]) => Math.hypot(a - x, b - y);
  const near = field.nodes.filter((n) => dist(n) < 86).sort((a, b) => dist(a) - dist(b))[0];
  target = near?.[0];
  const objective = field.nodes.find((n) => n[0] === goal());
  const [, gx, gy] = objective;
  // Approach southern doors from the open lane beside the building, not through its roof.
  const viaRoad = Math.abs(gx - x) > 120 && Math.abs(y - 430) > 38;
  const viaLane = gy > 500 && y < gy - 28;
  const angle = viaRoad ? Math.atan2(430 - y, 0) : Math.atan2(gy - y, gx + (viaLane ? 98 : 0) - x);
  $('#needle').style.transform = `rotate(${angle}rad)`;
  $('#use').disabled = !near;
  $('#use').textContent = near ? 'E · ' + siteLabel(near[0], near[3]) : 'E · Interacțiune';
}
function faceTravel(dx, dy) {
  const facing = field.facing;
  const direction = dx ? (dx < 0 ? 'left' : 'right') : dy < 0 ? 'up' : 'down';
  if (facing.dataset.direction === direction) return;
  facing.dataset.direction = direction;
  transform(facing, `scale(${dx < 0 ? -1 : 1} 1)`);
  if (!reduced.matches) facing.animate([{ scale: '.84 1.03' }, { scale: '1 1' }], { duration: 110 });
}
// Each planted foot moves opposite the measured displacement for half a stride.
function stride(dx, dy) {
  const distance = Math.hypot(dx, dy);
  const cycle = dx ? 64 : 40;
  if (distance) field.travel = (field.travel + distance / cycle) % 1;
  field.walker.classList.toggle('walking', !!distance);
  for (const [i, leg] of field.legs.entries()) {
    if (!distance || reduced.matches) {
      leg.removeAttribute('transform');
      continue;
    }
    const t = (field.travel + i * 0.5) % 1;
    const offset = ((t < 0.5 ? 0.25 - t : t - 0.75) * cycle) / 0.36;
    const lift = t < 0.5 ? 0 : Math.sin((t - 0.5) * Math.PI * 2) * 15;
    const shift = (offset * Math.abs(dx)) / distance,
      rise = (offset * dy) / distance - lift;
    transform(leg, `matrix(1 0 ${shift / 66} ${1 + rise / 66} ${shift} ${rise})`);
  }
  if (distance && !reduced.matches)
    transform(
      field.body,
      `translate(0 ${-7 * Math.abs(Math.sin(field.travel * Math.PI * 2))}) rotate(${Math.sin(field.travel * Math.PI * 2) * 3} 0 -70)`,
    );
  else field.body.removeAttribute('transform');
}
function move(now) {
  if (!field) return;
  const dt = Math.min(0.05, (now - field.time) / 1000);
  field.time = now;
  let dx = 0,
    dy = 0;
  for (const k of keys) {
    dx += dirs[k][0];
    dy += dirs[k][1];
  }
  const length = Math.hypot(dx, dy);
  const oldX = player.x,
    oldY = player.y;
  if (length) {
    faceTravel(dx, dy);
    const step = (dt * 182) / length,
      x = player.x + dx * step,
      y = player.y + dy * step;
    if (canStand(x, player.y)) player.x = x;
    if (canStand(player.x, y)) player.y = y;
    if (player.x !== oldX || player.y !== oldY) paint();
  }
  const moved = oldX !== player.x || oldY !== player.y;
  if (moved || field.moving) stride(player.x - oldX, player.y - oldY);
  if (!moved && field.moving) save();
  field.moving = moved;
  tickId = requestAnimationFrame(move);
}
function world() {
  music(themes[player.region]);
  const map = makeMap();
  display(
    `<section class="valley"><header><span id="needle">➤</span><div><small>${regions[player.region]}</small><b>${task().title}</b></div>${button('journal', 'Jurnal' + (player.points ? ' +' + player.points : ''))}<button data-id="settings" aria-label="Sunet">♫</button></header><div class="viewport ${player.q === 4 ? 'dusk' : ''}">${map.html}</div><footer><div class="pad">${Object.keys(
      dirs,
    )
      .map(
        (k, j) =>
          `<button data-dir="${k}" aria-label="${['Stânga', 'Dreapta', 'Sus', 'Jos'][j]}">${['←', '→', '↑', '↓'][j]}</button>`,
      )
      .join(
        '',
      )}</div><span>WASD sau săgeți · E pentru interacțiune</span><button class="primary" id="use" data-id="use"></button></footer></section>`,
  );
  game.classList.add('exploring');
  field = {
    ...map,
    map: $('.land'),
    viewport: $('.viewport'),
    walker: $('#walker'),
    facing: $('#facing'),
    body: $('#walker .body'),
    travel: 0,
    legs: [$('#walker .frontLeg'), $('#walker .backLeg')],
    time: performance.now(),
  };
  if (!canStand(player.x, player.y)) Object.assign(player, { x: 365, y: 430 });
  for (const b of document.querySelectorAll('[data-dir]')) {
    b.onpointerdown = (e) => {
      e.preventDefault();
      b.setPointerCapture(e.pointerId);
      keys.add(b.dataset.dir);
    };
    b.onpointerup = b.onpointercancel = b.onlostpointercapture = () => keys.delete(b.dataset.dir);
  }
  paint();
  save();
  tickId = requestAnimationFrame(move);
}
function use() {
  if (field && target) {
    save();
    interact(target);
  }
}
window.addEventListener('keydown', (e) => {
  if (!field || e.ctrlKey || e.altKey || e.metaKey) return;
  const k = shortcuts[e.key.toLowerCase()] || e.key;
  if (dirs[k]) {
    e.preventDefault();
    if (!e.repeat) keys.add(k);
  }
  if (!e.repeat && e.key.toLowerCase() === 'e') use();
  if (!e.repeat && e.key.toLowerCase() === 'j') journal();
});
window.addEventListener('keyup', (e) => keys.delete(shortcuts[e.key.toLowerCase()] || e.key));
window.addEventListener('resize', () => {
  if (field) paint();
});
window.addEventListener('blur', () => keys.clear());
window.addEventListener('pagehide', () => {
  if (field) save();
});
