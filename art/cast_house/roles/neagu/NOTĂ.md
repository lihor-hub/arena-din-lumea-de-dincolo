# Vraciul Neagu la Izvorul Tămăduirii

**Cheie** `neagu` · **actor** `spring` · **formă** `vale`

`role.json` montează scufia și haina pe articulațiile capului și ale trunchiului. `modele.py` regenerează cele două modele GLB cu Blender 4.5 și modulul `bpy`. Modelele au materiale proprii, încorporate, și folosesc spațiul local al articulațiilor din Godot.

## Chip și port

Neagu are pomeți lați, arcadă joasă, nas proeminent și bărbie îngustă. Am păstrat aceste repere din sculptul canonic și le-am încadrat cu o deschidere asimetrică a glugii, cusătura creștetului ușor deplasată și șuvițe cărunte pieptănate spre tâmplă. Șuvițele și dublura lasă arcadele, pleoapele și gura să lucreze. Barba scurtă și felul în care apleacă fruntea spre vas îl individualizează lângă barba lungă și crucea lui Onufrie. Mantia, mânecile, opincile și flaconul din mâna dreaptă aparțin costumului existent.

La izvor poartă peste cămașă o haină civilă de lucru, cu două foi suprapuse, baiere scurte și tiv întunecat de umezeală. Capetele baierelor rămân strânse deasupra gurii vasului. Un ulcior de lut în chingă are talpă îngustă, toartă lipită sub buză și dop învelit cu in. Un astfel de strat de lână face parte din interpretarea unui popas umed într-un ținut subcarpatic de joc, în vecinătatea sărbătorii de Sânziene. Tâmplele cărunte și îngrijirea pânzei sugerează un adult trecut de prima tinerețe. Mijloacele și vârsta lui precisă rămân necunoscute. Plasa de haină păstrează la vedere marginea mantiei și mânecile, care au deja propria mișcare.

## Poveste și surse

Registrul `atelier/portraits/valley.gd` îl numește Vraciul Neagu și fixează deja dopul învelit în in și grija de a spune că încă cercetează apa. `threads.gd` îl pune la izvor cu tăietorii lui Radu și cu hotărârea pentru Petru tăietorul sau bradul Mumei. Aici se atestă îndeletnicirea de lecuire, fără rang civil ori venit menționat. Mantia și flaconul se văd în `folk.gd` și `tailor.gd`.

Am mutat accentul titlului pe nodul de in. Replica, vocile, opțiunile și memoria canonică rămân aceleași. În prima urmare, nodul îi dă cuiva un semn să aștepte lângă Neagu. În a doua, ulciorul răsturnat lasă tăcere pentru ce are omul să-i arate. Sunt observații mute la pagina întâlnirii, recitite după încărcare pe baza alegerii memorate. Vasul de popas modelat în chingă explică textura și semnul din scenă. În contractul montajului static, răsturnarea vasului de la izvor este redată în textul urmării.

Croiul din foi, tivurile și economia de material au ca reper constructiv fișa unei cămăși târzii din Fântâna-Hoghiz. Analogia nu fixează fibra, croiul sau vârsta portului din Vale la 1650–1700. Culoarea, îmbinările glugii, lutul și chinga sunt interpretări originale. [ASTRA, cămașa bărbătească 232 P, fișa INP](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)

Inventarul istoric al bolniței Hurezilor confirmă cadrul monastic de îngrijire folosit ca reper regional. Neagu îngrijește oameni la izvor în ficțiunea jocului, iar sursa nu-i atribuie un oficiu ori un port de bolniță. Regulile apei vii și moarte vin din joc. [Constantin Mănescu, Bolnița Mănăstirii Hurezi, Acta Moldaviae Meridionalis XXXIX](https://biblioteca-digitala.ro/reviste/Acta-Moldaviae-Meridionalis/39_Acta-Moldaviae-Meridionalis_XXXIX_1_2018_098.pdf)

## Probe

- Godot 4.5.1 a importat ambele modele cu `cast_house.py check neagu`. `preview.png` arată piesele normalizate separat.
- `proba.gd` se copiază într-un proiect privat asamblat, de exemplu ca `res://proba_neagu.gd`. Proba a găsit oferta în starea inițială și la cei trei pași ai lui Neagu din firul Izvorului. A deschis portretul cu H și a închis cu Esc, verificând revenirea camerei. A exercitat tastele și semnalul de buton, salvarea fără registru personal, date opționale greșite, ambele alegeri, reîncărcarea și independența alegerii apei.
- `portraits_test` a trecut 71 de întâlniri, `campaign_test` a trecut campania, iar `folk/test_folk.gd` a trecut probele de costum, recuzită și reacție pentru patru actori. Proba de rol a verificat priza existentă a flaconului și prezența canalelor de privire și clipire.
- Banca atelierului nu conținea cele trei replici personale. Banca actuală a jocului le are pe toate. Proba vocală a extras temporar în copia privată numai cele șase clipuri Neagu, inclusiv cele trei din firul Izvorului. Pachetul predat nu conține sunet.
- Randările din `probe/` folosesc același actor și același montaj ca jocul din copia privată. `studio.png` arată, în ordine, pe Onufrie, pe Neagu înainte și pe Neagu cu costumul montat, la trei sferturi și din profil. `izvor.png` arată mantia din spate la distanță de joc. `portret.png` și cele două imagini ale urmărilor arată pagina reală a întâlnirii la Izvorul Tămăduirii. Cadrele fixe permit verificarea ocluziei în ipostazele fotografiate. Rămâne de parcurs o probă vizuală continuă a gestului și a marginilor în toate pozițiile. Integrarea în checkout-ul activ aparține regiei.
