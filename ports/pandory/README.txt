OpenJazz for Pandory DX
=======================
An open-source engine for Jazz Jackrabbit (1994). Project: https://github.com/AlisterT/openjazz
This port:   https://github.com/Poligraf/openjazz (branch pandorydx)

WHAT YOU MUST ADD
  The original game's data files (shareware or your own copy) are NOT included.
  Copy them into   <card>/pandory/openjazz/data/
  (PANEL.000, MENU.000, LEVEL0.000, BLOCKS.000, SOUNDS.000, *.PSM, *.0SC, *.0FN ...)
  File names may be upper or lower case.
  Without them the game closes at once; openjazz.log says "Unable to find game data files".
  The shareware release comes as a DOS installer (JAZZ1X.EXE inside a zip): open the
  .EXE with 7-Zip on a PC and copy what is inside.

CONTROLS
  Joystick        move, look up / down
  A (button 1)    jump, swim up; choose in menus
  B (button 2)    fire
  C (button 3)    next weapon
  Start (1 or 2)  open / close the game menu; back in other menus; skips the story screens
  Select (I or 9) pause / resume
  Start + D       quit to the front end at once (hold Start, then press button 4)
  Buttons D, E, F alone do nothing.

  To quit from the menus: main menu "Exit" (Start highlights it, A chooses), then Start
  on the closing screen.

PICTURE
  The game is drawn at 320x240 and the GPU scales it by a whole number: 2x on 640x480,
  3x on 1280x720. Setup > Video can change the game resolution (a larger one shows more of
  the level, smaller on screen).

SAVING
  The "save game" menu entry does nothing: the upstream engine cannot write save files yet.
  "Load game" reads SAVE.0 - SAVE.3 made by the original DOS game.

FILES IT CREATES
  openjazz.cfg   settings (delete to reset; setup changes are kept here)
  openjazz.log   log of the last run. An empty file named "nolog" stops it.

NOT INCLUDED
  Network play is switched off (the cabinet has no network).

LICENCE
  GPL-2.0 or later (LICENSE.txt, licenses/). Built with Linaro GCC 6.3.1 for SDL 2.0.7.
