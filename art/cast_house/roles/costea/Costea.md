# Costea

Vătaful lui Radu în vale, fostul vătaf judecat la Târg, fiul Smarandei. Funcția de slujitor cu răspundere explică haina îngrijită și închiderea bună la drum. Averea și vârsta exactă rămân nedeterminate. Favoriții, câteva fire sure și linia tunsorii sugerează un bărbat matur. Nasul și barbișonul sculpturii canonice rămân repere de profil. Tâmplele și deschiderea asimetrică a glugii dau noul contur. Referințe din joc: `folk.gd`, `regions/court/people/{actor,profiles}.gd`, `regions/glass/story/canon.gd`, `regions/beyond/story/canon.gd`.

| Ipostază | Croi și gest |
| --- | --- |
| Vale și conac | Glugă de drum cusută pe creștet, cu margine întoarsă. Foaia din față se strânge cu o copcă de corn. Patru fire în cruce întăresc buza buzunarului la locul unde degetul caută muchia banului. Vârful cu dintele lipsă și solzii se văd în buzunar. |
| Târg | Închidere îngustată și buzunar acoperit; se continuă jocul de mână al banului. Piesa de tâmple se așază sub gluga din custodie și pe capul descoperit la muncă. |
| Câmpia de Aramă | Capul descoperit arată părul pieptănat oblic. Stofa pală de drum și suprapunerea plată lasă mâna cu banul să urce. |
| Munții de Sticlă | Glugă cu deschidere adâncă și foaie mai lată pentru vânt. Buzunarul e închis sub îndoitură cât timp mâna ridică banul. |
| Tărâmul Celălalt | Postavul păstrat are întăritură discretă la piept. Buzunarul rămâne acoperit. Gestul către toarta străchinii aparține în continuare actorului. |

Stofa de drum continuă sumanul deja stilizat. Studiul lui Dragnea susține diferențierea de materiale și port între regiuni, epoci și trepte sociale. Gospodăria din Fundu Moldovei oferă o analogie târzie pentru diferența dintre straiele de lucru și de sărbătoare. Încrederea este medie pentru distincția de context și scăzută pentru croiul exact. Părul, închiderea și peticul sunt alegeri de atelier. Solzii și dintele sunt ale banului fictiv al Zmeului. [Anuarul Muzeului Etnografic al Transilvaniei, 2013](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-Transilvaniei_2013.pdf#page=66) · [Muzeul Național al Satului, Fundu Moldovei](https://muzeul-satului.ro/despre-noi/patrimoniul-muzeului/expozitia-permanenta-in-aer-liber/gospodaria-fundu-moldovei/)

## Întâlnirea

`role.json` adaugă observațiile mute în întâlnirea din `atelier/portraits/valley.gd`. Banul învârtit trădează vechiul reflex de a pune preț pe o vorbă. Pe lemn, la vedere, bunul înseamnă o pauză pe care o poate împărți cu celălalt. În pânză, degetul întâlnește un răgaz pe care îl poate păstra pentru sine. Jocul memorează alegerea pe cheia `costea`, iar revenirea redă răspunsul și observația acelei alegeri. Observațiile au loc în întâlnire. Modelul static al buzunarului arată obiceiul anterior alegerii. Schimbarea fizică a buzunarului ar cere un hook regizoral pentru starea întâlnirii. Mărturia despre Luca și hotărârea lui Costea la priveghi aparțin poveștii canonice.

## Reproducerea probelor

`modele.py` exportă opt GLB cu Blender Python în dosarul pachetului. `role.json` este manifestul de montaj. Pentru verificare, copiază `proba_*.gd` în rădăcina copiei asamblate Godot și folosește un XDG privat. `proba_joc.gd` se rulează headless. `proba_vizuala.gd` primește după `--` un dosar de ieșire existent și modul `bază`, `montaj` sau `scenă`. Randarea cere afișajul dedicat. Pentru `bază`, scriptul demontează straturile. Referința lui Radu folosește profilul canonic `manor`. Fiecare GLB vine cu materialele proprii și, pentru postav, cu textura încorporată. Sculptura canonică, shaderul, nuanțarea și canalele de expresie rămân în rigul existent.

## Rezultatul probelor

- Godot 4.5.1 a importat cele opt modele finale. Verificarea de geometrie și încadrare a directorului a rulat asupra catalogului final din copia privată. `portraits_test` a trecut toate cele 71 de întâlniri.
- `proba_joc.gd` a trecut 133 de verificări. Probează apariția ofertei în apropiere, închiderea cu Esc, declanșarea prin tastă și prin semnalul butonului, textul din ambele ramuri, încărcarea din fișier și revenirea pe alias. Montează în Vale, la Târg în custodie și la muncă, în Câmpie după urmă, la oglindă și prag în Munți, la priveghi și la roată în Tărâm. Verifică și absențele condiționate din Câmpie, Munți și Tărâm, precum și 720 de pași de simulare pe ipostază, nivelul tălpii, prinderea, privirea și clipitul.
- `probe/` conține comparațiile de dinainte și după, în lumină neutră, frontal, trei sferturi și profil. `radu-reper.jpg` oferă reperul de rang pentru Vale. Gluga adâncă umbrește profilul; în Târg gluga din custodie și înfățișarea fără glugă la muncă se păstrează. Dovezile finale de randare sunt din studio. Capturile regionale complete au depășit timpul alocat pe afișajul comun, iar montajul regional a fost confirmat prin proba de joc. Exporturile jocului și o parcurgere completă a campaniei rămân de verificat.
- Indexul capturat al băncii de voci are 0 din 3 intrări pentru întâlnirea personală. Replicile și cheia lor lexicală au fost păstrate, iar subtitrările au fost probate. Audiția acestor replici rămâne deschisă.
