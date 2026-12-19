# Toma · repere pentru sculptură

Surse primare consultate în această iterație. Fișierele descărcate pentru studiu nu intră în proiect; `sculpt.py` generează geometria și culorile de la zero.

| Sursă | Aplicare în model |
| --- | --- |
| [OpenStax, *The Skull*, secțiunile Orbit și Mandible](https://openstax.org/books/anatomy-and-physiology-2e/pages/7-2-the-skull) | Marginea supraorbitală susține sprânceana, iar zigomaticul duce volumul de sub orbită către tâmplă. Fereastra pleoapei este racordată la aceleași inele ale feței. Fosa mandibulară din fața urechii motivează cursa mai mică la articulație și deschiderea mai mare în față. |
| [Evinger, Manning și Sibony, măsurători ale pleoapei superioare](https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=EXT_ID:1748560%20AND%20SRC:MED&resultType=core) | Închiderea pleoapei e mai rapidă decât revenirea. Driverul rezervă aproximativ 44 ms pentru închidere și 101 ms pentru menținere/deschidere, cu amplitudinea mai mare la pleoapa superioară. Timpii sunt valori artistice, nu medii preluate din studiu. |
| [Guitton și Volle, experimente de orientare în plan orizontal](https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=EXT_ID:3655876%20AND%20SRC:MED&resultType=core) | Pivotul irisului este centrul globului; `set_gaze` oferă orientarea rapidă, de amplitudine mică, în cadrul capului. Nu implementează urmărirea unei ținte 3D sau coordonarea cu gâtul pentru abateri mari. |
| [Weinberg et al., proiectul 3D Facial Norms](https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=EXT_ID:26492185%20AND%20SRC:MED&resultType=core) | Repere antropometrice în loc de forme atribuite unei populații. Pleoapele, plecarea nasului și prinderile sunt comune; diferențele de chip se citesc în profilul bărbiei și în lățimea mandibulei. Nu am descărcat datele participanților sau imagini. |
| [MakeHuman MPFB, `base.obj` fixat](https://raw.githubusercontent.com/makehumancommunity/mpfb2/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data/3dobjs/base.obj) · [licența aceluiași commit](https://raw.githubusercontent.com/makehumancommunity/mpfb2/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.md) | Manechin CC0, SHA-256 `8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c`, 13.380 poziții în grupul `body`. În proiecție frontală, două benzi orizontale de control au semilățimi .6072 (Y=6,60±.12) și .8793 (Y=7,20±.12): raport .69. Am folosit doar ordinea de mărime pentru trecerea de la mandibulă spre pomeți; volumul jocului păstrează o proporție stilizată. Niciun vârf, UV sau aspect al materialului nu a fost copiat. |

## Regenerare

Cu Blender Python 4.5 din rădăcina proiectului: `PYTHONDONTWRITEBYTECODE=1 python art/heads.py --hero-only --out "$copie_privata/art"`. Exportă doar `voinic.glb` și `atelier/hero/tomagroom.glb`; nu atinge corpurile, animația lor sau capetele inamicilor.
