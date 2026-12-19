# Încercările Câmpiei de Aramă

| ID implicit | Cheia luptei | Rezultatul armat | Rezultatul de ocolire | Galbeni |
| --- | --- | --- | --- | --- |
| `copper.convoy_guard` | `convoy` | Oamenii vămii lasă armele | Sandu trece cu carul după eliberarea frânei | 14 |
| `copper.levee_guard` | `levee` | Straja părăsește roțile | Jucătorul pune ambele cuie de siguranță sub pază | 18 |
| `copper.guardian` | `guardian` | Maica lasă cămașa ruptă de aramă | Maica eliberează singură urma de nume după deschiderea celor trei clapete | 25 |

Aceste rezultate fac loc muncii și mărturiei care urmează. Frâna și cuiele nu hotărăsc ce se întâmplă cu încărcătura sau cu stufărișul. `copper.convoy` și `copper.sluice` rămân ale planșelor. `copper.forge` păstrează cele două răspunsuri vechi. Așază întâlnirile noi înaintea lucrărilor cu care sunt legate în parcursul nou, fără să adaugi condiții retroactive la evenimente salvate.

## Legarea în campanie

- Povestea declară un `kind: 'encounter'` cu `combat: {0: 'convoy'}`, `counterplay_answers: {0: 1}`, două `choices` și `prompts: {0: 'Du-te la frână'}`. Folosește cheia de mai sus pentru fiecare luptă. Un eveniment poate avea și o a treia alegere de dialog. În acel caz, declară plata pe rezultat în `bout_rewards` dacă plata de dialog diferă. Răspunsurile câștigate în luptă nu apar în `prompts`.
- În `Campaign._advance`, înainte de rezolvarea paginii, `Bells.REGIONS.copper.encounter.try_start(self,bell_page,answer)` deschide lupta, ca în Târg. Funcția verifică evenimentul, răspunsul, locul și disponibilitatea. Folosește modul modal existent `court_combat` pentru intrări și sunet. Rezultatul trece prin `Campaign._resolve_bell` la confirmare. Retragerea și înfrângerea revin în același loc. R reia scena cu resurse și mecanisme refăcute.
- În `Journey.resolve_bell` și în recalcularea soldului la citirea salvării, `Catalog.reward` citește aceeași valoare din `reward_for(id,event,answer)`. Plata derivă din registrul existent. Un eveniment încheiat nu plătește a doua oară. Exporturile exclud `regions/copper/encounters/test_*.gd`.
- `page(id,data)` furnizează replicile pentru ID-urile de mai sus. O definiție de poveste poate declara propriile `speaker` și `words` pentru o situație sau un ID diferit. `make_bout(id,data,override)` creează un nod detașat; se poate folosi și pentru probele din afara campaniei.

În rafala a treia a Maicii, două jgheaburi primesc apă întâi, iar jgheabul de refugiu se umple mai târziu. Treci în urma unuia dintre primele valuri. Cu cămașa deschisă, Maica primește lovitura întreagă. Poți folosi același răgaz ca să deschizi clapeta activă. Fereastra vine după ce trece și ultimul front. La roți, poți ține **E** numai cât stai pe loc cu mâinile libere. O lovitură sau părăsirea mânerului întrerupe lucrul la roata curentă.

## Probe

Dintr-o copie importată, cu `XDG_DATA_HOME` privat:

```sh
godot --headless -s regions/copper/encounters/test_bout.gd
godot --headless -s regions/copper/encounters/test_campaign.gd
godot --headless -s regions/copper/encounters/test_campaign.gd -- well arms
```

Proba de campanie cere intrările din contract, pornirea din `Campaign` și plata în `Journey`. Matricea verifică traiectoria vârfului din geometria armei prin simulare, plus ratarea, pararea, pavăza, eschiva, spațiul dintre adversari, fronturile de apă și revenirea. Traseele complete folosesc mersul și acțiunile din simularea normală, inclusiv operațiile de ocolire. Timpii din jurnale sunt secunde simulate pentru trasee cunoscute.
