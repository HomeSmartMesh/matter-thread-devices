// SPDX-License-Identifier: MIT
//
// What every device on an nRF52840 dongle shares: start of Matter, status LED, and the one button.
#pragma once

#include "../../common/gestures.h"

#include <lib/core/CHIPError.h>

namespace Dongle
{

using OneButton::Gesture;
using OneButton::Gestures;

/// The Matter endpoint of the device itself. Endpoint 0 describes the node.
constexpr uint16_t kEndpoint = 1;

struct Application {
	/// Called for every gesture, in the Matter thread. The factory reset is already taken care of.
	void (*onGesture)(Gesture gesture, uint8_t count);
	/// Shows the state of the device on its LEDs again, after another use of them. In the application thread.
	void (*showState)();
};

/// Sets up the hardware and Matter, then handles tasks. Returns only after an error.
CHIP_ERROR Run(const Application &application);

/// Sets the RGB LED, from any thread.
void SetRgb(bool red, bool green, bool blue);

} // namespace Dongle
