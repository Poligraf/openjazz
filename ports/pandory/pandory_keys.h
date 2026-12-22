// Pandory DX cabinet keys: pure functions, no SDL needed (SDL keycodes of these keys are ASCII).
// Buttons 1-6 = a b c d e f, Start = 1 (player 2: 2), Select = i (player 2: 9).
#ifndef PANDORY_KEYS_H
#define PANDORY_KEYS_H

struct PandoryKeys {
	bool start1; // player 1 Start held
	bool start2; // player 2 Start held
};

// Returns the key the game should see. Player 2's Start and Select act as player 1's.
// quit is set when button 4 (d) goes down while a Start is held.
inline int pandoryKey (PandoryKeys &held, int key, bool down, bool &quit) {

	if (key == '1') held.start1 = down;
	if (key == '2') held.start2 = down;
	if (key == 'd' && down && (held.start1 || held.start2)) quit = true;

	if (key == '2') return '1';
	if (key == '9') return 'i';

	return key;

}

// Cabinet keys must not type into the name box (button 1 confirms there).
inline bool pandoryCabinetKey (int key) {

	return (key >= 'a' && key <= 'f') || key == 'i' || key == '1';

}

#endif
