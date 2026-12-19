# Arena din Lumea de Dincolo — Jurământul celor Trei Clopote

**Ediția 3D:** [Joacă în browser](https://lihor-hub.github.io/arena-din-lumea-de-dincolo/3d/) · [Campania Godot 4.5.1 — instalare, comenzi și teste](godot/README.md). Explorezi valea la persoana a treia și lupți în timp real. Salvarea este separată de cea a ediției HTML descrise mai jos.

## Ediția HTML

[Joacă pe GitHub Pages](https://lihor-hub.github.io/arena-din-lumea-de-dincolo/). Pentru joc fără internet, descarcă arhiva, dezarhiveaz-o și deschide `index.html` în browser. Păstrează fișierele JavaScript și CSS lângă el. Jocul nu cere instalare sau server.

## Pe drum

- Mergi cu **WASD** sau **săgețile**. Pe telefon, ține apăsate săgețile din stânga jos.
- Apropie-te și apasă **E** sau butonul din dreapta jos ca să vorbești, să cercetezi un loc ori să treci în alt ținut. Luptele nu pornesc fără acordul tău.
- Săgeata aurie și semnul **!** te îndrumă. Dimineața, caută-l pe judele Toader la casa din stânga fierăriei. Pentru a ajunge la clopotul din piață, ocolește-l prin dreapta.
- Apasă **J** sau **Jurnal** pentru obiectiv, indiciu, faptele încheiate, echipament și împărțirea punctelor. În **Schimbă înfățișarea** poți alege altă coafură, nuanță a pielii sau culoare a mantiei. Aceste alegeri nu schimbă însușirile eroului.
- După victoria de pe pod, caută-l pe Luca la fierărie. Poți proba scutul ferecat sau talismanul înainte să cheltuiești galbenii. Obiectele tale se echipează gratuit.
- Cercetează făgașele la răscruce, ascultă îndrumările Ilincăi lângă stâncă și amintește-ți jurământul când ajungi la Apa Umbrelor. Dacă greșești, poți încerca din nou.

## În arenă

Pecețile de lângă tine sunt pentru mișcare, apărare și refacere. Cele de lângă adversar sunt pentru atac. Treci cu mouse-ul peste o pecete pentru cost și efect. Pe telefon, atinge o dată pentru detalii și încă o dată pentru confirmare. Cu tastatura, folosește Tab, Shift+Tab și Enter sau Spațiu.

Tu acționezi primul. Retragerea evită o lovitură de aproape, iar apărarea reduce pagubele doar în tura curentă. Poți trage și de aproape. După înfrângere poți reîncerca sau te poți întoarce la adăpost fără să pierzi nimic. Jocul respectă setarea pentru mișcare redusă a dispozitivului.

## Sunet și salvare

Pe hartă, **♫** permite reglarea separată a muzicii și a efectelor. În duel, **♫** comută efectele, iar **Ⅱ** deschide instrucțiunile, rezumatul turei și comanda pentru muzică.

Jocul salvează în browser progresul, alegerile, înfățișarea, echipamentul și poziția de pe hartă. O luptă întreruptă se reia de pe hartă. Salvările din varianta veche păstrează victoriile și inventarul; aventurile respective pornesc din sat, cu obiectivul adaptat. Folosește același browser și aceeași adresă. Unele browsere restricționează salvările pentru fișierele locale.

## Grafică, muzică și verificare

Povestea este ficțiune inspirată din folclor. Ilustrațiile SVG, melodia, acompaniamentele și efectele sunt originale, generate de codul din acest depozit. `music.js` sintetizează variantele temei, iar `controls.js` generează efectele prin Web Audio. Nu sunt incluse imagini, înregistrări, fonturi sau alte resurse externe care necesită licențe de redistribuire.

Opțional, `node tests/routes.cjs` verifică stabilitatea hărții și accesul la obiective și ieșiri din fiecare regiune deblocată. Node.js nu este necesar pentru a juca.
