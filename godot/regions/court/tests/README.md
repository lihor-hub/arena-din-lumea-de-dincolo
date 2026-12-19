# Probe locale

Într-o copie privată importată, cu `XDG_DATA_HOME` separat de joc:

```sh
for ruta in 0 1 2; do godot --headless -s regions/court/story/tests/walk_test.gd -- "$ruta"; done
for stil in 0 1 2; do godot --headless -s tests/bells_test.gd -- "$stil"; done
```

Prima probă joacă dintr-un epilog vechi prin cele trei clase, ambele drumuri spre Câmpia de Aramă și reîncărcarea din târg. A doua pornește dintr-o salvare fără `bells`, reîncarcă vechiul registru de numai patru evenimente de târg și verifică drumul până la întoarcerea din Tărâmul Celălalt. Probele pe module sunt documentate în directoarele lor.
