'use strict';
// The level counts victories for the existing reward ledger, not the current story step.
const bossId = () => [0, 1, 2, 4, 3, 5][player.level];
const chapters = ['Satul fără clopot', 'Datoria boierului', 'Fiica voievodului', 'Poarta de Aramă'];
const tasks = [
  {
    at: 'toader',
    title: 'Vorbește cu judele Toader',
    hint: 'Din piață ia-o spre nord-vest, la casa cu pridvor.',
    speaker: 'Judele Toader',
    words:
      'Scoală, că-i zi de Sânziene! Azi, cele trei clopote înnoiesc jurământul cu Lumea de Dincolo. Al nostru n-are limbă, iar Luca, ucenicul fierarului, lipsește. Urmele lui duc la pod, spre răsărit.',
    next: 'Caută-l pe Luca',
  },
  {
    at: 'bridge',
    title: 'Înfruntă zmeul de pe pod',
    hint: 'Ține drumul mare spre răsărit. Caută urmele din praf.',
    speaker: 'Zmeul cel Tânăr',
    words:
      'Eu păzesc podul de când a amuțit clopotul. Băiatul a văzut cine a trecut. Dacă-l vrei, încrucișăm fierul!',
    boss: 0,
  },
  {
    at: 'bridge',
    title: 'Eliberează-l pe Luca',
  },
  {
    at: 'forge',
    title: 'Vorbește cu Luca la fierărie',
    hint: 'Luca s-a întors la Manea. Mergi spre apus, apoi la hornul din dreapta pieței.',
    speaker: 'Luca, ucenicul',
    words:
      'Am aprins iar focul! Ți-am pregătit un scut ferecat și un talisman ușor. Dincolo de pod am văzut o lumină printre cruci. Ai grijă la amurg.',
    next: 'Vezi ce a făurit Luca',
  },
  {
    at: 'grave',
    title: 'Cercetează cimitirul la amurg',
    hint: 'Treci podul spre est, apoi cotește la nord. Ferește-te de mușcătură.',
    speaker: 'Strigoiul',
    words: 'Trei clopote mă țineau sub pământ. Acum aud numai două. Dă-mi puțină căldură din inima ta!',
    boss: 1,
  },
  {
    at: 'toader',
    title: 'Arată-i urmele lui Toader',
    hint: 'Sătenii s-au întors în piață. Judele te așteaptă la casa lui.',
    speaker: 'Judele Toader',
    words:
      'Vezi crestăturile astea? Cineva a scos limba de bronz cu dalta. Am găsit și o potcoavă cu semnul lui Radu. Deschid drumul prin pădure. Cere-i socoteală!',
    next: 'Ia însemnul judelui',
  },
  {
    at: 'manor',
    title: 'Caută-l pe boierul Radu',
    hint: 'Ia drumul mare dincolo de pod. Din pădure urcă spre conac, sub acoperișurile roșii.',
    speaker: 'Boierul Radu',
    words:
      'Un fier lipsă la voi, un car cu merinde lipsă la mine. Adu-mi carul și-ți spun ce caută potcoava mea în sat. Urmează făgașele spre răsărit.',
    next: 'Caută merindele',
  },
  {
    at: 'cart',
    title: 'Urmează făgașele din codru',
    hint: 'De la conac apucă spre dreapta, apoi la nord, pe urmele roților.',
    speaker: 'Muma Pădurii',
    words:
      'Pe aici cresc brazii pe care i-am sădit cu mâna mea. Oamenii lui Radu mi-au smuls piatra de hotar. Niciun topor nu mai trece!',
    boss: 2,
  },
  {
    at: 'cart',
    title: 'Ridică piatra din car',
    hint: 'Caută sub sacii din car, chiar aici, în luminiș.',
    speaker: 'Muma Pădurii',
    words:
      'Nu pâinea am oprit-o, ci securea. Ia carul și piatra cu slove. Pune hotarul la loc și du-i boierului vorba mea.',
    next: 'Recuperează carul și piatra',
  },
  {
    at: 'manor',
    title: 'Întoarce carul la conac',
    hint: 'Mergi spre apus. Cere-i lui Radu să semneze ce a făcut. Un curier poate duce o copie în sat.',
    speaker: 'Boierul Radu',
    words:
      'Am dat poruncă să scoată limba clopotului. Am trecut hotarul după lemn, iar o pasăre ne-a smuls bronzul. Uite mărturia mea cu pecete și liberul tău drum spre cetate.',
  },
  {
    at: 'fort',
    title: 'Du mărturia la cetatea lui Mircea',
    hint: 'Ieși din codru prin est. La cetate, caută turnurile de piatră.',
    speaker: 'Voievodul Mircea',
    words:
      'Dacă refaci jurământul, îți dau aur și mi-aș da și binecuvântarea pentru o nuntă cu fiica mea.',
    next: 'Ascult-o pe Ilinca',
  },
  {
    at: 'ilinca',
    title: 'Ascult-o pe Ilinca',
    hint: 'Ilinca citește pergamentul lângă foișor, la dreapta cetății.',
    speaker: 'Ilinca',
    words:
      'Tată, nu hotărăști tu cu cine mă mărit! Am descifrat semnele de pe piatră. Trei pene înseamnă stânca din miazăzi. Acolo e cuibul. Vin și eu.',
    next: 'Porniți împreună',
  },
  {
    at: 'nest',
    title: 'Urcă la cuibul din miazăzi',
    hint: 'Din dreptul foișorului mergi în jos, urmând penele spre stâncă.',
    speaker: 'Zgripțuroaica',
    words: 'Am luat bronzul de la hoți. Încălzește ouăle pe ger. Nu-mi atinge cuibul!',
    boss: 4,
  },
  {
    at: 'nest',
    title: 'Cere înapoi limba de bronz',
    hint: 'Vorbește cu Ilinca la cuib. Nu lua nimic fără învoire.',
    speaker: 'Ilinca',
    words:
      'Vezi crestătura? E limba clopotului din sat! Pasărea ne-o dă în schimbul mantiei mele de lână. Mai scrie aici: „Treceți râpa pe lespedea cu trei sori.”',
    next: 'Faceți schimbul',
  },
  {
    at: 'ravine',
    title: 'Treci Prăpastia Focului',
    hint: 'Revino la drum și mergi spre răsărit. Ilinca îți arată lespedea. Retrage-te când balaurul își ridică coada.',
    speaker: 'Ilinca',
    words:
      'Aici sunt cei trei sori! Pe margine scrie că străjerul recunoaște numai curajul. Stai departe de coada lui!',
    boss: 3,
  },
  {
    at: 'gate',
    title: 'Citește cu Ilinca slovele porții',
    hint: 'Dincolo de prăpastie, urcă pe poteca de la răsărit.',
    speaker: 'Ilinca',
    words:
      'Piatra se potrivește aici! Acesta-i jurământul adevărat: „Nicio lume să nu ia de la cealaltă fără învoire.” Nici lemn, nici bronz, nici oameni.',
    next: 'Așază piatra și treci dincolo',
  },
  {
    at: 'throne',
    title: 'Înfruntă-l pe Zmeul cel Bătrân',
    hint: 'Vorbește cu străjerul de la poarta de aramă. Când se înfurie, schimbă ritmul.',
    speaker: 'Zmeul cel Bătrân',
    words:
      'Un boier a rupt înțelegerea. De azi, toată valea îmi va plăti bir. Nu-mi trebuie iarăși jurăminte!',
    boss: 5,
  },
  {
    at: 'throne',
    title: 'Hotărăște soarta trecerii',
    hint: 'Atinge piatra de la poartă. Alegerea va rămâne scrisă.',
    speaker: 'Ilinca',
    words:
      'Putem zidi trecerea pentru totdeauna sau putem cere amânduror lumilor să jure din nou. Ce vom săpa pe piatră?',
  },
  {
    at: 'square',
    title: 'Pune limba clopotului la loc',
    hint: 'Luca a adus scara în piață, la sud de fierărie.',
    speaker: 'Luca',
    words:
      'Am potrivit știftul. Așază limba de bronz, iar eu trag de funie. La conac și în cetate se așteaptă semnul nostru!',
    next: 'Fă să răsune cele trei clopote',
  },
  {
    at: 'square',
    title: 'Vorbește cu Ilinca după sărbătoare',
    hint: 'Ilinca te așteaptă sub clopot. Valea e în siguranță, orice ai alege.',
    speaker: 'Ilinca',
    words:
      'Jurământul e împlinit. Nu vorbesc în numele tatălui meu, ci pentru mine. Mi-ar plăcea să ne căsătorim. Îți dorești și tu asta?',
  },
];
const clues = {
  7: {
    at: 'ruts',
    title: 'Cercetează făgașele de la răscruce',
    hint: 'La est de conac, vezi care urmă se adâncește. Un car plin apasă greu.',
    speaker: 'La răscruce',
    words:
      'Spre izvor se văd copite ușoare. Către brazi sunt două șanțuri adânci și boabe de grâu. Pe unde a trecut carul?',
    next: 'Pe urmele adânci',
    wrong: 'Pe urmele de copite',
    retry: 'La izvor găsești doar un cerb. Caută semnele roților încărcate.',
  },
  12: {
    at: 'plume',
    title: 'Găsește semnul celor trei pene',
    hint: 'Mergi spre răsărit de la foișor. Ilinca îți arată unde începe poteca.',
    speaker: 'Ilinca',
    words:
      'Ții minte ce scria pe piatră? Sub cele trei pene e o treaptă ascunsă. Întoarce semnul spre cuib.',
    next: 'Spre miazăzi',
    wrong: 'Spre miazănoapte',
    retry: 'Miazănoaptea e spre cetate. Cuibul stă pe stânca din sud.',
  },
  16: {
    at: 'ford',
    title: 'Cere trecere peste Apa Umbrelor',
    hint: 'La răsărit de poartă, oprește-te la vad. Amintește-ți jurământul citit de Ilinca.',
    speaker: 'Glasul apei',
    words: 'Pietrele mele nu sunt ale voastre. Ce le spuneți înainte să pășiți?',
    next: 'Ne dați voie să trecem?',
    wrong: 'Dați-ne drumul!',
    retry: 'Apa înghite lespezile. Ilinca îți amintește: „Nimic fără învoire.”',
  },
};
function needsClue() {
  return !!clues[player.q] && player.clue !== player.q;
}
const task = () => (needsClue() ? clues[player.q] : tasks[player.q]);
function solve() {
  player.clue = player.q;
  sound('win');
  world();
}
function reconsider() {
  talk(task().speaker, task().retry);
}
function chapter() {
  return chapters[player.q < 6 ? 0 : player.q < 10 ? 1 : player.q < 15 ? 2 : 3];
}
function areaFor(q) {
  return q < 6 || q >= 18 ? 0 : q < 10 ? 1 : q >= 16 ? 3 : 2;
}
function validJourney(p) {
  return (
    p.q === undefined ||
    (inRange(p.q, tasks.length - 1) &&
      tasks.slice(0, p.q).filter((t) => t.boss !== undefined).length === p.level &&
      inRange(p.region, p.q < 6 ? 0 : p.q < 10 ? 1 : p.q === 16 || p.q === 17 ? 3 : 2) &&
      Number.isFinite(p.x) &&
      Number.isFinite(p.y) &&
      (p.q < 10 || typeof p.shared === 'boolean') &&
      (p.q < 18 || ['seal', 'pact'].includes(p.decision)) &&
      (p.married === undefined || (p.q === 19 && typeof p.married === 'boolean')))
  );
}
function resume() {
  if (player.q === undefined) {
    player.q = [0, 2, 5, 8, 13, 15, 17][player.level];
    player.shared = false;
    home();
  }
  if (player.q === 2) player.q = 3;
  if (player.married !== undefined) return epilogue();
  world();
}
function home() {
  Object.assign(player, { region: 0, x: 365, y: 430 });
}
function refuge() {
  Object.assign(player, { x: 365, y: 430 });
  world();
}
function journal() {
  const s = stats();
  panel(
    chapter(),
    'Jurnal',
    `<h3>${task().title}</h3><p>${task().hint}</p><small>${player.q >= 10 ? 'Mărturia lui Radu · Trecere liberă la cetate' : ''}${player.q >= 14 && player.q < 19 ? ' · Limba de bronz' : ''}</small><details><summary>Încheiate · ${player.q}</summary><ol>${tasks
      .slice(0, player.q)
      .map((t) => `<li>${t.title}</li>`)
      .join(
        '',
      )}</ol></details><div class="wallet">${styles[player.style]} · ${player.gold} galbeni · Puncte libere: ${player.points}</div><div class="grid">${attributes.map((a, j) => button('stat' + j, `${a}: ${player.stats[j]}<small>${effects[j]}</small>`, false, !player.points)).join('')}</div><details><summary>Echipament și însușiri</summary>${player.gear.map(itemName).join(' · ')}<p>${s.map((v, j) => `${labels[j]}: ${v}`).join(' · ')}</p></details>`,
    button('title', 'Meniu') +
      button('settings', 'Sunet') +
      button('dress', 'Schimbă înfățișarea') +
      button('world', 'Înapoi pe drum', true),
  );
}
function settings() {
  panel(
    'Muzică și sunete',
    'Sunet',
    '',
    button('tune', `Muzică: ${silentMusic ? 'oprită' : 'pornită'}`) +
      button('fx', `Efecte: ${muted ? 'oprite' : 'pornite'}`) +
      button('world', 'Înapoi', true),
  );
}
function talk(label, text, actions = '') {
  panel(
    chapter(),
    label,
    `<p>${text}</p>`,
    button('world', actions ? 'Mai târziu' : 'Înapoi') + actions,
  );
}
function interact(id) {
  const t = task();
  if (id === t.at && t.speaker) {
    if (needsClue())
      return talk(t.speaker, t.words, button('solve', t.next, true) + button('reconsider', t.wrong));
    if (t.boss !== undefined) {
      sound('notice');
      talk(t.speaker, t.words, button('fight', 'Începe duelul', true));
    } else if (player.q === 9)
      talk(
        t.speaker,
        t.words,
        button('share', 'Trimite o copie lui Toader', true) +
          button('keep', 'Păstrează doar originalul'),
      );
    else if (player.q === 17)
      talk(
        t.speaker,
        t.words,
        button('pact', 'Înnoiește jurământul', true) + button('seal', 'Pecetluiește poarta'),
      );
    else if (player.q === 19)
      talk(
        t.speaker,
        t.words,
        button('yes', 'Da, din voia mea', true) + button('no', 'Să rămânem prieteni'),
      );
    else
      talk(
        t.speaker,
        (player.q === 10
          ? player.shared
            ? 'Am primit și scrisoarea judelui. '
            : 'Doar tu mi-ai adus vestea. '
          : '') + t.words,
        button('advance', t.next, true),
      );
    return;
  }
  switch (id) {
    case 'ruts':
    case 'plume':
    case 'ford':
    case 'throne':
      return talk('Ilinca', t.hint);
    case 'forge':
      if (player.q < 4)
        return talk('Fierăria închisă', 'Pe ușă, un bilet: „Am plecat după Luca. Manea.”');
      return enterForge();
    case 'shop':
      return talk(
        'Anica, negustoreasa',
        'Am talismane și arme aduse de la târg. Probează-le înainte să dai galbenii.',
        button('forge', 'Vezi marfa', true),
      );
    case 'east':
      if (player.q < (player.region === 0 ? 6 : 10)) return talk('Drum închis', t.hint);
      player.region++;
      player.x = 105;
      player.y = 430;
      return world();
    case 'west':
      player.region--;
      player.x = player.region === 2 ? 946 : 997;
      player.y = player.region === 2 ? 321 : 430;
      return world();
    case 'cart':
      if (player.q === 7 && needsClue()) return talk('Pădurea deasă', t.hint);
      return talk(
        'Luminișul',
        player.q < 7
          ? 'În spatele carului foșnesc rădăcinile. Întreabă la conac.'
          : 'Hotarul rămâne însemnat cu o ramură de brad.',
      );
    case 'spring':
      return talk(
        'Izvorul cerbului',
        'Pe o scoarță de brad: „Dincolo de piatră, cere voie înainte să tai.”',
      );
    case 'manor':
      return talk(
        'Boierul Radu',
        'Carul e acasă. Le-am dus merinde pădurarilor și am pus securile sub cheie.',
      );
    case 'gate':
      if (areaFor(player.q) === 3) {
        Object.assign(player, { region: 3, x: 160, y: 430 });
        return world();
      }
      return talk(
        'Poarta de Aramă',
        player.decision === 'seal'
          ? 'Dincolo de zid nu se mai aude nimic.'
          : player.decision === 'pact'
            ? 'Două străji, o singură lege.'
            : t.hint,
      );
    case 'toader':
      return talk(
        'Judele Toader',
        player.q < 10
          ? t.hint
          : player.shared
            ? 'Am citit mărturia în fața satului. Radu nu se mai poate dezice.'
            : 'N-am văzut mărturia. Nădăjduiesc să-i ceară socoteală Mircea.',
      );
    case 'bridge':
      return talk(
        'Podul de Piatră',
        player.q < 1
          ? 'Zmeul strigă: „Întreabă-l pe jude de băiat!”'
          : 'În lut se vede urma unei potcoave cu însemn boieresc.',
      );
    case 'grave':
      return talk(
        'Cimitirul Vechi',
        player.q < 4
          ? 'O candelă rece. Pe lespede scrie: „La amurg mă voi trezi.”'
          : 'Lumânările ard liniștit.',
      );
    case 'square':
      return talk(
        'Clopotul satului',
        'Lângă funia tăiată, o inscripție: „Satul, conacul și cetatea să sune laolaltă de Sânziene.”',
      );
    default:
      return talk('Ilinca', t.hint);
  }
}
function enterForge() {
  sound('forge');
  forge();
}
function advance(choice) {
  const old = player.q;
  if (old === 9) player.shared = choice === 'share';
  if (old === 15) Object.assign(player, { region: 3, x: 160, y: 430 });
  if (old === 17) {
    player.decision = choice;
    home();
  }
  if (old === 18) sound('bells');
  player.q++;
  save();
  if (old === 3) return enterForge();
  world();
}
function epilogue(married = player.married) {
  player.married = married;
  save();
  music('village');
  const seal = player.decision === 'seal';
  const picture = `<svg viewBox="0 0 560 186" aria-hidden="true">${path(seal ? '#5c5780' : '#ffce87', 'M0 0H560V186H0Z')}${oval(280, 70, 53, 53, ivory)}${forest(20, 88, '#284f40', 0.64)}${at(280, 180, portal(seal))}${at(90, 185, bell())}${at(470, 185, bell())}${villager(208, 177, '#aa3535')}${villager(married ? 240 : 347, 177, '#643895', false)}</svg>`;
  panel(
    'Jurământul celor Trei Clopote',
    seal ? 'Zidul de la hotar' : 'Două lumi, o lege',
    picture +
      `<p>${seal ? 'La a treia bătaie, poarta s-a prefăcut în piatră. În fiecare primăvară, copiii pun sânziene la zidul pe care nimeni nu-l mai trece.' : 'La primul târg de după legământ, un zmeu a cerut voie să ia un măr. S-a întors cu o poală de semințe pentru pădurea Mumei.'}</p><p>${player.shared ? 'Toader păstrează mărturia la vedere, în casa obștii.' : 'Mircea păstrează mărturia în arhiva cetății.'} ${married ? 'Tu și Ilinca v-ați ales unul pe altul. La nuntă, Luca a tras primul clopot.' : 'Tu și Ilinca ați rămas prieteni. Ea îi învață pe copii să citească slovele hotarului.'}</p>`,
    button('title', 'Meniu') + button('new', 'Joc nou', true),
  );
}
