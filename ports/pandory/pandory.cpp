// Pandory DX support: log lines, profile line, crash note, test hooks.
#include "pandory.h"
#include "io/controls.h"
#include "io/log.h"

#include <signal.h>
#include <fcntl.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <ucontext.h>

bool pandoryQuit = false;

namespace {

bool profiling = false;
double frameStart = 0, windowStart = 0, lastEnd = 0;
double pictureSum = 0, gameSum = 0;
int frames = 0;
double partSum[PP_COUNT], partMost[PP_COUNT];
int partCount[PP_COUNT];
double cpuStart = 0;
int steps = 0;

// CPU time of the calling thread, ms
double threadCpu () {
	struct timespec t;
	clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t);
	return t.tv_sec * 1000.0 + t.tv_nsec / 1e6;
}

int cpuMHz () {
	FILE *f = fopen("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq", "r");
	int khz = 0;
	if (f) {
		if (fscanf(f, "%d", &khz) != 1) khz = 0;
		fclose(f);
	}
	return khz / 1000;
}

void resetParts () {
	for (int i = 0; i < PP_COUNT; i++) {
		partSum[i] = partMost[i] = 0;
		partCount[i] = 0;
	}
	cpuStart = threadCpu();
	steps = 0;
}

double now () {
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1000.0 + t.tv_nsec / 1e6;
}

// --- crash note: write(2) only ---

void out (const char *s) { if (write(2, s, strlen(s)) < 0) {} }

void outHex (const char *name, unsigned long value) {
	char buf[20];
	const char *digits = "0123456789abcdef";
	for (int i = 0; i < 8; i++) buf[i] = digits[(value >> (28 - 4 * i)) & 15];
	buf[8] = 0;
	out(name); out(buf); out("\n");
}

void outFile (const char *path) {
	char buf[512];
	int fd = open(path, O_RDONLY);
	if (fd < 0) return;
	ssize_t n;
	while ((n = read(fd, buf, sizeof(buf))) > 0)
		if (write(2, buf, n) < 0) break;
	close(fd);
}

void crashed (int sig, siginfo_t *info, void *context) {
	out("\n*** CRASH ***\n");
	outHex("signal ", sig);
	outHex("address ", (unsigned long)info->si_addr);
#ifdef __arm__
	mcontext_t &m = static_cast<ucontext_t*>(context)->uc_mcontext;
	outHex("pc ", m.arm_pc); outHex("lr ", m.arm_lr); outHex("sp ", m.arm_sp);
	outHex("r0 ", m.arm_r0); outHex("r1 ", m.arm_r1); outHex("r2 ", m.arm_r2); outHex("r3 ", m.arm_r3);
#else
	(void)context;
#endif
	outFile("/proc/self/maps");
	outFile("/proc/self/status");
	outFile("/proc/meminfo");
	raise(sig); // SA_RESETHAND: default action, so the exit code shows the signal
}

void installCrashNote () {
	static char stack[65536];
	stack_t ss = {};
	ss.ss_sp = stack;
	ss.ss_size = sizeof(stack);
	sigaltstack(&ss, nullptr);
	struct sigaction sa = {};
	sa.sa_sigaction = crashed;
	sa.sa_flags = SA_SIGINFO | SA_ONSTACK | SA_RESETHAND;
	const int signals[] = { SIGSEGV, SIGBUS, SIGILL, SIGFPE, SIGABRT };
	for (int s : signals) sigaction(s, &sa, nullptr);
}

} // namespace

void pandoryStart () {
	installCrashNote();
	const char *p = getenv("OPENJAZZ_PROFILE");
	profiling = p && *p && strcmp(p, "0");
	LOG_INFO("profile: %s", profiling ? "on" : "off (set OPENJAZZ_PROFILE=1 in the launcher)");
}

double pandoryNow () {
	return profiling ? now() : 0;
}

// PP_SOUND is added by the audio thread; a rare torn read only spoils one line
void pandoryAdd (PandoryPart part, double since) {
	if (!profiling) return;
	double ms = now() - since;
	partSum[part] += ms;
	if (ms > partMost[part]) partMost[part] = ms;
	partCount[part]++;
}

void pandoryStepped () {
	if (profiling) steps++;
}

void pandoryFrameBegin () {
	if (profiling) frameStart = now();
}

void pandoryFrameEnd () {
	if (!profiling) return;
	double end = now();
	if (lastEnd == 0 || end - lastEnd > 100) { // start, pause or load: restart the window
		windowStart = lastEnd = end;
		pictureSum = gameSum = 0;
		frames = 0;
		resetParts();
		return;
	}
	pictureSum += end - frameStart;
	gameSum += frameStart - lastEnd;
	lastEnd = end;
	if (++frames == 120) {
		LOG_INFO("profile: %.1f fps | game+wait %.1f picture %.1f ms a frame",
			frames * 1000.0 / (end - windowStart), gameSum / frames, pictureSum / frames);
		LOG_INFO("where: sleep %.1f input %.1f step %.1f (%.1f a frame) draw %.1f | main thread cpu %.1f ms a frame"
			" | sound %.1f ms a call, most %.1f, %.0f%% of one core | %d MHz",
			partSum[PP_SLEEP] / frames, partSum[PP_INPUT] / frames, partSum[PP_STEP] / frames,
			(double)steps / frames, partSum[PP_DRAW] / frames, (threadCpu() - cpuStart) / frames,
			partCount[PP_SOUND] ? partSum[PP_SOUND] / partCount[PP_SOUND] : 0, partMost[PP_SOUND],
			100 * partSum[PP_SOUND] / (end - windowStart), cpuMHz());
		resetParts();
		windowStart = end;
		pictureSum = gameSum = 0;
		frames = 0;
	}
}

static const char *scaleMode () {
	const char *mode = getenv("OPENJAZZ_SCALE");
	if (mode && !strcmp(mode, "fit")) return "fit";
	if (mode && !strcmp(mode, "stretch")) return "stretch";
	return "integer";
}

void pandoryScaleRenderer (SDL_Renderer *renderer, int w, int h) {
	int outW = 0, outH = 0;
	SDL_GetRendererOutputSize(renderer, &outW, &outH);
	if (!strcmp(scaleMode(), "stretch")) {
		SDL_RenderSetLogicalSize(renderer, 0, 0);
		return;
	}
	bool integer = !strcmp(scaleMode(), "integer") && outW >= w && outH >= h;
	SDL_RenderSetIntegerScale(renderer, integer ? SDL_TRUE : SDL_FALSE);
}

void pandoryLogDisplay (SDL_Renderer *renderer, int w, int h) {
	int outW = 0, outH = 0;
	SDL_RendererInfo info = {};
	SDL_GetRendererOutputSize(renderer, &outW, &outH);
	SDL_GetRendererInfo(renderer, &info);
	int n = outW / w < outH / h ? outW / w : outH / h;
	if (!strcmp(scaleMode(), "integer") && n >= 1)
		LOG_INFO("display: %dx%d, game %dx%d, integer %dx (%dx%d)", outW, outH, w, h, n, w * n, h * n);
	else
		LOG_INFO("display: %dx%d, game %dx%d, %s", outW, outH, w, h, n < 1 ? "shrunk to fit" : scaleMode());
	LOG_INFO("Renderer: %s (%s)", info.name ? info.name : "?",
		(info.flags & SDL_RENDERER_ACCELERATED) ? "accelerated" : "software");
}

#ifdef PANDORY_TEST
// ---------------- host test build only ----------------
#ifdef PANDORY_PGO_TRAIN
extern "C" void __gcov_flush ();
#endif

namespace {
// _exit() skips the exit handlers, so a training build writes its profile first
void leave (int code) {
#ifdef PANDORY_PGO_TRAIN
	__gcov_flush();
#endif
	_exit(code);
}

int frame = 0;
int levelStart = 0;
const char *screenName = "start";
char levelText[128] = "";
}

bool pandoryTestSize (int &w, int &h) {
	const char *s = getenv("OPENJAZZ_TEST_WINDOW");
	return s && sscanf(s, "%dx%d", &w, &h) == 2;
}

void pandoryTestWindow (SDL_Window *window) {
	int w, h;
	if (pandoryTestSize(w, h)) {
		SDL_SetWindowFullscreen(window, 0);
		SDL_SetWindowSize(window, w, h);
	}
}

void pandoryScreen (const char *name) {
	screenName = name;
	levelText[0] = 0;
}

void pandoryLevelState (bool menu, bool paused, int x, int y, int ammo, int option) {
	screenName = "level";
	snprintf(levelText, sizeof(levelText), " menu=%d paused=%d x=%d y=%d ammo=%d option=%d",
		menu, paused, x, y, ammo, option);
}

// Push the scripted cabinet keys (scancodes) as real SDL events.
// Script: "frame:scancode:d;L<n>:scancode:u" where L<n> counts from the first frame of a level.
void pandoryTestKeys () {
	const char *s = getenv("OPENJAZZ_TEST_KEYS");
	frame++;
	if (levelStart == 0 && !strcmp(screenName, "level")) levelStart = frame;
	while (s && *s) {
		int f, code, used = 0;
		char dir;
		bool relative = *s == 'L';
		if (relative) s++;
		if (sscanf(s, "%d:%d:%c%n", &f, &code, &dir, &used) != 3) break;
		if (relative ? (levelStart && f == frame - levelStart) : f == frame) {
			SDL_Event e = {};
			e.type = dir == 'd' ? SDL_KEYDOWN : SDL_KEYUP;
			e.key.state = dir == 'd' ? SDL_PRESSED : SDL_RELEASED;
			e.key.keysym.scancode = (SDL_Scancode)code;
			e.key.keysym.sym = SDL_GetKeyFromScancode((SDL_Scancode)code);
			SDL_PushEvent(&e);
		}
		s += used;
		if (*s == ';') s++;
	}
}

// One line per frame, after the controls have been computed.
void pandoryTestState () {
	const char *end = getenv("OPENJAZZ_TEST_END");
	printf("STATE %d L%d screen=%s%s ctl=", frame, levelStart ? frame - levelStart : -1, screenName, levelText);
	for (int i = 0; i < CONTROLS; i++) putchar(controls.getState(i) ? '1' : '0');
	putchar('\n');
	if (end && levelStart && frame - levelStart >= atoi(end)) {
		printf("STATE end\n");
		fflush(stdout);
		leave(3);
	}
	if (frame > 6000) leave(4);
}

void pandoryTestShot (SDL_Renderer *renderer) {
	const char *s = getenv("OPENJAZZ_TEST_SHOT"); // "frame:file.bmp"
	int f, used = 0;
	if (!s || sscanf(s, "%d:%n", &f, &used) != 1 || f != frame) return;
	int w, h, lw, lh;
	SDL_bool integer = SDL_RenderGetIntegerScale(renderer);
	SDL_RenderGetLogicalSize(renderer, &lw, &lh);
	SDL_RenderSetIntegerScale(renderer, SDL_FALSE);
	SDL_RenderSetLogicalSize(renderer, 0, 0); // read the whole window, not the viewport
	SDL_GetRendererOutputSize(renderer, &w, &h);
	SDL_Surface *shot = SDL_CreateRGBSurfaceWithFormat(0, w, h, 32, SDL_PIXELFORMAT_ARGB8888);
	if (shot && !SDL_RenderReadPixels(renderer, nullptr, shot->format->format, shot->pixels, shot->pitch))
		SDL_SaveBMP(shot, s + used);
	SDL_FreeSurface(shot);
	SDL_RenderSetLogicalSize(renderer, lw, lh);
	SDL_RenderSetIntegerScale(renderer, integer);
}
#endif
