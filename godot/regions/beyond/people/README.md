# Oamenii din Tărâmul Celălalt

La prag, clopotarul desface o funie care nu mai trebuie trasă. La roată, Smaranda
încearcă marginea străchinii înainte să-i ceară lui Costea să țină lutul. Tecla
împletește trestie pentru streșini și se ceartă cu Sânziana pentru un picur.
Iovan caută cuiul din limba de clopot, iar Zmeul își cercetează răbojul înainte
să promită o leafă. Obiectele acestea sunt și lucrul pe care îl lasă din mână
când cineva se apropie.

- `cast(data)` oferă rândurile de bază `[id Folk, site_id, Vector3]` și
  păstrează vechea distribuție pentru jucătorii care au trecut de război.
  `staged_cast(data)` aplică regia din `story/canon.gd`; `RegionSpace` o
  folosește direct. Frații care au scris nu apar lângă scaune înainte de
  jurământ, iar plata lui Achim și plata lui Luca folosesc martori diferiți.
- `create_actor(speaker, data)` oferă modelele articulate și păstrează
  `react()`, `speak()`, `speech_open`, `head` și `look.hat` pentru
  conversația jocului. Achim își păstrează modelul din Câmpia de Aramă.
  Actorii rămân în amprenta de coliziune și își schimbă locul când scena e
  înregistrată. Mâna ține unealta în același punct, iar cealaltă o susține
  doar în partea activă a mișcării.
- `page(id, data)` oferă pagini `speaker/words` și, unde e cazul, schimburi
  de replici în `lead_in`. `ambient_page(site, data)` oferă replici
  repetabile fără să scrie în registru, numai dacă vorbitorul e la locul lui.
  `Campaign._region_ambient()` trece distribuția montată deja. Scenele și
  pragurile au prioritate. Schimburile din `lead_in` merg prin mecanismul
  de dialog existent.

Pentru refacerea celor zece unelte, rulează cu Blender 4.5 / bpy din
rădăcina depozitului.

```sh
python -B art/beyond/people/tools.py
```

Ține originea fiecărei unelte la priza din dreapta. Când schimbi forma,
verifică și punctul din `profiles.gd` pe care îl atinge mâna stângă.
Scriptul folosește primitivele și exportul deja folosite la Munții de Sticlă.

Dintr-o copie Godot privată, cu un `XDG_DATA_HOME` separat, după import:

```sh
godot --headless -s regions/beyond/people/tests/test_people.gd
godot --headless -s regions/beyond/people/tests/test_motion.gd
```

Proba construiește distribuția, citește replicile din registre vechi și
noi, apoi măsoară tălpile, articulațiile, priza, suprafața uneltelor,
clipitul și oprirea lucrului în timpul conversației. Montează satul
înainte și după hotărâri și verifică accesul și unghiul de dialog de la
punctele de apropiere.

`test_motion.gd` probează mersul, alergarea, virajul și oprirea la 30,
60 și 120 de pași pe secundă, pe plat și pe pantă. Măsoară reperele
tălpilor și lungimea brațului, apoi verifică glezna, clipitul, maxilarul
și priza la ținte greu de atins. Este o probă automată de poziție.
