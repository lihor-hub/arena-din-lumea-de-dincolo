'use strict';
// All rigs face right. Origin at the feet; transformations wrap the drawn joint.
const ink = '#241722',
  gold = '#ffc448',
  ivory = '#fff1ce';
const path = (fill, d, extra = '') => `<path fill="${fill}" d="${d}" ${extra}/>`;
const line = (color, w, d) => path('none', d, `stroke="${color}" stroke-width="${w}"`);
const oval = (x, y, rx, ry, c) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${c}"/>`;
const at = (x, y, art, extra = '') => `<g transform="translate(${x} ${y}) ${extra}">${art}</g>`;
const joint = (name, art) => `<g class="${name}">${art}</g>`;
const flat = (art) => `<g stroke="none">${art}</g>`;
const rig = (art) =>
  `<g stroke="${ink}" stroke-width="4.4" stroke-linejoin="round" stroke-linecap="round">${art}</g>`;
function weapon(kind, carved = false) {
  const handle = path('#93482c', 'M-6 24V-40H6V24Z') + oval(0, 20, 9, 7, gold);
  if (kind === 'bow')
    return (
      `<path class="string" fill="none" stroke="${ivory}" stroke-width="3" d="M-12-79V76"/>` +
      line(ink, 14, 'M-12-79Q42 1-12 76') +
      line(carved ? gold : '#cc7531', 7, 'M-12-79Q42 1-12 76') +
      (carved ? path('#44ce92', 'M-12-79 13-84 5-57Z M-12 76 16 84 6 54Z') : '') +
      line(gold, 4, 'M7-18V17')
    );
  if (kind === 'staff')
    return (
      path('#9b5526', 'M-5 108-8-74 7-77 5 108Z') +
      path(gold, 'M0-51Q-39-69-16-100Q-20-68 0-79Q19-68 17-100Q38-73 0-51Z') +
      oval(0, -95, 12, 16, '#65ffe7') +
      flat(oval(-3, -102, 4, 5, 'white'))
    );
  if (kind === 'mace')
    return (
      handle +
      path('#986041', 'M-6-20V-90H6V-20Z') +
      path(gold, 'M0-125 9-107 29-112 24-89 34-77 14-64H-14L-34-77-24-89-29-112-9-107Z') +
      oval(0, -86, 14, 18, '#d33e30')
    );
  const tip = kind === 'knife' ? -79 : -127;
  return (
    handle +
    path('#dffaff', `M-12-25V${tip + 27}L0 ${tip} 12 ${tip + 27}V-25Z`) +
    flat(path('#77a4c4', `M0-24V${tip + 9}L10 ${tip + 29}V-24Z`)) +
    path(gold, 'M-30-35-9-29 0-37 10-29 30-35 25-19H-25Z') +
    oval(0, -25, 7, 7, '#c52d2c')
  );
}
const hairColors = ['#3c2532', '#a13e24', '#ecad38'];
const skinColors = ['#ffcf97', '#ce8254', '#80452f'];
const coatColors = ['#cb322c', '#177959', '#7141ab', '#195ba1', '#ed8321'];
function hairdo(index, cloth, style) {
  const c = hairColors[index];
  const cut = [
    path(c, 'M-49-3Q-68-22-48-42L-57-61-27-55-39-79 4-64 23-81 19-64Q59-62 41-24L-28-12Z') +
      line('#825262', 4, 'M-31-35-41-48M-15-41-24-60M6-39 14-57'),
    path(c, 'M-41 7Q-69-27-35-57Q22-89 46-37L23-30Q8-57-21-19Z') +
      repeat(4, (j) => oval(-51 - j * 4, -18 + j * 19, 13 - j, 14, c)) +
      path(gold, 'M-76 38H-52L-55 49-73 47Z') +
      path(c, 'M-72 47-57 49-57 79-82 68Z'),
    path(
      c,
      'M-50 30Q-73 26-61 0Q-81-18-58-34Q-64-60-35-62Q-28-90-4-76Q20-91 35-65Q65-58 45-27L26-19-28-10-24 18-40 40Z',
    ) + line('#ffe798', 5, 'M-43-42Q-28-59-19-44M-6-52Q9-68 23-52'),
  ][index];
  const crest =
    style === 1
      ? path('#a5e5bb', 'M-33-23Q-86-45-83-99L-57-80-57-62-49-71Z')
      : style === 2
        ? path('#75f9e4', 'M0-17-12-36 0-58 12-36Z')
        : path(gold, 'M-9-24 1-35 12-25 2-16Z');
  return cut + path(cloth, 'M-48-27 39-38 45-24-45-12Z') + crest;
}
function face(skin, horn, old, style, look) {
  const hair = look ? hairColors[look.hair] : old ? '#e4e6d3' : '#54281e';
  const helmet = look
    ? hairdo(look.hair, coatColors[look.coat], style)
    : horn
      ? path(old ? '#c16b2f' : '#46618a', 'M-52-7Q-57-61-4-60Q38-58 45-19L-19-3-31 21-55 14Z') +
        path(gold, 'M-54-16 46-26 49-14-52-4Z') +
        path(ivory, 'M-41-22Q-77-33-66-72Q-54-46-27-48Z M22-48Q51-53 53-75Q68-45 38-31Z') +
        (old ? path(gold, 'M-30-39-33-81-11-62 0-90 13-65 31-80 30-42Z') : '')
      : style === 1
        ? path('#20725c', 'M-39 37Q-76 9-50-47L-66-70Q27-66 48-18Q-43-34-22 29Z')
        : style === 2
          ? path('#623e8f', 'M-56-14-38-79 13-89 0-66 40-24 59-15-40-3Z') +
            line(gold, 6, 'M-42-21 25-30')
          : path('#35212a', 'M-53-11Q-68-51-37-64L-40-75Q-11-65 18-68Q42-65 35-27Z') +
            path('#d33126', 'M-53-22 37-36 45-22-51-8Z') +
            path(gold, 'M-7-22 3-32 13-23 4-15Z');
  return (
    path(hair, 'M-52 27-45 4-62 9Q-57-61-8-48L-13 30Z') +
    path(
      skin,
      'M-38-18Q-10-49 37-27L43-2 55 10 43 15 37 40Q29 53-4 43L-33 20Q-58 20-54 1Q-53-9-35-4Z',
    ) +
    flat(path(horn ? '#397866' : '#69211555', 'M-33 3Q-19 38 35 33Q26 57-3 41L-32 20Z')) +
    oval(31, -3, 10, 14, '#fff') +
    oval(6, 0, 15, 16, '#fff') +
    flat(oval(12, 1, 6, 9, ink) + oval(35, -2, 5, 8, ink) + oval(14, -3, 2, 3, 'white')) +
    line(ink, 7, 'M-11-16 20-9M26-11 41-20') +
    line(ink, 3, 'M23 3 28 11 22 13') +
    (horn
      ? path('#722533', 'M2 25Q15 16 40 22L37 33 11 34Z') +
        path('white', 'M6 31 4 14 17 31ZM31 32 41 13 40 32Z')
      : path(hair, 'M-18 17Q-1 23 14 14L26 19Q41 13 48 25Q34 34 22 27Q4 38-18 17Z') +
        line(ink, 3, 'M13 35 31 33')) +
    (old || (style === 2 && !horn)
      ? path('#f2e6cf', 'M-25 16Q-8 43 38 35L25 66 13 57 3 79-19 53Z')
      : '') +
    helmet
  );
}
function person(style, gear, horn = false, old = false, look = horn ? null : player.look) {
  const skin = horn ? '#79c37c' : skinColors[look.skin],
    cloth = horn ? (old ? '#962f2a' : '#384b85') : coatColors[look.coat];
  const armor = horn || gear[1] !== 1,
    metal = old || gear[1] === 7 ? '#d58437' : '#729bb3';
  const kind = horn
    ? old
      ? 'mace'
      : 'sword'
    : gear[0] === 3
      ? 'sword'
      : gear[0] === 6
        ? 'bow'
        : ['knife', 'bow', 'staff'][style];
  const leg = (x, sign) =>
    joint(
      sign === 1 ? 'frontLeg' : 'backLeg',
      at(
        x,
        -65,
        path('#43334b', 'M-18 0H18L14 44H-13Z') +
          path('#733c26', 'M-19 27H17L18 45Q39 45 39 64H-18Z') +
          path('#ba6330', 'M-23 22H19L21 33H-20Z') +
          line('#edb656', 3, 'M-9 44H13'),
        `rotate(${-sign * 13})`,
      ),
    );
  const shield = at(
    0,
    0,
    (gear[1] === 4
      ? path('#afe5ee', 'M-43-44 0-65 43-44 38 21 0 66-38 21Z') +
        path('#245078', 'M-32-37 0-51 32-37 27 16 0 48-27 16Z')
      : oval(0, 0, 34, 48, armor ? metal : '#a64429') + oval(0, 0, 26, 38, cloth)) +
      path(gold, 'M0-31 8-9 23 0 8 9 0 31-8 9-23 0-8-9Z') +
      oval(0, 0, 9, 11, ivory),
  );
  const torso =
    path(armor ? metal : ivory, 'M-46-139Q-7-171 39-141L32-92 46-59Q0-45-49-62L-36-95Z') +
    (armor
      ? path('#405874', 'M-41-122 5-101 36-124 30-95 0-79-35-96Z') +
        line(gold, 5, 'M-38-119 4-100 35-119')
      : path(cloth, 'M-43-143-19-147 5-104 23-144 38-140 32-87-39-91Z') +
        line(gold, 4, 'M-26-142 3-94 28-142')) +
    path('#522429', 'M-40-95 34-92 36-73-43-76Z') +
    path(gold, 'M-5-96H19V-73H-5Z') +
    path(cloth, 'M1-90H13V-79H1Z') +
    line(cloth, 5, 'M-40-66 36-63');
  return (
    leg(20, 1) +
    leg(-22, -1) +
    joint(
      'body',
      joint(
        'cape',
        path(cloth, 'M-9-151Q-46-156-60-111Q-72-60-105-51L-82-47-92-31Q-50-28-21-76Z') +
          line('#ffbb55', 4, 'M-78-38Q-49-43-40-69'),
      ) +
        at(
          35,
          -132,
          joint(
            'guard',
            path(skin, 'M0-14 40-4 53 24 30 39-8 12Z') + at(47, 15, joint('shield', shield)),
          ),
        ) +
        torso +
        (horn
          ? ''
          : at(
              -29,
              -78,
              gear[2] === 5
                ? path('#42e9cc', 'M0-12 13 0 0 20-13 0Z') + oval(0, 0, 4, 5, gold)
                : gear[2] === 8
                  ? path(ivory, 'M-8-7H11Q10 10-10 23Q-4 8-8-7Z')
                  : line('#81ae48', 6, 'M0 0-5 14M0 0 7 11'),
            )) +
        at(1, -187, joint('head', face(skin, horn, old, style, look))) +
        (!horn
          ? `<g class="rear" display="none">${path(cloth, 'M-48-141Q-9-160 39-139L58-48Q0-17-61-48Z') + line(gold, 6, 'M-49-55 0-45 47-55') + oval(0, -182, 50, 53, hairColors[look.hair]) + at(0, -183, hairdo(look.hair, cloth, style))}</g><g class="front" display="none">${at(0, -187, oval(0, 0, 45, 48, skin) + [-18, 18].map((x) => oval(x, 2, 12, 15, ivory) + oval(x, 5, 5, 8, ink)).join('') + path(hairColors[look.hair], 'M0 20Q-11 13-27 28Q-7 34 0 27Q7 34 27 28Q11 13 0 20Z') + hairdo(look.hair, cloth, style))}</g>`
          : '') +
        at(
          -27,
          -130,
          joint(
            'arm',
            path(skin, 'M-16 2Q-22 37 16 41L87 29 82 0 27 9 12-10Z') +
              path(armor ? metal : ivory, 'M-26 13Q-31-23-1-24Q24-23 29 10L0 19Z') +
              line(armor ? gold : cloth, 6, 'M-21 6 2 11 23 4') +
              path('#74402b', 'M47 6 75 1 80 32 51 38Z') +
              line(gold, 4, 'M55 8 60 33') +
              at(
                92,
                14,
                joint('wrist', at(0, 0, joint('held', weapon(kind, gear[0] === 6)), 'rotate(10)')) +
                  oval(-5, 4, 17, 17, skin) +
                  line('#884528', 3, 'M-14 2H-4M-12 10H-4'),
              ),
          ),
        ),
    )
  );
}
function actor(id, art, x, dir = 1) {
  return `<g id="${id}" transform="translate(${x} 0)">${oval(0, 0, 89, 13, '#27122b66')}<g transform="scale(${dir} 1)">${rig(joint('pose', joint('idle', art)))}</g></g>`;
}
function smith() {
  return `<svg viewBox="-110 -111 220 204" aria-hidden="true">${rig(oval(0, -11, 91, 91, '#ce7639') + path('#613439', 'M-75 64Q-61-4 4 2Q64 2 72 64Z') + path('#eee0c2', 'M-72 63-66 16-43 4-25 64Z') + path('#e5b153', 'M-43 60-29 12 41 16 53 60Z') + at(2, -23, face('#f4a668', false, true, 0)) + line('#713122', 12, 'M57 72 78-36') + path('#94b2c0', 'M41-57 106-39 99-12 34-28Z') + oval(62, 38, 19, 17, '#ffb26b'))}</svg>`;
}
function witnesses() {
  const coats = ['#f5e6bf', '#bb4138', '#387986', '#df9630', '#612f54'];
  return repeat(2, (row) =>
    repeat(39, (j) => {
      const n = j + row * 7,
        coat = coats[(n * n + 3 * j + row) % 5];
      return at(
        31 * j + row * 13,
        211 + row * 28 + 6 * Math.cos(n * 27),
        path(coat, 'M-19 31Q-19 5 0 7Q18 5 19 31Z') +
          oval(0, 0, 12, 15, n % 3 ? '#ffc089' : '#bd714b') +
          path(n % 2 ? '#432531' : coat, 'M-14 3Q-19-24 0-22Q14-23 13-6L-8-4Z') +
          line(ink, 3, 'M-4-1V3M5-1V3') +
          line('#643529', 2, 'M-4 8Q0 11 4 8') +
          (n % 4 ? '' : line(coat, 9, 'M11 20 21-7') + oval(21, -10, 5, 6, '#ffa071')),
      );
    }),
  );
}
function bridge() {
  return (
    path('#e8a07b', 'M0 245 174 54 316 179 404 106 533 195 692 92 810 198 1020 21 1200 189V340H0Z') +
    path('#826889', 'M0 127 200 198 350 145 589 263 868 156 970 222 1200 124V340H0Z') +
    repeat(37, (i) =>
      at(
        i * 34,
        214 + Math.cos(i * 15) * 29,
        path('#365567', 'M0-43-24 4-10 0-40 48-24 42-49 88H49L24 42 40 48 10 0 24 4Z'),
      ),
    ) +
    `<g stroke="#352431" stroke-width="2.3">${witnesses()}</g>` +
    path('#564457', 'M0 253H1200V317H0Z') +
    repeat(22, (i) =>
      at(
        i * 57,
        258,
        path(i % 3 ? '#ac7f70' : '#966c62', 'M0 0H54V28H1Z') +
          path('#ffd498', 'M0-5H55V3H0Z') +
          path('#724454', 'M26 4 39 15 26 26 13 15Z') +
          path('#e9b574', 'M26 9 32 15 26 21 20 15Z'),
      ),
    ) +
    [75, 1125]
      .map((x) =>
        at(
          x,
          304,
          rig(
            path('#835765', 'M-31 0V-101H31V0Z') +
              path('#d59363', 'M-39-117H39V-94H-39Z') +
              line('#653725', 10, 'M0-117V-291') +
              path('#b72229', 'M2-278H72V-166L36-191 2-166Z') +
              path(gold, 'M36-267 45-241 62-234 45-226 36-200 28-226 11-234 28-241Z'),
          ),
          x > 500 ? 'scale(-1 1)' : '',
        ),
      )
      .join('') +
    path('#ce9270', 'M0 301H1200V420H0Z') +
    repeat(3, (j) =>
      repeat(12, (i) =>
        at(
          i * 123 - (j % 2) * 60,
          302 + j * 43,
          path((i + j) % 3 ? '#eab681' : '#dca177', 'M3 0H119L127 39H-6Z') +
            line('#ffdb98', 3, 'M5 3H114'),
        ),
      ),
    )
  );
}
function backdrop(i) {
  return `<svg class="vista" viewBox="0 0 1200 420" preserveAspectRatio="none" aria-hidden="true"><defs><linearGradient id="skyline" x2="0" y2="1"><stop stop-color="${['#497cb2', '#111e42', '#103c35', '#441438', '#456ec2', '#642332'][i]}"/><stop offset=".54" stop-color="${['#ffcd88', '#9675aa', '#8ecb5b', '#ff6829', '#fbd3f4', '#ffb43d'][i]}"/></linearGradient></defs>${path('url(#skyline)', 'M0 0H1200V420H0Z')}${oval(600, 152, 95, 95, '#ffe899')}${oval(600, 152, 76, 76, '#fff5c3')}${repeat(6, (i) => at(i * 240, 56 + (i % 3) * 32, path('#ffecd59c', 'M-150 19Q-111-6-80 4Q-39-37 20-7Q57-15 76 9L125 20Z')))}${terrain(i)}</svg>`;
}
function stage() {
  const i = bossId();
  const floor = ['#ecc393', '#9684aa', '#a0b45e', '#bc6950', '#f4cca4', '#d99762'][i];
  const stones = repeat(5, (j) =>
    repeat(9, (k) =>
      at(
        k * 170 - (j % 2) * 85,
        437 + j * 99,
        path('none', 'M0 0H170L186 99H-16Z', 'stroke="#552628" stroke-width="2" opacity=".14"'),
      ),
    ),
  );
  return `${backdrop(i)}<svg class="cast" viewBox="-600 -675 1200 900" aria-hidden="true">${at(-600, -675, path(floor, 'M0 434H1200V900H0Z') + stones + line('#532738', 8, 'M0 435H1200') + line('#ffe4a3', 6, 'M0 443H1200'))}${actor('hero', person(player.style, player.gear), -240)}${actor('rival', opponent(i), 240, -1)}<g id="effects"></g></svg>`;
}
