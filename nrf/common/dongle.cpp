// SPDX-License-Identifier: MIT
#include "dongle.h"

#include "app/matter_init.h"
#include "app/task_executor.h"
#include "board/board.h"

#include <app/server/Server.h>
#include <platform/CHIPDeviceLayer.h>

#include <zephyr/kernel.h>
#include <zephyr/logging/log.h>

LOG_MODULE_REGISTER(app, CONFIG_CHIP_APP_LOG_LEVEL);

using namespace ::chip;
using namespace ::chip::DeviceLayer;

namespace Dongle
{
namespace
{
	const Application *sApplication;

	void OnGesture(Gesture gesture, uint8_t count, void *)
	{
		switch (gesture) {
		case Gesture::ResetWarning:
			LOG_WRN("Factory reset in 5 s, release the button to cancel");
			Nrf::PostTask([] {
				Nrf::GetBoard().ResetAllLeds();
				Nrf::GetBoard().ForEachLED([](Nrf::LEDWidget &led) { led.Blink(200); });
			});
			break;
		case Gesture::ResetCancelled:
			LOG_INF("Factory reset cancelled");
			Nrf::PostTask([] {
				Nrf::GetBoard().ResetAllLeds();
				Nrf::GetBoard().RunLedStateHandler();
				sApplication->showState();
			});
			break;
		case Gesture::FactoryReset:
			LOG_WRN("Factory reset");
			Server::GetInstance().ScheduleFactoryReset();
			break;
		case Gesture::ShortRelease:
			/* An unpaired device can be paired again after the advertising time has run out. */
			if (Server::GetInstance().GetFabricTable().FabricCount() == 0) {
				Nrf::Board::StartBLEAdvertisement();
			}
			break;
		default:
			break;
		}
		sApplication->onGesture(gesture, count);
	}

	Gestures sGestures(OnGesture, nullptr);

	/* The gestures live in the Matter thread, because they change clusters. */
	void ScheduleTick();

	void OnTimer(System::Layer *, void *)
	{
		sGestures.Tick(k_uptime_get_32());
		ScheduleTick();
	}

	void ScheduleTick()
	{
		SystemLayer().CancelTimer(OnTimer, nullptr);
		if (const auto next = sGestures.NextTick(k_uptime_get_32())) {
			CHIP_ERROR err = SystemLayer().StartTimer(System::Clock::Milliseconds32(*next), OnTimer, nullptr);
			if (err != CHIP_NO_ERROR) {
				LOG_ERR("Button timer failed: %" CHIP_ERROR_FORMAT, err.Format());
			}
		}
	}

	void OnPress(intptr_t)
	{
		sGestures.Press(k_uptime_get_32());
		ScheduleTick();
	}

	void OnRelease(intptr_t)
	{
		sGestures.Release(k_uptime_get_32());
		ScheduleTick();
	}

	void OnButton(Nrf::ButtonState state, Nrf::ButtonMask hasChanged)
	{
		if (!(hasChanged & DK_BTN1_MSK)) {
			return;
		}
		CHIP_ERROR err = PlatformMgr().ScheduleWork((state & DK_BTN1_MSK) ? OnPress : OnRelease, 0);
		if (err != CHIP_NO_ERROR) {
			LOG_ERR("Button event lost: %" CHIP_ERROR_FORMAT, err.Format());
		}
	}
} // namespace

void SetRgb(bool red, bool green, bool blue)
{
	Nrf::PostTask([red, green, blue] {
		Nrf::GetBoard().GetLED(Nrf::DeviceLeds::LED2).Set(red);
		Nrf::GetBoard().GetLED(Nrf::DeviceLeds::LED3).Set(green);
		Nrf::GetBoard().GetLED(Nrf::DeviceLeds::LED4).Set(blue);
	});
}

CHIP_ERROR Run(const Application &application)
{
	sApplication = &application;

	/* Matter comes first, because a press is handed to its thread. What the clusters show on the LEDs meanwhile
	 * waits in the task queue. */
	ReturnErrorOnFailure(Nrf::Matter::PrepareServer());
	if (!Nrf::GetBoard().Init(OnButton)) {
		LOG_ERR("LEDs or button failed");
		return CHIP_ERROR_INCORRECT_STATE;
	}
	ReturnErrorOnFailure(Nrf::Matter::RegisterEventHandler(Nrf::Board::DefaultMatterEventHandler, 0));
	ReturnErrorOnFailure(Nrf::Matter::StartServer());

	while (true) {
		Nrf::DispatchNextTask();
	}
}

} // namespace Dongle
