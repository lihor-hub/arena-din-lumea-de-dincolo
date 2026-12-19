# Oamenii din Câmpia de Aramă

| Cine | Lucru și mărturie |
| --- | --- |
| Rada | Citește crestăturile cu degetul. A rămas cu întrebarea despre cheia ocnei după ce Zmeul a cerut aramă și oameni. |
| Șerban | Ridică cleștele și privește pe rând peste ambele fălci. Ține loc la masă pentru Luca. Între vizite se îngrijește de ce a rămas din foaie. |
| Lina | Măsoară cu calibrul cu două fălci. După lucrări se mută lângă roată; dacă rămâne mâl în angrenaj, coboară la dig. Într-o ramură lasă instrucțiuni de strajă; în cealaltă discută refacerea pontonului cu Tudora. |
| Sandu | Întoarce cârligul cu care trage de ham. După convoi ține straja vadului. Arama recuperată și arama lăsată la țăruș au replici separate. |
| Tudora | Trece mâna pe lângă mosoarele suveicii. Lasă pridvorul după lucrările la stăvilar și după mărturia ei și se duce să vadă ce i-a rămas din stuf. |
| Oana | Ține dreaptă cana cu toarta spre ușă, chiar și când se întoarce după cineva. O pregătește pentru o mână pe care n-o mai poate numi. |
| Ilinca, Costea și Petru | Ilinca mărturisește la foi după copiile din Târg și relația aleasă. Costea poate veni după urma lui Luca dacă ispășește. Petru păstrează chipul și arcul din codru; cântecul, numele și lutul schimbă ce își amintește. |

La distribuția stațiilor se adaugă martorii din `story/canon.gd`: omul fără nume (apoi Achim, cu același chip), Maica de Aramă și Pavel. Profilurile lor sunt în `Profiles.WITNESSES`; aceeași fabrică îi montează, dar intrarea și plecarea lor țin de poveste.

`cast(data)` păstrează forma `nume: [id Folk, site_id, deplasare]`. Același nume apare în `speaker`. `page(id,data)` deservește mărturiile confirmate de poveste. `ambient_page(site,data)` dă replici repetabile după verificarea evenimentelor și pragurilor. Niciuna dintre funcții nu modifică salvarea. Lipsa unui rezultat la convoi sau stăvilar păstrează stația și replica de început.

Pentru montarea actorilor croiți, `RegionSpace.restore` apelează `Catalog.REGIONS[region].people.create_actor(speaker,data)` în Câmpie și în Târg, cu fallback la Folk când primește `null`. `Campaign` folosește `ambient_page` pentru indiciul de apropiere și după tratarea evenimentului ori a pragului la **E**. Actorii stau pe amprentele existente; schimbarea stației se face la reconstruirea etajului din registru. Dialogul folosește regia și animația facială existente, cu gesturi ale mâinii libere și pauză în lucru.

Cele opt recuzite GLB se refac din rădăcina depozitului cu `python art/copper/people/tools.py` într-un mediu cu Blender 4.5 / bpy. Originea uneltei este priza mâinii drepte. Pentru răboj, calibru, suveică și dosar, punctul pentru palma stângă se află în `actor.gd::TOUCH_POINTS`, în coordonatele uneltei. Arcul păstrează geometria și tolba lui Petru.

După importul într-o copie privată, cu `XDG_DATA_HOME` separat, rulează `godot --headless -s regions/copper/people/test_people.gd`. Adaugă `-- --factory` ca să verifici și fabrica de actori și intrările din campanie. Proba măsoară priza, tălpile, distanța recuzitei față de sol, materialele, articulațiile, subtitrările, stațiile de pe ambele trasee și prim-planul la intrarea în dialog. Marcarea pașilor pe hartă și durata jocului au probe separate.
