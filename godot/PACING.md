# Ritmul campaniei — punct de plecare

**Ediția `fc8b57b`, înainte de extinderea celor patru regiuni.** Acestea sunt durate simulate plus durata înregistrărilor pentru traseul principal, nu durate observate la jucători. Nu se însumează ramurile incompatibile, toate replicile din bancă sau toate activitățile opționale.

| Traseu | Mers | 6 dueluri | 48 de replici unice | Semnul de la horă | Subtotal |
| --- | ---: | ---: | ---: | ---: | ---: |
| Voinic | 117,9 s | 39,0 s | 534,5 s | 7 s | 11:38 |
| Arcaș | 117,9 s | 41,0 s | 537,2 s | 7 s | 11:43 |
| Descântător | 117,9 s | 44,3 s | 534,5 s | 7 s | 11:44 |

## Metodă și limite

Pe o copie izolată a jocului, în Godot 4.5.1, am instrumentat traseul din `tests/campaign_test.gd`, o dată pentru fiecare stil. Am numărat pașii de simulare la 120 Hz din mersul spre obiective și din `duel.simulate`, nu secundele de procesor. La fiecare interacțiune principală am identificat subtitrarea finală, inclusiv variantele alese, prin SHA-256. Am adunat o singură dată durata fiecărei înregistrări de pe traseu (numărul mostrelor de amplitudine din `sounds/ro.bank` împărțit la 25 Hz). Pentru toate stilurile am bugetat secvența completă de șapte secunde. Toate cele trei simulări au ajuns la finalul original fără erori.

Testul știe destinațiile și răspunsurile, luptă fără ezitare, folosește scutul magic și repetă atacul scurt. Nu măsoară orientarea, deliberarea, meniurile, durata probelor muzicale, reluările, misiunile opționale sau explorarea liberă. Un jucător poate sări peste replici; altul poate petrece mult mai mult timp descoperind lumea. Subtotalul nu este nici minim garantat, nici medie umană.

## Ce trebuie reevaluat la lansare

- Personajul care cunoaște deja drumul ajunge la vechiul final cu aproximativ **2 minute și 40 de secunde de mers și luptă**. Cele aproape nouă minute de voce nu rezolvă lipsa de decizii și acțiuni. Extinderea trebuie să înceapă și în sat, nu numai după final.
- Toate cele șase dueluri au fost câștigate cu aceeași tactică. Verifică dacă adversarii cer observație, poziționare și schimbări de ritm; evită simpla creștere a vieții sau a timpilor de așteptare.
- Pentru fiecare regiune separă timpul de joc activ, dialog, călătorie, reluări și conținut opțional. Măsoară cel puțin o rută completă, inclusiv întoarcerea acasă, fără a însuma alegerile incompatibile. Compară cu o rută alternativă. Raportează separat simularea, estimările și orice sesiune umană reală.

## Verificarea țintei de 6–10 ore

Auditul anterior cercetărilor și capitolului „Prima iarnă” a estimat **3–6,5 ore**, cel mai probabil **4–5 ore**. Criticul a estimat apoi **3½–8 ore**, cel mai probabil **4½–6 ore**, înainte de lucrările cu urmări dintre ținuturi și de a doua hotărâre din iarnă. Niciuna nu este o măsurătoare la jucători sau o estimare actualizată pentru această versiune. Traiectoria automată, durata tuturor variantelor audio și succesiunea de răspunsuri cunoscute nu pot dovedi atingerea țintei.

1. Rulează 3–5 sesiuni cu oameni care nu cunosc jocul, atât pe Linux, cât și în Chromium cu accelerare grafică (notează ce GPU folosește browserul, nu doar ce GPU are calculatorul). Folosește salvări și profiluri noi; nu da soluțiile sau lista de ramuri, dar lasă harta, jurnalul și indiciile normale. Repetă cu alți jucători după o revizie, nu cu aceiași oameni care știu deja răspunsurile.
2. Notează pentru fiecare episod versiunea, platforma, clasa, ocolurile alese și timpul activ. Împarte timpul fără suprapunere în luptă, dialog/alegeri, planșe, mers, încercări nereușite, explorare opțională și meniuri. Nu include încărcarea, pauzele AFK sau discuțiile cu observatorul; marchează abandonul separat.
3. După epilog, notează dacă jucătorul găsește singur continuarea, fără să i-o numești. În fiecare ținut notează și ce lucrare, cercetare sau poveste laterală a găsit fără îndrumare și dacă a văzut unde a ajuns rezultatul. Cronometrează separat timpul până la prima soluție și numărul încercărilor la fiecare planșă; în luptă separă durata reușitei de încercările pierdute. La capăt, notează jurământul ales și ce a rămas după reîncărcare, atât pe Linux, cât și în Web. Întreabă ce replici par grăbite sau nefirești, dacă mișcarea gurii distrage atenția și dacă jucătorul a înțeles avertismentele din duel înainte să fie lovit.
4. Foaie de notare pentru o sesiune: versiune, platformă, GPU/renderer și rezoluție; clasă; continuare găsită fără ajutor (da/nu); activitate, început și sfârșit activ, alegere opțională sau reluare; jurământ și rezultat la reîncărcare; observații în cuvintele jucătorului. Păstrează și abandonurile, nu doar cea mai lungă trecere. Testele scriptate sunt verificări de funcționare, nu sesiuni oarbe.
