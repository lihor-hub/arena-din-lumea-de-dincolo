# Bătrânul clopotar

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `montaj.png`, `explorare.png`, `oferta.png`, `alegere-0.png`, `alegere-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

[Dosarul de montaj](role.json) pune capul și vesta pe actorul `villager` din vale. Bătrânul clopotar vorbește în piață, inclusiv la miezul nopții în ajunul Sânzienelor. Are o slujbă în obște. Numele propriu, averea și hirotonirea rămân neprecizate. Ignat are cheie și portret proprii. La conac, grăjdarul preia același actor și straturile clopotarului se desprind. Repere canonice în instantaneul atelierului: `midsummer.gd`, `valley.gd`, `atelier/portraits/{valley,encounters}.gd` și `regions/beyond/people/profiles.gd`.

## Formă și lucru

- Calota din pâslă are creștetul lăsat într-o parte, tiv rulat, cusătură laterală și petec roșcat, prins cu puncte vizibile și cu un colț lăsat liber. Ca să asculte, bătrânul poate ridica tivul de lângă ureche. Pâsla, cămașa, vesta fără mâneci și opincile alcătuiesc un port civil potrivit serii în piață.
- Tâmplele cărunte, barba tunsă jos pe bărbie și podul nasului ușor arcuit schimbă conturul. Suprafața nasului, modelată pe o plasă nouă deasupra reperelor rigului Folk, preia gradația pielii la margini. Ochii, pleoapele, gura, mustața și controlul expresiei rămân ale actorului.
- Pe vestă se văd două foi tivite, o întăritură cusută pe umărul de lucru și o cheotoare scurtă cu nasture cioplit. Lungimea foilor și răscroiala lasă mânecile libere. Stofa e întreținută și cârpită la locul solicitat. Cămașa și broderia din rig rămân la vedere la horă.

## Întâlnire

Petecul rămâne același obiect din portret. Când nu mai prinde bătaia mică de aproape, clopotarul caută un loc al lui la nivelul pieței. Dacă jucătorul bate măsura în laviță, bătrânul își netezește petecul și ține palma pe lemn pentru data când trage altcineva. Dacă i se arată locul unde se opresc dansatorii, își ridică tivul lângă ureche și așteaptă să se oprească pașii. Cele două observații mute vin după replicile canonice și reapar la revenirea din salvare. Numele, alegerile, cuvintele rostite și întâmplarea de la miezul nopții sunt cele ale jocului. Gesturile din observații sunt proză de portret.

## Izvoare și limite

- Foile croite drept, cantul cusut și economia decorului la o îmbinare sunt analogii constructive. Piesa ASTRA este din Fântâna-Hoghiz, de la sfârșitul secolului XIX sau începutul secolului XX. Localitatea, fibra și ornamentul piesei rămân documentare. [ASTRA, cămașa 232 P, fișa INP](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)
- Intervalul 1650–1700 este reperul comun al atelierului. Croiul vestei ușoare, forma căciulii, părul și reparația sunt interpretări pentru Vale, cu încredere scăzută ca reconstituire vestimentară exactă. Încrederea în nume, funcție, anotimp și loc vine din scenariul jocului. Aspectul fibrelor, proporția petecului și punctele lărgite servesc lizibilității în joc. [Fișa istorică a clopotarului](../../history/clopotar_vale.md) · [Ghidul atelierului](../../history/guide.md)
- Geometria, materialele și observațiile sunt originale. Scriptul Blender folosește capul canonic `villager.glb` din instantaneu doar ca reper de montaj și gradație pentru podul nasului. Resursele GLB finale au geometrii și materiale încorporate. [Proveniența rigului de bază](../../../atelier/heads/README.md)

## Probe

- Piese izolate și montaj în lumină neutră, cu versiunea inițială, montajul din față, trei sferturi și profil, plus Ignat pentru comparație.
- Piața, oferta, lavița și marginea horei sunt capturi ale interfeței jocului din copia de probă.
- Godot 4.5.1 a importat cele două GLB-uri. [Proba dedicată](proba_joc.gd) verifică montarea, rotația cu capul, canalele de clipit, privire și gură, materialul feței, vorbitorul de la vestire, schimbul cu grăjdarul, proximitatea, ieșirea cu Esc și ambele alegeri păstrate pe cheie. `portraits_test` a trecut 71 de întâlniri, iar `bells_test` și `campaign_test` au trecut în copia privată.
- Banca audio a instantaneului nu conține cele trei replici personale ale clopotarului sau replica de la miezul nopții. Perechile vorbitor–text din registrul personal coincid cu scenariul. Probele folosesc subtitrări și copia privată fără muzică. Capturile folosesc randarea Compatibility pe afișajul dedicat. Proba de explorare arată declanșatorul; ghirlandele pieței acoperă parțial corpul.
- Pentru refacere, rulează [scriptul de modelare](modele.py) cu Python din mediul Blender. [Proba de studio](proba_studio.gd) și [proba din joc](proba_joc.gd) se rulează ca scripturi Godot din copia asamblată cu această cheie. Studioul primește după `--` calea imaginii. Proba din joc primește opțional după `--` un dosar de capturi existent.
