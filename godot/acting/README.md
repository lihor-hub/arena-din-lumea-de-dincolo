# Jocul actoricesc în dialog

Campania folosește în continuare `Conversation.begin` și playerul de voce existent. Cadrele pornesc din dreptul ochilor, țin cont de teren și de obstacole și păstrează chipul deasupra subtitrării. Dacă nu se găsește un cadru liber, camera rămâne la poziția anterioară și vocea urmează actorul ales. La ieșire se refac poziția camerei, orientarea actorului, vizibilitatea și starea de mers. Pauza SceneTree oprește scena.

Pentru paginile personale, în `Campaign._personal_scene` cheamă `valley.conversation.begin_actor(valley, page.actor)` după `_screen('personal')` și înainte de `_read_aloud(words)`. Actorul poate lipsi la urmele citite. Apelul păstrează identitatea lui Mihai și pe cea a personajelor prezentate cu un alt nume. `begin_hero(valley, interlocutor)` pregătește o replică de erou scrisă în scenariu. Trimite apoi textul existent și `conversation.actor` la playerul de voce. Simplul fapt că eroul ascultă produce privire și un gest discret de încuviințare. Păstrează ordinea din `Campaign._screen` la închidere: întâi `voice.clear()`, apoi `conversation.finish(valley)`.

Banca de voci oferă amplitudinea a 25 de eșantioane pe secundă. Mandibula urmărește această curbă, iar deschiderea gurii și rotunjirea buzelor folosesc aceeași energie. Fonemele ar necesita propriile marcaje temporale. Fără un clip sau cu sunetul oprit, interlocutorul păstrează reacțiile de ascultare.

Surse primare consultate

- [Godot 4.5 AudioStreamPlayer](https://docs.godotengine.org/en/4.5/classes/class_audiostreamplayer.html) documentează poziția streamului și faptul că semnalul `finished` nu se emite la `stop()`. De aceea oprirea trece prin metoda existentă `Voice.silence`, care închide gura imediat.
- [Godot 4.5 Camera3D](https://docs.godotengine.org/en/4.5/classes/class_camera3d.html) documentează FOV și proiecția pe ecran. Cadrajul folosește FOV-ul camerei existente, iar testul măsoară locul ochilor în imagine.
- [Godot 4.5, pausing games](https://docs.godotengine.org/en/4.5/tutorials/scripting/pausing_games.html) explică suspendarea nodurilor și a redării audio prin SceneTree. Testul verifică înghețarea camerei, a feței și a poziției eroului.

Într-o copie fără `.godot`, cu directoare XDG private, importă mai întâi cu `godot --headless --editor --import --path "$copie"`. Rulează apoi:

```sh
godot --headless --path "$copie" --script res://tests/acting_test.gd
# Pentru captură, rulează în sesiunea grafică de test.
godot --path "$copie" --rendering-method gl_compatibility \
  --audio-driver Dummy --resolution 1280x720 --script res://tests/acting_test.gd -- "$capturi"
```

Creează directorul de capturi înainte de rulare. Testul verifică mostrele decodate din clipurile Ogg reale printr-un bus de test cu `AudioEffectCapture`. Nu e nevoie de un dispozitiv de sunet fizic.
