# Strigoiul

În duelul 1 din Cimitirul Vechi, chipul are pomeți asimetrici peste obrajii scobiți, nas cu vârful căzut și șuvițe rare, lipite de tâmple. Trupul păstrează înfășurările și panourile de pe Fighter. Gulerul adăugat are față și dos, margine întoarsă, trei împunsături de prindere și fire desprinse în urma rupturii. Croiul și pământul prins la tiv sugerează trecerea prin solul rece de la cimitir. Nu se cunoaște numele său de om, vârsta, meseria, averea ori rangul. Chipul are proporții adulte, fără vârstă atribuită.

După duel, la `grave`, rămâne palma imprimată în brumă. Palma cu cinci degete e o adâncitură în stratul înghețat, luminată pe muchii. Dimensiunea este mărită pentru citirea din mers. Dorința canonică de a-și aminti cum se ține pâinea duce la două gesturi. Pâinea desenată lasă un semn lângă palmă. Mâinile ținute în jurul unei pâini imaginare dezvăluie vârfurile degetelor. Observațiile sunt mute și se repetă cu răspunsul salvat. Modelul urmei are o singură stare vizuală, conform contractului.

Duelul de la amurg și clopotele sunt stabilite de `godot/tale.gd`. Pragul `q ≥ 5`, cheia `strigoi`, titlul și replicile rămân cele din `atelier/portraits/{encounters,valley}.gd`. Straturile se prind pe `head` și `chest` în duel și pe `ground` în vale. Ochii, gura, priza și contactele de luptă sunt ale rigului existent.

## Izvoare

- Culegerea folclorică târzie a lui Pamfile justifică motivul general al strigoiului. Silueta, bruma și amintirea pâinii aparțin jocului. [Tudor Pamfile, Mitologie românească I, 1916, BCU Iași](https://dspace.bcu-iasi.ro/handle/123456789/71320)
- Fișa iei T123 din Vâlcea, de la sfârșitul secolului XIX, documentează pânza de in țesută și bentița la gât. Bentița e o analogie de construcție, cu distanță de epocă, statut și purtător. Reverul rupt și prinderea sunt ficțiune de atelier. [Institutul Național al Patrimoniului, T123](https://clasate.cimec.ro/Detaliu.asp?k=FD1BE68E2BED4D32A209677DF73B8439&tit=)
- Fișa locală `history/strigoi.md` citează textile funerare moldovenești de elită. Cantonarea lor în acel lot exclude deducerea unui port funerar universal pentru personaj. Nu s-au folosit imagini sau modele muzeale.

## Probe

- Godot 4.5.1 a validat cele trei GLB-uri, rutele și încadrarea textului cu `tools/cast_house.py check strigoi`. `preview.png` arată piesele separate, normalizate.
- Într-o copie redusă a scenei de duel, probele din `probe/` arată camera de joc, chipul din trei unghiuri, o comparație cu straturile ascunse și poza tăieturii joase. Straturile au urmat articulațiile, s-au demontat la schimbarea adversarului, iar datele de contact și muchia sabiei au rămas egale la montare. Randare OpenGL Compatibility. Urma a fost randată montată pe un plan la nivelul ancorei, în lumină neutră.
- Proba headless a rulat codul de întâlnire și de straturi din instantaneu, cu o vale minimă. A confirmat absența sub prag, apariția la `q=5`, oferta fără actor, cele două răspunsuri și observațiile la recitirea JSON, respingerea unei a doua alegeri și egalitatea replicilor trimise la voce. Proba nu a folosit interfața campaniei, încărcarea completă Journey sau redarea audio.
- Cota de disc a împiedicat importul unei copii complete. Rămân de verificat urma în valea randată, dialogul cu Esc și redarea vocilor în campanie.
