// Unit test of the cabinet key mapping (pure functions).
#include <cstdio>
#include <initializer_list>
#include "../pandory_keys.h"

static int fails = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

int main () {

	PandoryKeys k = { false, false };
	bool quit = false;

	for (int key : { 'a', 'b', 'c', 'e', 'f', '1', 'i' }) {
		CHECK(pandoryKey(k, key, true, quit) == key);
		CHECK(pandoryKey(k, key, false, quit) == key);
	}
	CHECK(pandoryKey(k, '2', true, quit) == '1');
	CHECK(pandoryKey(k, '2', false, quit) == '1');
	CHECK(pandoryKey(k, '9', true, quit) == 'i');
	CHECK(pandoryKey(k, '9', false, quit) == 'i');
	pandoryKey(k, 'd', true, quit); CHECK(!quit);          // D alone
	pandoryKey(k, 'd', false, quit);
	pandoryKey(k, '1', true, quit); pandoryKey(k, '1', false, quit);
	pandoryKey(k, 'd', true, quit); CHECK(!quit);          // D after Start was let go
	pandoryKey(k, '1', true, quit); CHECK(!quit);          // D already held, then Start: not a quit
	pandoryKey(k, 'd', false, quit); CHECK(!quit);
	pandoryKey(k, 'd', true, quit); CHECK(quit);           // Start + D
	quit = false;
	pandoryKey(k, '1', false, quit);
	pandoryKey(k, '2', true, quit); pandoryKey(k, 'd', true, quit); CHECK(quit);
	CHECK(pandoryCabinetKey('a') && pandoryCabinetKey('f') && !pandoryCabinetKey('g'));
	CHECK(!pandoryCabinetKey(8) && !pandoryCabinetKey(13) && !pandoryCabinetKey('z'));

	printf("keys: %d failure(s)\n", fails);
	return fails ? 1 : 0;

}
