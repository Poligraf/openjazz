# OpenJazz on Pandory DX

## Build (on a Linux PC)

Needs CMake, Ninja and the pandorydx-toolchain checkout (default `/opt/pandorydx`), with the SDL 2.0.7
headers in `<sdk>/ports/.cache/inc207/SDL2/`.

```sh
sh ports/pandory/build.sh                                 # -> build/pandory/OpenJazz
sh ports/pandory/package.sh build/pandory /tmp/oj-dist    # -> openjazz.zip
```

Extract the zip onto the root of the card and put the game data into `pandory/openjazz/data/`.

## What the Pandory build changes (`-DPANDORY=ON`)

* Cabinet keys (`pandory_keys.h`, `pandory.cmake`): A jump/choose, B fire, C weapon, Start menu,
  Select pause, Start+D quit. Player 2's Start and Select act like player 1's.
* 320x240 canvas, integer scale by the renderer (`OPENJAZZ_SCALE=fit|stretch` to change).
* 16 ms frame cap (upstream only caps at 4 ms and relies on vsync).
* 16-bit audio with a retry when the card is busy; `audio:`, `display:`, `key:`, `profile:` log lines; crash note.
* Network off, internal log file off (the launcher captures stderr/stdout).

## Controls

| Cabinet | Key | Game |
|---|---|---|
| Joystick | arrows | move / look |
| 1 | A | jump, swim up, choose |
| 2 | B | fire |
| 3 | C | next weapon |
| 4-6 | D E F | nothing |
| Start | 1, 2 | menu / back |
| Select | I, 9 | pause |
| Start + 4 | | quit |

## Tests (PC, need the Jazz data)

```sh
sh ports/pandory/tests/buttons_test.sh <data folder> build/host-test
sh ports/pandory/tests/scaling_test.sh <data folder> build/host-test/OpenJazz /tmp/shots
sh ports/pandory/tests/text_test.sh <data folder>                     # menu text, device SDL under qemu
```

`tests/` needs PC SDL2 development files. Test hooks compile only with `-DPANDORY_TEST`.

## Known upstream limits

Saving works (upstream code newer than the 20260301 release); saves go to the game folder.
The build always uses the bundled libxmp-lite (`CMAKE_DISABLE_FIND_PACKAGE_libxmp`).
