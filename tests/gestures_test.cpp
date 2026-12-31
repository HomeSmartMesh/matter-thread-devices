// SPDX-License-Identifier: MIT
// Run with tests/run.sh. Times are in milliseconds.
#include "../common/gestures.h"

#include <cstdio>
#include <cstdlib>
#include <string>

using namespace OneButton;

static std::string sSeen;

static void Record(Gesture gesture, uint8_t count, void *)
{
	static const char *const names[] = { "press", "ongoing", "long", "release", "long-release", "complete", "warning", "cancelled", "reset" };
	sSeen += sSeen.empty() ? "" : " ";
	sSeen += names[static_cast<int>(gesture)];
	if (gesture == Gesture::MultiPressOngoing || gesture == Gesture::MultiPressComplete) {
		sSeen += std::to_string(count);
	}
}

struct Button {
	Gestures gestures{ Record, nullptr };
	uint32_t now;

	explicit Button(uint32_t start) : now(start) {}

	/// Lets time pass the way the firmware does, one timer at a time.
	void Wait(uint32_t ms)
	{
		const uint32_t end = now + ms;
		for (;;) {
			const auto next = gestures.NextTick(now);
			if (!next || *next > end - now) {
				break;
			}
			now += *next;
			gestures.Tick(now);
		}
		now = end;
	}
	void Hold(uint32_t ms)
	{
		gestures.Press(now);
		Wait(ms);
		gestures.Release(now);
	}
	void Click(uint32_t gap = 100)
	{
		Hold(80);
		Wait(gap);
	}
};

static int sFailures = 0;

static void Check(const char *name, const std::string &expected)
{
	const bool ok = sSeen == expected;
	printf("%s %s\n", ok ? "ok  " : "FAIL", name);
	if (!ok) {
		printf("  expected: %s\n  seen:     %s\n", expected.c_str(), sSeen.c_str());
		sFailures++;
	}
	sSeen.clear();
}

int main()
{
	// The second start lets the clock wrap around in the middle of the gestures.
	for (uint32_t start : { 1000u, UINT32_MAX - 300u }) {
		Button b(start);
		b.Click(1000);
		Check("single press", "press release complete1");
		b.Click();
		b.Click(1000);
		Check("double press", "press release press ongoing2 release complete2");
		b.Click();
		b.Click();
		b.Click(1000);
		Check("triple press", "press release press ongoing2 release press ongoing3 release complete3");
		for (int i = 0; i < 6; i++) {
			b.Click();
		}
		b.Wait(1000);
		Check("more than the maximum",
		      "press release press ongoing2 release press ongoing3 release press release press release press release complete0");
		b.Hold(2000);
		b.Wait(1000);
		Check("long press", "press long long-release");
		b.Click();
		b.Hold(2000);
		b.Wait(1000);
		Check("short then long", "press release press ongoing2 release complete2");
		b.Hold(2000);
		b.Wait(100);
		b.Click(1000);
		Check("long then short", "press long long-release press release complete1");
		b.Hold(7000);
		b.Wait(1000);
		Check("reset cancelled", "press long warning cancelled long-release");
		b.Hold(12000);
		b.Wait(1000);
		Check("reset", "press long warning reset long-release");
		b.Click();
		b.Hold(12000);
		b.Wait(1000);
		Check("reset after a short press", "press release press ongoing2 warning reset release complete2");
		b.gestures.Press(b.now);
		b.now += 100;
		b.gestures.Press(b.now);
		b.gestures.Release(b.now);
		b.gestures.Release(b.now);
		b.Wait(1000);
		Check("repeated edges are ignored", "press release complete1");
		b.gestures.Press(b.now);
		b.now += 700;
		b.gestures.Release(b.now);
		b.Wait(1000);
		Check("a late timer still gives a long press", "press long long-release");
	}
	return sFailures ? EXIT_FAILURE : EXIT_SUCCESS;
}
