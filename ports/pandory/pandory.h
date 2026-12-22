// Pandory DX support: log lines, profile line, crash note, test hooks.
#ifndef PANDORY_H
#define PANDORY_H

#include <SDL.h>

extern bool pandoryQuit; ///< Set by Start + button 4

void pandoryStart ();
void pandoryFrameBegin ();                  ///< start of the picture (flip)
void pandoryFrameEnd ();                    ///< after SDL_RenderPresent
void pandoryScaleRenderer (SDL_Renderer *renderer, int w, int h); ///< integer / fit / stretch
void pandoryLogDisplay (SDL_Renderer *renderer, int w, int h);

/// Parts of a frame that the profile reports separately
enum PandoryPart { PP_SLEEP, PP_INPUT, PP_STEP, PP_DRAW, PP_SOUND, PP_COUNT };
double pandoryNow ();                            ///< ms, 0 when not profiling
void pandoryAdd (PandoryPart part, double since); ///< time from since to now
void pandoryStepped ();                          ///< one game step ran

#ifdef PANDORY_TEST
// Host test build only: scripted keys, a state line per frame, screenshots.
void pandoryTestWindow (SDL_Window *window);
bool pandoryTestSize (int &w, int &h);
void pandoryTestKeys ();
void pandoryTestState ();
void pandoryTestShot (SDL_Renderer *renderer);
void pandoryScreen (const char *name);
void pandoryLevelState (bool menu, bool paused, int x, int y, int ammo, int option);
#define PANDORY_SCREEN(n) pandoryScreen(n)
#else
#define PANDORY_SCREEN(n)
#endif

#endif
