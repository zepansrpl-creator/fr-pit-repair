# Model mechanika

`crew_v2.zip` w głównym folderze powstaje z tych skryptów: `python3 paint.py`, potem `python3 write.py`.

- Ciało i wagi kości: MakeHuman (`makehuman/data`, licencja CC0 1.0), ścieżka w `body.py`.
- Kombinezon, rękawice, buty, kask, pistolet i tekstury: FR Pit Repair.
- Logo: FR Mods.
- `bake.c` i `ren2.c` trzeba najpierw skompilować: `gcc -O3 -march=native -ffast-math -shared -fPIC bake.c -o bake.so -lm` (to samo dla `ren2.c`).
- Lekka wersja siatek (`_far`) wymaga `pip install meshoptimizer`. `crew_v1.zip` zostaje w repo dla starszych wersji skryptu.
