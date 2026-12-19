# Comenzi de luptă

În luptele regionale folosești aceleași comenzi de atac, gardă și eschivă ca la vânătoare. Q folosește darul de clasă, U trage cu arcul Arcașului, E lucrează la obiectiv, iar Tab schimbă ținta. E rămâne ținut la roțile digului.

| Acțiune | Duel | Vânătoare |
| --- | --- | --- |
| Mers | A/D sau ←/→ | WASD sau săgeți |
| Taie | Clic principal sau J | Clic principal sau J |
| Lovitură grea | K sau clic mijlociu | K sau clic mijlociu |
| Taie sus/jos | Y/O sau W/S + J (și ↑/↓ + J) | Y/O sau U/O |
| Gardă | Ține L sau clicul secundar | Ține L sau clicul secundar |
| Eschivă | Spațiu în direcția ținută, implicit înapoi. Shift așteaptă o direcție. | Spațiu în direcția ținută, implicit departe de fiară. Shift așteaptă o direcție. |
| Pavăză | I | I |
| Dar de clasă | Q | |
| Arc | U, la Arcaș | |
| Cameră | | R recentrează. Alt/Option + tragere rotește cu cursorul liber. |

## Interfața pentru scene

- `CombatInput.new()` din `res://controls/combat_input.gd`. Apelează
  `handle_event(event, allow_mouse)` din `_unhandled_key_input` și
  `_unhandled_input`. Marchează evenimentul ca tratat numai când întoarce
  `true`. Lasă E, Tab și alte acțiuni de obiectiv scenei regionale.
  Din `_input`, apelează `observe_release(event)` ca eliberarea să ajungă
  și când cursorul trece peste interfață.
- În pasul fizic, citește `movement()` și `guarding()`, apoi apelează
  `consume(dt, rig.can_act(dt))` o singură dată. `fighter_command(action)`
  traduce intenția. `STEP` și `DODGE` livrează aceeași comandă a luptătorului;
  folosește `step_direction` pentru direcția de la apăsare și un vector de
  retragere al scenei pentru `DODGE` neutru. Garda permite eschiva și pavăza.
- `side_on` restrânge mersul pe axa laterală și păstrează combinațiile pentru
  tăieturi. `legacy_u_high` păstrează U ca alias în vânătoare. Setează
  `allow_bow` și `allow_gift` doar dacă scena implementează acțiunile. Leagă
  `gift_requested` de metoda scenei, care verifică mana, starea și răgazul.
- Apelează `clear()` la dialog, pauză, restart, pierderea focalizării și
  ieșirea din luptă. `sync_pointer(Input.mouse_mode)` curăță starea la
  schimbarea modului cursorului. Duel și Skirmish expun `clear_combat_input()`
  pentru tranzițiile gestionate de campanie. Lasă clicul de recapturare camerei.
- Campania rezervă clicul de recapturare și trimite apăsările din vânătoare
  către `hunt.handle_combat_event` după rutarea interfeței. Tratează
  rotița și gesturile de cameră separat.
- Târgul și Câmpia consumă acțiunile din adaptor. Munții de Sticlă și
  Tărâmul Celălalt moștenesc controlerul Câmpiei. În aceste arene Q
  intră în buffer și se execută când luptătorul e pregătit. Câmpia
  păstrează starea lui E local, inclusiv eliberarea peste interfață.

Ordinea evenimentelor GUI și notificările pentru pauză și focalizare au fost
verificate în documentația Godot 4.5.
[Evenimente de intrare](https://docs.godotengine.org/en/4.5/tutorials/inputs/inputevent.html)
și [notificări Node](https://docs.godotengine.org/en/4.5/classes/class_node.html).

## Verificare

În copia izolată, rulează `godot --headless --path . -s tests/controls_test.gd`.
Rulează același script cu o fereastră pentru clicul de recapturare și Option/Alt.
