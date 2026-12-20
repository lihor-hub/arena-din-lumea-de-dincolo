# Ileana Ielelor — Cununa albă cu un loc gol

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `proba-cap.png`, `proba-lac.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Identitate:** `ileana`; actorul `dance`, mutat de Vale din Poiana Ielelor la Lacul Ielelor (`forest` 5/9 sau `oath` 9). În Câmpie, Petru amintește cântecul; nu există o a doua Ileană de costum. `folk.gd`, `valley.gd`, `atelier/portraits/valley.gd`, `forest_tale.gd`, `oath_tale.gd`, `regions/copper/people.gd` sunt reperele din instantaneu. Ființă a horei, cu înfățișare adultă, fără vârstă, avere sau rang omenesc confirmat. Nici Ileana Simziana, nici copila Sânziana.

## Croi și semn

- **Cap:** cunună căptușită, cu două pâlcuri inegale de flori și un gol citibil între două bucle întoarse; surfilul ține căptușeala pe suportul mai vechi. Șuvițele măturate la tâmple lasă urechea, obrazul, sprâncenele și linia mandibulei să lucreze cu lumina, fără mască rigidă peste față. Părul de bază, cozile, mesh-ul animat, nuanța și aura rămân ale actorului.
- **Port:** o foaie tăiată pe bie cade din dreptul gulerului în brâul cusut. Două foi în clin, pe deasupra șorțului și fustei, lasă mantia existentă să se miște în spate. Tivul de jos e întors și mai întunecat, ca o pânză care a atins iarba cu rouă. Același port de horă lângă apă; nu presupune garderobă, anotimp exact, sărăcie sau lux de curte. Gestul moștenit al palmelor ridicate rămâne liber.
- **Alegere:** textul rostit, titlul, indicii răspunsurilor și cheia de salvare sunt neschimbate. Cu ieșire către potecă, o pereche se dă în lături la pasul următor. Cu lecția de la margine, Ileana marchează măsura fără să tragă călătorul în cerc. Sunt observații mute în aceeași întâlnire, nu două scene noi, animații noi sau schimbări ale questului lacului.

**Temei și limite:** [Pamfile, *Mitologie românească I*, 1916](https://dspace.bcu-iasi.ro/handle/123456789/71320) este reperul folcloric consemnat în fișa regiei; data e a consemnării, nu a poveștii. [Ia T123, Vâlcea, sfârșit de sec. XIX](https://clasate.cimec.ro/Detaliu.asp?k=FD1BE68E2BED4D32A209677DF73B8439) este analogia târzie pentru logica prinderilor și a cusăturii, nu dovadă de port din 1650–1700 ori de port al ielelor. Croiul, florile și trecerea de la alb la verdele de apă sunt ale ficțiunii. Geometria și materialele sunt originale; nu s-au folosit imagini muzeale sau scanări.

## Probe

- Godot 4.5.1, `tools/cast_house.py check ileana`: trei GLB-uri importate și validate. Sursa de regenerare este `modele.py`, cu `bpy` 4.5.
- Copie privată, `proba.gd`: zero erori. Montaj pe `head`/`torso`/`hips`; nuanța feței și aura păstrate; clipit 1,00, deplasarea privirii 0,67, maxilar 0,85 într-o secvență cu apropiere și vorbire. Registrul canonic de voci identic pentru Ileana, inclusiv răspunsurile. Verificate scrierea ambelor alegeri și reluarea lor fără suprascriere, plus încărcarea unei salvări fără întâlniri personale. `oath_test.gd`: zero erori.
- Portret și corp întreg, montate pe `Folk dance` + `Tailor`. De la stânga: control canonic, montaj frontal, trei sferturi, profil (portret) sau aproape spate (corp întreg). Lumina rece aproximează lacul; sunt probe de studio, nu capturi din locație. Script: `randare.gd`, argumente după `--`: calea PNG și `cap` sau `lac`.
- Pentru reluare, copiază scriptul ales într-o singură copie asamblată/privată a jocului și rulează-l cu `--script`; folosește XDG izolat și lacătul GPU la randare. Nu s-au rulat scena completă, dialogul cu Esc/clic, banca audio sau verificarea vizuală la camera reală de explorare. Căile și condițiile de mutare au fost citite din sursă; probele de montaj folosesc același actor și același strat în ambele stări, fără a reconstitui decorurile.
