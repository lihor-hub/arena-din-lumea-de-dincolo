# Târgul cu ziduri · povestea

`../story.gd` deține `TITLE`, `EVENTS` și regulile de ritm. Textul scenelor e în `scenes.gd`. Faptele derivate sunt în `facts.gd`. Distribuția, locurile și faptele stabilite sunt în `canon.gd`. Banca de voci e în `voices.gd`. Planșa de indicii e în `signs.gd` și `signs_view.gd`, cercetarea scutecului în `cradle_view.gd`, iar intrarea în ambele în `puzzles.gd`.

## Arcul

1. **Târgul fără nume.** Dinu numără patru copii și găsește trei. Marin strigă porunca lui Stroe. Opțional, Anica dă plăcinta de prisos. Mircea și Costea, iar apoi Pomelnicul tăcut.
2. **Stroe** cere pomelnicul. Dacă îl dai Sfatului, Mircea îl ia înapoi noaptea. Dacă îl duci Ilincăi, urmează lupta de la poarta mică (`court.postern`).
3. **Trei urme, în orice ordine.**
   - **Copilul nimănui:** cartea de botez, leagănul din casa lui Dinu (SÂNZIANA) și Vochița.
   - **Bolnița:** Iana, apoi planșa *Semnele pomelnicului* (`court.habits`).
   - **Mama lui Costea:** târguiala cu Nae sau pătrunderea prin spălătorie, cererea lui Costea și numele Smarandei de la Mircea.
   - **Ilinca** află, sau nu, de târgul lui Costea. Dascălul Sava vorbește despre crestăturile fără nume.
4. **Noaptea clopotului.** Iovan, străjerul fără chip, apare în trei feluri: învins, numit sau lăsat Ilincăi. „Pana trece la sânge.”
5. **Judecata.** Stanca deschide judecata. Urmează masa mărturiilor, împotrivirea lui Stroe și verdictul despre pană. Apoi vine noaptea din odaia dinspre zid (`court.ledger_guard`) și se hotărăsc copiile (`court.watch`, ieșirea).
6. **Ecouri opționale.** Plăcinta pentru Sânziana, Stroe după judecată, rămas-bunul lui Costea și pomenirea.

Ecouri din primul an, prin `Tale.memory`: Dinu își amintește de focurile de pace (decizia 15), Iana povestește cum s-a vindecat Petru, tăietorul (decizia 6), Costea își îndreaptă minciuna despre conac (decizia 15), iar la rămas-bun vorbește despre băiatul de la moară (decizia 1). În `voices.gd`, `d1`, `d6` și `d15` au și valoarea `-1`, pentru salvările fără acea decizie.

Personajele hotărăsc singure din ce au trăit. Locul Ilincăi la judecată este `Facts.ilinca`. Mărturisirea lui Mircea este `Facts.confesses`. Faptul că ajunge în celula lui Costea este `Facts.jailed`. Urmarea lui Stroe este `Facts.stroe`. Niciuna nu e un buton.

## Reguli noi în evenimente

- `after`: evenimente care trebuie făcute înainte. Apare numai la ID-urile livrate, ca salvările vechi să rămână valide.
- `route`: `{id: [răspunsuri]}`, pentru ramurile `court.passage` și `court.postern`.
- `either`: cel puțin o condiție, sub formă de ID sau `[id, răspuns]`. Se folosește la `court.mother` și `court.belfry`.
- `resolve`, `combat`, `counterplay_answers`: legăturile către luptele din `encounters/`. Pe `court.postern` e `postern`, pe `court.belfry` e `bell`, iar pe `court.ledger_guard` e `ledger`. Reușita fără arme dă răspunsul 1. La clopotniță, răspunsul 2 („Las-o pe Ilinca să urce”) este calea de rezervă pentru cine nu vrea sau nu poate lupta.

## Legare

Catalogul citește `Story.ready` pentru disponibilitate și `Story.page` pentru text. `Campaign._interact_bells` oferă întâietate probelor, apoi dialogului evenimentului, pragului și replicii repetabile. Dacă un fișier vechi conține deja `court.watch` fără verdict, continuă de la următorul obiectiv: nu inventăm un verdict și nu rejucăm judecata după copiere.

## API

- `Story.allows(record, id)`, `Story.ready(data, id)` și `Story.page(id, data) -> {speaker, words}`.
- `Story.echoes(data)` întoarce un dicționar gol înainte de verdict. După verdict, întoarce `pen`, `ilinca`, `mircea_confessed`, `mircea_jailed`, `rebuttal_held`, `stroe`, `sanziana_spoken_at_trial`, `smaranda_before_trial`, `iovan_named`, `stroe_caught_hero` și `copies_public`.
- `Voices.bank() -> [{key, id, speaker, words}]` dă fiecare replică distinctă care poate apărea în joc. Cheile au forma `court.verdict#4`.
- `Canon.CAST` și `Canon.SITES` descriu rolurile și stațiile; `people.gd` le montează și le mută după starea poveștii.

## Probe

Rulează într-o copie privată importată, cu `XDG_DATA_HOME` privat.

```sh
godot --headless -s regions/court/story/tests/story_test.gd [-- bank.json]
godot --headless -s regions/court/story/tests/signs_test.gd [-- --campaign]
for r in 0 1 2; do godot --headless -s regions/court/story/tests/walk_test.gd -- $r; done
```

- `story_test` parcurge toate cele 46.656 de combinații de răspunsuri și 4.000 de parcursuri aleatoare. Verifică regulile ID-urilor livrate, dacă textele încap în caseta de dialog, dacă banca de voci acoperă tot și dacă salvările de dinainte se încarcă. Exportă banca.
- `walk_test` trece dintr-o salvare de dinaintea continuării prin epilog, vale, târg și pragul spre Câmpia de Aramă. Face planșele, luptele, ramurile și reîncărcarea în joc. `signs_test --campaign` verifică separat planșa de la bolniță.
