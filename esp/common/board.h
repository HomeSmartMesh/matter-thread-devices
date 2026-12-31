// SPDX-License-Identifier: MIT
//
// What every device on an ESP32-C6 mini board shares: start of Matter over Thread, status LED, RGB LED and the one button.
#pragma once

#include "../../common/gestures.h"

#include <esp_matter.h>

namespace Board
{

using OneButton::Gesture;
using OneButton::Gestures;

struct Application {
	/// Adds the endpoint of the device to the node and returns it.
	esp_matter::endpoint_t *(*create)(esp_matter::node_t *node);
	/// Called in the Matter thread as soon as Matter runs, with the endpoint number.
	void (*onStarted)(uint16_t endpoint);
	/// Called for every gesture, in the Matter thread. The factory reset is already taken care of.
	void (*onGesture)(Gesture gesture, uint8_t count);
	/// Called after every change of an attribute of the device, whoever made it.
	void (*onAttribute)(uint32_t cluster, uint32_t attribute, const esp_matter_attr_val_t &value);
};

/// Sets up the hardware and starts Matter. It keeps running after this returns, and restarts the board after an error.
void Run(const Application &application);

/// Sets the RGB LED, from any thread. Identify and the warning before a factory reset cover it for a while.
void SetRgb(bool red, bool green, bool blue);

} // namespace Board
