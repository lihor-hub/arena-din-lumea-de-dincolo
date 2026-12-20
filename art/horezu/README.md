# Drumul Hurezului

De la Podul de Piatră, urmează drumul către cimitir. Poarta din uliță duce la cruci și la pridvor. Poarta dinspre apus te scoate înapoi pe ulița care trece pe lângă atelier și fântână, până la Troița din munte. Drumul vechi dintre bifurcație și troiță închide circuitul. Dincolo de troiță, Poteca fagilor duce la Mănăstirea din nori. Zidurile joase marchează intrarea înainte de întâlnirea cu stareța Irina.

Mergi cu **WASD**, săgețile, crucea direcțională a manetei sau clic pe pământ. **M** sau butonul **Înapoi / Select** al manetei deschide harta. Alege un reper cu mouse-ul ori cu săgețile și **Enter**, respectiv crucea direcțională și **A**. La atelier, la fântână și la pridvor cercetezi cu **E**, **Enter** sau **A**. Poți așeza semnul de lut pe poliță ca să vezi unde cotește ulița. Așezarea rămâne vizibilă până la reîncărcare.

## Proveniență și drepturi

Baza este Epic Desktop, revizia `f0c68a693fbe45c978060e8bb513a9d249374895`. Extinderea păstrează separarea între ediția HTML și jocul Godot. Pentru date, analogii regionale și ficțiunea jocului, vezi [documentarea](HISTORY.md).

Cele 12 fișiere `godot/art/horezu/*.glb` provin din geometria, paleta și textura procedurală originale ale generatorului [build.py](build.py). Formele din `godot/horezu/`, harta, textele noi și recuzita de lut fac parte din aceeași contribuție originală. Sursele istorice au fost consultate pentru documentare. Documentul consemnează proveniența și drepturile existente ale proiectului. Fonturile păstrează [licențele din jocul de bază](../../godot/fonts/LICENSE.txt). Vocile păstrează [atribuirea distribuției de bază](../../godot/README.md#glasurile-personajelor).

Modelele se regenerează dintr-o copie de lucru cu Python-ul Blender și `bpy`. Fișierele `.glb.import` și `.uid` din surse se păstrează la copiere. Godot 4.5.1 își generează cache-ul la primul import al copiei.

## Probe locale

Într-o copie separată, importă `godot/` cu Godot 4.5.1 și rulează scripturile de mai jos. Folosește directoare de date private. Proba de navigație scrie în cele trei sloturi ale copiei.

```sh
godot --headless --path godot --editor --import --quit
for test in horezu_loop horezu_navigation horezu_architecture horezu_life; do
    godot --headless --path godot -s "res://tests/${test}_test.gd" || exit
done
```
