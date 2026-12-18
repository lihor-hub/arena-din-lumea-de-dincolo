'use strict';
const game = document.querySelector('#game');
const key = 'arena-dincolo-1';
const styles = ['Voinic', 'Arcaș', 'Descântător'];
const bonuses = [
  '+20 viață și +4 daune la ambele lovituri de aproape.',
  '+6 daune la atacul de la distanță.',
  '+3 la refacerea suflului și +6 la apărare.',
];
const attributes = ['Putere', 'Agilitate', 'Rezistență'];
const effects = ['+2 daune de aproape', '+2 daune de la distanță', '+10 viață și +1 suflu maxim'];
const slots = ['Armă', 'Armură', 'Talisman'];
// Name, cost, melee, ranged, life, block, recovery
const items = [
  ['Cuțit de drum', 0, 1, 0, 0, 0, 0],
  ['Cojoc de lână', 0, 0, 0, 5, 0, 0],
  ['Fir de busuioc', 0, 0, 0, 0, 1, 0],
  ['Paloșul zorilor', 20, 5, 0, 0, 0, 0],
  ['Zaua de Rouă', 25, 0, 0, 15, 2, 0],
  ['Nodul Ielelor', 15, 0, 0, 0, 2, 2],
  ['Arcul de Alun', 20, 0, 5, 0, 0, 0],
  ['Platoșa de Jar', 45, 0, 0, 25, 3, 0],
  ['Colț de Lup', 30, 2, 2, 0, 0, 0],
];
const foes = [
  [
    'Zmeul cel Tânăr',
    'Podul de Piatră',
    54,
    'La amurg, în noaptea de Sânziene, treci un pod și auzi râul curgând în sus. Ai intrat în Lumea de Dincolo. Un zmeu își potrivește coiful prea mare. „Tata zice că nu pot păzi nici măcar un pod. Hai să vedem!”',
  ],
  [
    'Strigoiul',
    'Cimitirul Vechi',
    71,
    'O candelă pâlpâie între cruci. „De-un veac n-am simțit căldura verii”, șoptește strigoiul. „Dă-mi o bătaie din inima ta și te las să treci.” Degetele lui caută pulsul de la încheietura ta.',
  ],
  [
    'Muma Pădurii',
    'Codrul Întunecat',
    85,
    'Pe o cioată, o bătrână coase la loc scoarța unui brad. „Știu eu ce faceți voi cu lemnul meu. Poduri, porți, sicrie… Pe aici nu mai trece niciun topor!” Pământul se umflă sub tălpi.',
  ],
  [
    'Balaurul cu Trei Capete',
    'Prăpastia Focului',
    103,
    '„Să treacă!” „Să plece!” „Să cânte!” Cele trei capete nu se înțeleg decât într-o singură privință: nimeni nu le va mai fura ouăle de jăratic. O coadă cât un trunchi de stejar se ridică peste hău.',
  ],
  [
    'Zgripțuroaica',
    'Cuibul din Nori',
    110,
    'În cuib, printre pene, vezi clopotul din satul tău. „Îl țin aici ca să nu mai vestească dimineața. Puii abia mi-au adormit!” Dintr-o bătaie de aripi, pasărea stârnește furtuna.',
  ],
  [
    'Zmeul cel Bătrân',
    'Curtea de Aramă',
    145,
    'Bătrânul îți întinde cheia porții. „Am fost și eu călător. Dacă pleci, cine rămâne să țină noaptea în frâu?” Își închide pumnul peste cheie. „Arată-mi că poți deschide poarta fără să rupi zăvorul.”',
  ],
];
const repeat = (n, fn) => Array.from({ length: n }, (_, i) => fn(i)).join('');
const trim = `<div class="trim" aria-hidden="true"><svg viewBox="0 0 90 26" fill="currentColor">${repeat(5, (i) => `<path transform="translate(${9 + i * 18} 13) scale(${i === 2 ? 1 : 0.6})" d="M0-12 4-5 10-7 7 0 10 7 4 5 0 12-4 5-10 7-7 0-10-7-4-5Z M0-5-4 0 0 5 4 0Z" fill-rule="evenodd"/>`)}</svg></div>`;
const tree = `<path id="fir" d="M0 0-9 30-4 27-19 53-10 49-28 79-15 74-36 106-19 101-44 133-26 128-51 162-6 153-5 184H5L6 153 48 164 25 128 42 135 20 99 34 107 14 71 27 81 10 48 18 54 4 26 9 31Z"/>`;
function forest(n, y, color, scale) {
  return `<g fill="${color}">${repeat(n, (i) => `<use href="#fir" transform="translate(${(1200 * i) / n} ${y + 21 * Math.sin(i * 54)}) scale(${scale * (1 + 0.24 * Math.cos(i * 13))})"/>`)}</g>`;
}
function tower(x, y, s) {
  return `<g transform="translate(${x} ${y}) scale(${s})"><path fill="#132735" d="M-24 220V0H24V220Z"/><path fill="#30404b" d="M-24 0H-6V220H-24Z"/><path fill="#0c202a" d="M-36 3-17-25 0-114 17-25 36 3Z"/><path fill="#964438" d="M0-112V-140L40-133 0-124Z"/><path fill="#ffbc60" d="M-15 38V18L-12 13-9 18V38ZM5 38V18L8 13 11 18V38ZM-14 80V62H-9V80Z"/></g>`;
}
const traveler = `<g stroke="#140f17" stroke-linejoin="round" stroke-width="3">
<path fill="#1a1922" d="M-24-74-33-10-48 1H-17L-2-58 13-10 9 1H43L29-10 22-81Z"/>
<path fill="#503336" d="M-26-135Q5-169 30-129L47-81 32-76 21-105 32-49-32-53Z"/>
<path fill="#bd8a55" d="M-26-95 27-100 28-90-27-85Z"/>
<path fill="#d5d4bd" d="M40-78 102-8 92-10 34-72Z"/><path stroke="#d7a157" stroke-width="6" d="M29-58 56-82"/>
<path fill="#261e26" d="M-17-146Q-24-184 4-184Q26-182 22-153L13-137Z"/>
<path fill="#a52422" d="M27-137Q9-156-22-144C-49-134-59-94-109-87L-91-80Q-123-56-153-63C-105-22-68-65-43-42L-55-27Q-4-29 5-83Z"/>
<path fill="#e34c2d" stroke="none" d="M24-139Q-14-151-35-123L-76-88-32-109-63-70-16-112-28-70Z"/>
<path fill="none" stroke="#e1ab60" d="M-132-54Q-97-45-72-54L-42-49M-16-172Q6-199 21-162M28-133 46-88"/></g>`;
function landscape() {
  return `<svg class="world" viewBox="0 0 1200 800" preserveAspectRatio="xMaxYMid slice" aria-hidden="true">
 <defs>${tree}<linearGradient id="sky" x2="0" y2="1"><stop stop-color="#06172b"/><stop offset=".38" stop-color="#266074"/><stop offset=".61" stop-color="#f2a56d"/><stop offset="1" stop-color="#153c49"/></linearGradient><radialGradient id="halo"><stop stop-color="#ffe4a8" stop-opacity=".6"/><stop offset="1" stop-color="#ffd891" stop-opacity="0"/></radialGradient><filter id="paper"><feTurbulence baseFrequency=".53" numOctaves="3" stitchTiles="stitch"/></filter></defs>
 <path fill="url(#sky)" d="M0 0H1200V800H0Z"/>
 ${repeat(110, (i) => `<circle cx="${(i * 617) % 1200}" cy="${(i * i * 31) % 328}" r="${(i % 5) * 0.39 + 0.4}" fill="#ffe8ae"/>`)}
 <circle cx="929" cy="242" r="309" fill="url(#halo)"/><circle cx="929" cy="242" r="125" fill="#ffdf99"/><circle cx="929" cy="242" r="133" fill="none" stroke="#ffdf99" opacity=".55"/>
 <path fill="#ffdfa0" opacity=".46" d="M537 286 741 264 802 268 964 281ZM988 212 1112 193 1200 195V211Z"/>
 <path fill="#526071" d="M0 358 470 199 615 366 742 298 913 441 1132 294 1200 344V540H0Z"/>
 <path fill="#29485b" d="M0 395 380 280 690 451 772 409 850 471 1120 355 1200 416V550H0Z"/>
 ${tower(934, 254, 1.08)}${tower(987, 298, 0.8)}${tower(876, 312, 0.72)}${tower(905, 338, 0.83)}${tower(1026, 341, 0.57)}
 <path fill="#102532" d="M798 449 855 366 899 386 950 345 1060 384 1136 512 1200 589 716 568Z"/>
 <path fill="#183a44" d="M0 410 540 421 775 532 1200 449V800H0Z"/>
 ${forest(93, 477, '#173440', 0.58)}
 <path fill="#62878a" d="M695 551 992 545 846 577 1082 622 719 624 828 586Z"/>
 ${repeat(16, (i) => `<path stroke="#ffca7b" opacity=".65" d="M${852 + Math.sin(i) * 43} ${551 + i * 4}h${12 + i * 2}"/>`)}
 ${forest(52, 583, '#0c2731', 1)}
 <g fill="#071d26"><use href="#fir" transform="translate(1190 41) scale(4.5)"/><use href="#fir" transform="translate(1104 319) scale(2.4)"/><use href="#fir" transform="translate(614 310) scale(2.7)"/><use href="#fir" transform="translate(132 85) scale(4)"/></g>
 <path fill="#081821" d="M0 690 588 664 760 628 797 606 887 595 959 612 984 644 949 659 1062 729 1200 701V800H0Z"/>
 <path fill="#55504a" d="M747 642 802 610 887 595 961 614 846 614Z"/><g transform="translate(870 604) scale(.98)">${traveler}</g>
 ${repeat(44, (i) => `<circle fill="#ffb84e" cx="${(i * 743) % 1200}" cy="${610 + ((i * i) % 189)}" r="${(i % 3) + 0.6}"/>`)}
 <path filter="url(#paper)" opacity=".09" d="M0 0H1200V800H0Z"/></svg><div class="veil"></div>`;
}
function stage(i, far) {
  const scenery = [
    `<path fill="#335669" d="M0 197 160 60 290 160 430 84 680 190 840 70 1000 178V250H0Z"/><path stroke="#908476" stroke-width="56" stroke-dasharray="45 5" d="M0 235H1000"/>`,
    repeat(
      11,
      (j) =>
        `<path fill="#172331" transform="translate(${j * 101} 227) rotate(${10 * Math.sin(j)})" d="M-9 0V-63H-31V-80H-9V-101H9V-80H31V-63H9V0Z"/>`,
    ),
    forest(24, 7, '#102b28', 1.65),
    repeat(
      12,
      (j) =>
        `<path transform="translate(${j * 87} 229)" fill="#ff8e31" d="M0 0-46-27-33-97-15-39 14-137 26-59 46-86 36 0Z"/>`,
    ),
    repeat(
      17,
      (j) =>
        `<ellipse cx="${(j * 277) % 1000}" cy="${120 + j * 8}" rx="156" ry="45" fill="#fff4df" opacity=".55"/>`,
    ),
    repeat(
      8,
      (j) =>
        `<path fill="#632e23" stroke="#d1944f" stroke-width="5" transform="translate(${j * 148} 0)" d="M0 240V0H148V240H129V111Q129 50 74 35Q19 50 19 111V240Z"/>`,
    ),
  ];
  const horned = `<path d="M-30-128-61-192-27-167 0-184 27-167 61-192 30-128 67-99 39-66 47-5H11L0-56-14-5H-49L-39-69-75-86Z"/><path stroke="#f3be69" d="M-43-103 0-66 45-103M-39-83 0-51 39-83"/><path fill="#ac6635" d="M-36-166 0-187 36-166 6-154 0-130-6-154Z"/><path fill="#e4ab58" d="M-44-66 0-52 44-66 41-54 0-40-41-54Z"/><path fill="#92231a" d="M0-73 12-60 0-47-12-60Z"/>`;
  const monsters = [
    horned,
    `<path d="M-27-132Q-32-186 0-185Q33-183 26-132L84-152 36-96 75-8 26-28 3 0-26-24-77-4-31-97-88-157Z"/>`,
    `<path d="M-12-125-61-135-36-146Q-47-218 27-167L36-129Q95-96 52-56L76-3H-66L-22-86-88-65-84-83Z"/><path fill="none" stroke-width="9" d="M-78 0-86-151-68-174-96-192"/>`,
    `<ellipse cy="-45" rx="86" ry="45"/>${repeat(3, (j) => `<g transform="translate(${(j - 1) * 63} ${j === 1 ? -35 : 0})"><path d="M-24-25Q11-113-34-124L-54-130-19-162 25-181 14-146Q64-111 21-23Z"/><circle cx="-15" cy="-148" r="5" fill="gold"/></g>`)}`,
    `<path d="M-26-112-115-196-101-112-82-132-75-71-48-84-5-5 41-76 89-62 76-94 121-136 98-133 121-201 28-111 19-175-23-167-58-130Z"/><path fill="#df9443" d="M-27-154-58-130-9-132Z"/>`,
    horned +
      `<path fill="#ce7d31" d="M-29-167-32-209-9-187 0-215 12-187 37-209 29-167Z"/><path stroke-width="12" d="M-61-4-79-175"/><circle cx="-79" cy="-177" r="20"/>`,
  ];
  return `<div class="stage"><svg viewBox="0 0 1000 260" preserveAspectRatio="none" aria-hidden="true"><defs><linearGradient id="dusk" x2="0" y2="1"><stop stop-color="${['#17364c', '#191832', '#052521', '#431226', '#314b89', '#4a1820'][i]}"/><stop offset="1" stop-color="${['#ffd495', '#a782ab', '#80af73', '#e74e21', '#ffa272', '#f5b550'][i]}"/></linearGradient></defs><path fill="url(#dusk)" d="M0 0H1000V260H0Z"/><circle cx="620" cy="83" r="63" fill="#ffedaf"/>${scenery[i]}<path fill="#251e22" d="M0 223H1000V260H0Z"/><g transform="translate(${far ? 258 : 397} 230)">${traveler}</g><g transform="translate(${far ? 742 : 603} 230)" fill="${['#253756', '#2a1225', '#38341b', '#80281d', '#24203c', '#582131'][i]}" stroke="#150f19" stroke-width="4">${monsters[i]}${i === 3 ? '' : '<path stroke="#ffcf5c" stroke-width="6" d="M-23-150l13 5M6-145l11-6"/>'}</g></svg><b>${far ? 'Departe' : 'Aproape'}</b></div>`;
}

let player,
  battle,
  selected = 0,
  lastTurn = -Infinity;
const inRange = (v, max) => Number.isInteger(v) && v >= 0 && v <= max;
function valid(p) {
  return (
    p &&
    typeof p.name === 'string' &&
    p.name.trim() &&
    p.name.length <= 24 &&
    inRange(p.style, 2) &&
    inRange(p.level, 6) &&
    inRange(p.points, 6) &&
    Array.isArray(p.stats) &&
    p.stats.length === 3 &&
    p.stats.every((x) => inRange(x, 6)) &&
    p.stats.reduce((a, b) => a + b, p.points) === p.level &&
    Array.isArray(p.owned) &&
    p.owned.every((x) => inRange(x, items.length - 1)) &&
    new Set(p.owned).size === p.owned.length &&
    [0, 1, 2].every((x) => p.owned.includes(x)) &&
    Array.isArray(p.gear) &&
    p.gear.length === 3 &&
    p.gear.every((x, j) => p.owned.includes(x) && x % 3 === j) &&
    p.gold >= 0 &&
    p.gold === p.level * 25 - p.owned.reduce((sum, id) => sum + items[id][1], 0)
  );
}
function save() {
  try {
    localStorage.setItem(key, JSON.stringify(player));
  } catch {
    document.querySelector('#warning').hidden = false;
  }
}
function load() {
  try {
    const raw = localStorage.getItem(key);
    localStorage.setItem(key + '-test', '1');
    localStorage.removeItem(key + '-test');
    if (raw) {
      try {
        const p = JSON.parse(raw);
        if (valid(p)) return p;
      } catch {
        /* Ignore corrupted saves. */
      }
    }
  } catch {
    document.querySelector('#warning').hidden = false;
  }
}
function stats(gear = player.gear) {
  const add = (k) => gear.reduce((n, id) => n + items[id][k], 0);
  const [power, aim, endurance] = player.stats;
  const quick = 11 + power * 2 + add(2) + (player.style === 0 ? 4 : 0);
  return [
    quick,
    quick + 11,
    8 + aim * 2 + add(3) + (player.style === 1 ? 6 : 0),
    85 + endurance * 10 + add(4) + (player.style === 0 ? 20 : 0),
    10 + endurance,
    17 + add(5) + (player.style === 2 ? 6 : 0),
    6 + add(6) + (player.style === 2 ? 3 : 0),
  ];
}
const labels = [
  'Atac',
  'Lovitură grea',
  'Atac de la distanță',
  'Viață',
  'Suflu',
  'Apărare',
  'Refacere',
];
const button = (id, label, primary = false, disabled = false) =>
  `<button data-id="${id}" ${primary ? 'class="primary"' : ''} ${disabled ? 'disabled' : ''}>${label}</button>`;
function display(html, focus) {
  const root = document.querySelector('#screen');
  game.classList.toggle('duel', !!battle);
  root.innerHTML = html;
  if (!focus) {
    game.focus({ preventScroll: true });
    window.scrollTo(0, 0);
  } else
    (
      root.querySelector(`[data-id="${focus}"]:not(:disabled)`) ||
      root.querySelector('button:not(:disabled)')
    )?.focus({ preventScroll: true });
}
function panel(tag, title, body, actions) {
  display(
    `<section class="panel">${trim}<div class="eyebrow">${tag}</div><h2>${title}</h2>${body}<div class="row">${actions}</div></section>`,
  );
}
function title() {
  display(
    `<section class="title"><div class="eyebrow">✦ &nbsp; Noaptea de Sânziene &nbsp; ✦</div><h1>Arena<span>din Lumea de Dincolo</span></h1>${trim}${player ? button('resume', 'Continuă', true) : ''}${button('new', 'Joc nou', !player)}</section>`,
  );
}
function create() {
  panel(
    'Începutul poveștii',
    'Alege-ți calea',
    `<form id="create"><label>Numele tău<input name="hero" maxlength="24" required pattern=".*\\S.*" placeholder="Numele călătorului" autocomplete="off"></label><div class="choices">${styles.map((s, i) => `<button type="button" data-id="style${i}" aria-pressed="${i === selected}">${s}<small>${bonuses[i]}</small></button>`).join('')}</div></form>`,
    button('title', 'Înapoi') + '<button form="create" class="primary">Pornește la drum</button>',
  );
  document.querySelector('input').focus();
}
function scene() {
  const [name, place, , story] = foes[player.level];
  panel(
    `Duelul ${player.level + 1} din 6 · ${place}`,
    name,
    `<p>${story}</p>`,
    button('camp', 'În tabără') + button('fight', 'Începe duelul', true),
  );
}
function camp(focus) {
  const current = stats();
  const shop = items
    .map(([name, price], id) => {
      const owned = player.owned.includes(id),
        slot = id % 3,
        active = player.gear[slot] === id;
      const gear = player.gear.slice();
      gear[slot] = id;
      const diff = stats(gear)
        .map((v, j) =>
          v === current[j] ? '' : `${labels[j]} ${v > current[j] ? '+' : ''}${v - current[j]}`,
        )
        .filter(Boolean)
        .join(' · ');
      return `<article><small>${slots[slot]}</small><b>${name}</b><small>${diff || 'În uz'}</small>${button('item' + id, active ? 'Echipat' : owned ? 'Echipează' : `Cumpără · ${price} galbeni`, false, active || (!owned && price > player.gold))}</article>`;
    })
    .join('');
  display(
    `<section class="panel camp"><div class="eyebrow">Tabăra · Duelul ${player.level + 1} din 6</div><h2>Urmează: ${foes[player.level][0]}</h2><div class="wallet"><strong id="name"></strong> · ${styles[player.style]} · ${player.gold} galbeni · Puncte libere: ${player.points}</div><div class="row">${button('scene', 'Spre arenă', true)}${button('title', 'Meniu')}</div><h3>Echipament</h3>${player.gear.map((id) => items[id][0]).join(' · ')}<h3>Însușiri</h3>${current.map((v, j) => `${labels[j]}: ${v}`).join(' · ')}<div class="grid">${attributes.map((a, j) => button('stat' + j, `${a}: ${player.stats[j]}<small>${effects[j]}</small>`, false, !player.points)).join('')}</div><h3>La negustor</h3>Prețul include echiparea. Schimbările sunt față de ce porți acum.<div class="grid">${shop}</div></section>`,
    focus,
  );
  document.querySelector('#name').textContent = player.name;
}
function ending() {
  panel(
    'Șase peceți desfăcute',
    'Acasă, în zori',
    `<p>În loc să răsucești cheia, o strecori între limbile clopotului. La prima bătaie, poarta se deschide singură. Bătrânul îți ia brațul și trece și el.</p><p>Pe podul din sat miroase a sânziene. În urma voastră, zmeul cel tânăr pune coiful deoparte și aleargă să-și ajungă tatăl din urmă.</p><b>${player.gold} galbeni · Puncte libere: ${player.points}</b>`,
    button('title', 'Meniu') + button('new', 'Joc nou', true),
  );
}

// Move: description, damage, stamina cost, close range only
const moves = {
  step: ['Se apropie', 0, 0],
  back: ['Se retrage în zbor', 0, 1],
  rest: ['Își reface suflul', 0, 0],
  hit: ['Lovește cu buzduganul', 12, 3, true],
  slam: ['Ridică buzduganul pentru o lovitură grea', 24, 5, true],
  bite: ['Îți soarbe viața și se vindecă din daunele provocate', 19, 4, true],
  claw: ['Atacă cu ghearele', 15, 3, true],
  root: ['Cheamă rădăcini: dacă te rănesc, nu te poți mișca o tură', 9, 3],
  thorn: ['Aruncă spini', 14, 3],
  sweep: ['Mătură pământul cu coada', 35, 5, true],
  fire: ['Scuipă foc', 16, 3],
  feather: ['Aruncă pene de oțel', 17, 3],
  storm: ['Stârnește o furtună', 26, 5],
  iron: ['Lovește cu sceptrul', 20, 3, true],
  bolt: ['Aruncă un fulger', 18, 3],
  rage: ['Izbește cu ambele brațe', 42, 5, true],
  sun: ['Cheamă ploaia de jar', 24, 4],
};
const patterns = [
  ['hit', 'slam', 'hit'],
  ['claw', 'bite', 'bite'],
  ['root', 'slam', 'thorn'],
  ['sweep', 'fire', 'sweep'],
  ['feather', 'storm', 'feather'],
  ['iron', 'slam', 'bolt'],
  ['rage', 'sun', 'rage'],
];
function plan() {
  const b = battle,
    i = player.level;
  const pattern = patterns[b.phase ? 6 : i];
  let move = pattern[b.index % pattern.length];
  if (i === 4 && !b.far) move = 'back';
  else if (b.far && moves[move][3]) move = 'step';
  b.intent = b.energy < moves[move][2] ? 'rest' : move;
}
function start() {
  const [, , hp] = foes[player.level],
    s = stats();
  battle = {
    hp: s[3],
    sp: s[4],
    enemy: hp,
    energy: 10,
    far: false,
    phase: false,
    snared: false,
    index: 0,
    turn: 1,
    log: [],
    s,
  };
  plan();
  arena();
}
function actions() {
  const { s, far, snared, sp } = battle;
  return [
    ['Atacă', 2, `${s[0]} daune`],
    ['Lovitură grea', 5, `${s[1]} daune`],
    ['Atac de la distanță', 3, `${s[2]} daune`],
    [far ? 'Apropie-te' : 'Retrage-te', 1, 'Schimbi distanța'],
    ['Apără-te', 1, `Blochezi până la ${s[5]}`],
    ['Trage-ți sufletul', 0, `+${s[6]} suflu`],
  ].map(([name, cost, info], i) => ({
    name,
    cost,
    info,
    reason:
      i < 2 && far
        ? 'Prea departe'
        : i === 3 && snared
          ? 'Prins în rădăcini'
          : cost > sp
            ? 'Suflu insuficient'
            : '',
  }));
}
function meters(name, hp, max, sp, limit) {
  const bar = (label, n, m) =>
    `<div class="bar"><i style="width:${(100 * n) / m}%"></i><span>${label}: ${n}/${m}</span></div>`;
  return `<div><b>${name}</b>${bar('Viață', hp, max)}${bar('Suflu', sp, limit)}</div>`;
}
function arena(focus) {
  const b = battle,
    [name, place, max] = foes[player.level],
    [intent, damage, , near] = moves[b.intent];
  display(
    `<section class="arena"><h2>${place} · Tura ${b.turn}</h2><div class="meters">${meters('<span id="name"></span>', b.hp, b.s[3], b.sp, b.s[4])}${meters(name, b.enemy, max, b.energy, 10)}</div>${stage(player.level, b.far)}<div class="intent" role="status"><strong>${b.phase ? 'Furia zmeului! ' : ''}Urmează: </strong>${intent}${damage ? ` · ${damage} daune${near ? ' doar de aproape' : ''}` : ''}.</div><div class="actions">${actions()
      .map(({ name, cost, info, reason }, i) =>
        button(
          'act' + i,
          `${name}<small>${cost ? 'Suflu: ' + cost + ' · ' : ''}${reason || info}</small>`,
          i === 0,
          !!reason,
        ),
      )
      .join(
        '',
      )}</div><div class="log" aria-live="polite">${b.log.map((line) => `<div>${line}</div>`).join('') || 'Alege o acțiune. Tu începi.'}</div>${player.level === 0 ? '<small class="tip">Acționezi primul, apoi răspunde zmeul. Retrage-te înaintea loviturii grele sau apără-te. Poți trage de la orice distanță. Când obosești, trage-ți sufletul.</small>' : ''}</section>`,
    focus,
  );
  document.querySelector('#name').textContent = player.name;
}
function finish(win, line) {
  battle = null;
  if (!win) {
    panel(
      'Înfrângere',
      'Mai ai o șansă',
      `<p>${line}</p>Galbenii, echipamentul și progresul rămân ale tale. Începi cu viața și suflul refăcute.`,
      button('camp', 'În tabără') + button('fight', 'Încearcă din nou', true),
    );
    return;
  }
  player.level++;
  player.points++;
  player.gold += 25;
  save();
  panel(
    'Victorie',
    `Ai trecut de ${foes[player.level - 1][0]}!`,
    `<p>${line}</p><b>Ai câștigat 25 de galbeni și un punct de însușire.</b>`,
    player.level === 6 ? button('end', 'Deschide poarta', true) : button('camp', 'Spre tabără', true),
  );
}
function turn(i) {
  const b = battle;
  if (!b || performance.now() - lastTurn < 300) return;
  const a = actions()[i];
  if (!a || a.reason) return;
  lastTurn = performance.now();
  const msg = [];
  b.sp -= a.cost;
  b.snared = false;
  if (i < 3) {
    const hit = Math.min(b.enemy, b.s[i]);
    b.enemy -= hit;
    msg.push(`Ai provocat ${hit} daune.`);
    if (!b.enemy) return finish(true, msg[0]);
  } else if (i === 3) {
    b.far = !b.far;
    msg.push(b.far ? 'Te-ai retras.' : 'Te-ai apropiat.');
  } else if (i === 4) msg.push('Te-ai apărat.');
  else {
    const gain = Math.min(b.s[6], b.s[4] - b.sp);
    b.sp += gain;
    msg.push(`Ai refăcut ${gain} puncte de suflu.`);
  }
  const id = b.intent,
    [, damage, cost, near] = moves[id];
  b.energy -= cost;
  if (id === 'rest') {
    b.energy = 10;
    msg.push('Adversarul și-a refăcut tot suflul.');
  } else if (id === 'step' || id === 'back') {
    b.far = id === 'back';
    msg.push(b.far ? 'Pasărea s-a retras.' : 'Adversarul s-a apropiat.');
  } else {
    b.index++;
    if (near && b.far) msg.push('Lovitura a ratat: ești prea departe.');
    else {
      const blocked = i === 4 ? Math.min(b.s[5], damage) : 0;
      const hit = Math.min(b.hp, damage - blocked);
      b.hp -= hit;
      if (blocked) msg.push(`Ai blocat ${blocked} daune.`);
      msg.push(`Ai primit ${hit} daune.`);
      if (!b.hp) return finish(false, msg.join(' '));
      if (hit && id === 'bite') {
        const heal = Math.min(Math.ceil(hit / 2), foes[1][2] - b.enemy);
        b.enemy += heal;
        msg.push(`Strigoiul a recuperat ${heal} puncte de viață.`);
      }
      if (hit && id === 'root') {
        b.snared = true;
        msg.push('Rădăcinile te țin pe loc o tură.');
      }
    }
  }
  if (player.level === 5 && !b.phase && b.enemy < foes[5][2] / 2) {
    b.phase = true;
    b.index = 0;
    msg.push('Zmeul rupe sceptrul! De acum lovește mai tare și cheamă jarul.');
  }
  b.log = [msg.join(' '), ...b.log].slice(0, 2);
  b.turn++;
  plan();
  arena('act' + i);
}

game.addEventListener('submit', (e) => {
  e.preventDefault();
  const name = e.target.elements.hero.value.trim();
  if (!name || name.length > 24) return;
  if (player && !confirm('Înlocuiești aventura salvată? Progresul vechi se va pierde.')) return;
  player = {
    name,
    style: selected,
    level: 0,
    gold: 0,
    stats: [0, 0, 0],
    points: 0,
    owned: [0, 1, 2],
    gear: [0, 1, 2],
  };
  save();
  scene();
});
game.addEventListener('click', (e) => {
  const btn = e.target.closest('button[data-id]');
  if (!btn || btn.disabled || e.detail > 1) return;
  const id = btn.dataset.id,
    n = Number(id.at(-1));
  if (id.startsWith('act')) return turn(n);
  if (id.startsWith('style')) {
    selected = n;
    document
      .querySelectorAll('.choices button')
      .forEach((el, i) => el.setAttribute('aria-pressed', i === n));
    return;
  }
  if (id.startsWith('stat') && player.points) {
    player.points--;
    player.stats[n]++;
    save();
    return camp(id);
  }
  if (id.startsWith('item')) {
    if (!player.owned.includes(n)) {
      if (player.gold < items[n][1]) return;
      player.gold -= items[n][1];
      player.owned.push(n);
    }
    player.gear[n % 3] = n;
    save();
    return camp(id);
  }
  const pages = {
    title,
    new: create,
    resume: () => (player.level === 6 ? ending() : camp()),
    camp,
    scene,
    fight: start,
    end: ending,
  };
  pages[id]?.();
});
player = load();
game.innerHTML = landscape() + '<div id="screen" style="display:contents"></div>';
title();
