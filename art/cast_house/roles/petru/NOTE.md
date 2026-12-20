# Petru, vânătorul

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `montaj.png`, `tinuturi.png`, `portret.png`, `izvorul.png`, `pragul.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

## Chip și port

Petru este vânător adult, tatăl lui Mihai. Povestea îi arată casa, arcul și cunoașterea codrului. Rangul de curte, averea și vârsta exactă rămân necunoscute. Silueta păstrează nasul proeminent și bărbia rigului `lodge`. Borul întărit cu fir, calota turtită și tâmplele pieptănate cu câteva fire sure încadrează obrajii și îi lasă ochii, sprâncenele și gura libere. Gesturile mâinii și ale feței vin din rigul canonic. În Codru, la vad și în Munți rămân arcul și tolba. În Tărâm, Petru rămâne fără arc și fără tolbă.

Haina de drum are foi de postav petrecute în diagonală, muchie întoarsă și închidere cu bride pe lemn de corn. Am strâns mâneca stângă cu o manșetă de piele peste fâșia veche, deasupra încheieturii. Haina de creastă are o foaie mai înaltă prinsă în încă o bridă. Este un strat pentru vânt în drum spre munte, cu dată și anotimp lăsate deschise. Valea și celelalte regiuni păstrează gura hainei mai joasă. Croiul și reparația trimit la un om cu haine întreținute și purtate la lucru. Din tiv, brâu și cămașa canonică mai rămân la vedere porțiuni.

Țara Românească, circa 1650–1700, este reperul atelierului pentru context, rang și purtare. Cămașa ASTRA 232 P din Fântâna-Hoghiz, de la sfârșitul secolului XIX ori începutul secolului XX, oferă analogia foilor, a clinilor și a cusăturilor. Gospodăria din Fundu Moldovei face lizibilă distincția dintre portul de sărbătoare și lucrul curent. Vârsta exactă, forma pălăriei, manșeta, fibra și închiderile hainei sunt alegeri de modelare cu atestare incertă pentru secolul XVII. Ținuturile târzii și păstrarea aceleiași haine peste prag aparțin ficțiunii. Geometria și materialele sunt originale. [Fișa INP și ASTRA](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F) · [Muzeul Național al Satului](https://muzeul-satului.ro/despre-noi/patrimoniul-muzeului/expozitia-permanenta-in-aer-liber/gospodaria-fundu-moldovei/)

Sursa canonică a identității și a mijloacelor este întâlnirea `petru` din `atelier/portraits/valley.gd`, cu scenele de la casă din `forest_tale.gd` și `oath_tale.gd`. Profilurile actorilor sunt `folk.gd` și `regions/{copper,glass,beyond}/people/profiles.gd`. Cheia separată `petru_taietor` rămâne urma de la bolniță.

## Săgeata scurtă

Un rest de pană verde din lucrul la săgeata lui Mihai rămâne prins la peticul cusut pe piept. Săgeata întreagă își urmează locul din poveste. Petru știe să-i arate fiului urma vânatului. Mihai vrea să afle unde se oprește omul și cum găsește drumul înapoi. Cu alegerea de la izvor, a doua crestătură îl lasă pe Mihai să pună propriul semn. Cu alegerea de la prag, săgeata rămâne îndreptată spre casă, iar tatăl își așază mersul după copil. Sunt observațiile mute ale celor două răspunsuri canonice. Portretul reia observația aleasă după încărcare, cu aceeași cheie `personal_encounters.petru`. Crestăturile și săgeata de pe prag sunt descrise în portret.

## Probe

- Godot 4.5.1 a importat toate cele patru GLB-uri prin `tools/cast_house.py check petru`. Exportul original cu Blender 4.5.3 se poate reface din `modele.py`.
- `proba.gd` verifică Esc, alegerea 0 de la tastatură, semnalul butonului 1, răspunsurile și observațiile, salvarea și revenirea, aliasurile, montajul și morfurile maxilarului, clipitului și privirii. Acoperă Codrul, vadul, streașina și trei stări din Tărâm, inclusiv dispariția la încheierea priveghiului.
- Au trecut `portraits_test` (71), `forest_test`, `oath_test` și probele actorilor din Câmpie și Munți. Proba generică a actorilor din Tărâm a raportat aceleași 46 de eșecuri cu pachetul și cu indexul gol. Proba dedicată lui Petru a trecut.
- Banca atelierului conține replica probată din questul Codrului. Cele trei replici canonice ale întâlnirii personale sunt disponibile ca subtitrări în instantaneul testat. Intrările lor audio lipsesc din banca existentă.
- Montajul compară actorul nemodificat cu montajul, frontal, la trei sferturi și din profil. Ținuturile arată montajul în lumina scenelor, de la distanță și în poziția de vorbire. Oferta, urmarea de la izvor și urmarea de la prag folosesc interfața și camera din campanie. Secvențele regionale folosesc cadre alese din poziții de repaus și de vorbire. Verificarea vizuală acoperă cadrele livrate. Integrarea în checkoutul de destinație rămâne la regie.

## Reluarea probelor

În proiectul privat asamblat cu pachetul, se copiază `proba.gd` și `randare.gd` în rădăcina jocului. Testul rulează headless cu opțiunea `--script res://proba.gd`. Randarea rulează cu `--rendering-method gl_compatibility --script res://randare.gd --`, dosarul de ieșire existent și unul dintre argumentele `atelier`, `ținuturi`, `portret`. Datele XDG, afișajul dedicat și lacătul GPU urmează contractul atelierului.
