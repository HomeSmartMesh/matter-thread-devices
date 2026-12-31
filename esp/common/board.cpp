// SPDX-License-Identifier: MIT
#include "board.h"

#include <app/server/Server.h>
#include <platform/CHIPDeviceLayer.h>
#include <platform/ESP32/OpenthreadLauncher.h>

#include <driver/gpio.h>
#include <esp_log.h>
#include <esp_timer.h>
#include <led_strip.h>
#include <nvs_flash.h>

#include <atomic>

using namespace ::chip;
using namespace ::chip::DeviceLayer;

namespace Board
{
namespace
{
	constexpr char TAG[] = "board";
	constexpr uint32_t kTick = 10; // ms, reads the button and draws the LEDs
	constexpr uint8_t kDebounce = 3; // equal readings in a row
	constexpr uint16_t kPairingSeconds = CONFIG_CHIP_DISCOVERY_TIMEOUT_SECS;

	enum class Connection : uint8_t { Unpaired, Bluetooth, Paired };

	const Application *sApplication;
	uint16_t sEndpoint;
	led_strip_handle_t sStrip;

	/* Written by any thread, drawn by the timer. */
	std::atomic<uint32_t> sColor{ 0 };
	std::atomic<Connection> sConnection{ Connection::Unpaired };
	std::atomic<bool> sIdentify{ false };
	std::atomic<bool> sResetWarning{ false };

	uint32_t Now()
	{
		return static_cast<uint32_t>(esp_timer_get_time() / 1000);
	}

	/* --- LEDs --- */

	constexpr uint32_t Color(bool red, bool green, bool blue)
	{
		constexpr uint32_t level = CONFIG_BOARD_RGB_LEVEL;
		return (red ? level << 16 : 0) | (green ? level << 8 : 0) | (blue ? level : 0);
	}

	void Draw(uint32_t now)
	{
		static uint32_t drawn = UINT32_MAX;
		uint32_t color = sColor;
		bool status = false;

		switch (sConnection.load()) {
		case Connection::Unpaired:
			status = now % 1000 < 50;
			break;
		case Connection::Bluetooth:
			status = now % 200 < 100;
			break;
		case Connection::Paired:
			status = true;
			break;
		}
		if (sIdentify) {
			color = Color(now % 1000 < 500, false, false);
		}
		if (sResetWarning) {
			status = now % 400 < 200;
			color = Color(status, status, status);
		}

		gpio_set_level(static_cast<gpio_num_t>(CONFIG_BOARD_STATUS_LED_GPIO), status == CONFIG_BOARD_STATUS_LED_LEVEL);
		if (color != drawn && led_strip_set_pixel(sStrip, 0, color >> 16, color >> 8 & 0xff, color & 0xff) == ESP_OK &&
		    led_strip_refresh(sStrip) == ESP_OK) {
			drawn = color;
		}
	}

	/* --- Button --- */

	void OnGesture(Gesture gesture, uint8_t count, void *)
	{
		switch (gesture) {
		case Gesture::ResetWarning:
			ESP_LOGW(TAG, "Factory reset in 5 s, release the button to cancel");
			sResetWarning = true;
			break;
		case Gesture::ResetCancelled:
			ESP_LOGI(TAG, "Factory reset cancelled");
			sResetWarning = false;
			break;
		case Gesture::FactoryReset:
			ESP_LOGW(TAG, "Factory reset");
			esp_matter::factory_reset();
			break;
		case Gesture::ShortRelease: {
			/* An unpaired device can be paired again after the advertising time has run out. */
			auto &window = Server::GetInstance().GetCommissioningWindowManager();
			if (Server::GetInstance().GetFabricTable().FabricCount() == 0 && !window.IsCommissioningWindowOpen()) {
				LogErrorOnFailure(window.OpenBasicCommissioningWindow(System::Clock::Seconds32(kPairingSeconds)));
			}
			break;
		}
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
		sGestures.Tick(Now());
		ScheduleTick();
	}

	void ScheduleTick()
	{
		SystemLayer().CancelTimer(OnTimer, nullptr);
		if (const auto next = sGestures.NextTick(Now())) {
			LogErrorOnFailure(SystemLayer().StartTimer(System::Clock::Milliseconds32(*next), OnTimer, nullptr));
		}
	}

	void OnButton(intptr_t pressed)
	{
		if (pressed) {
			sGestures.Press(Now());
		} else {
			sGestures.Release(Now());
		}
		ScheduleTick();
	}

	void ReadButton()
	{
		static bool reported = false;
		static uint8_t changed = 0;
		const bool pressed = gpio_get_level(static_cast<gpio_num_t>(CONFIG_BOARD_BUTTON_GPIO)) == 0;
		changed = pressed == reported ? 0 : changed + 1;
		if (changed >= kDebounce && PlatformMgr().ScheduleWork(OnButton, pressed) == CHIP_NO_ERROR) {
			reported = pressed;
			changed = 0;
		}
	}

	void StartHardware()
	{
		const gpio_config_t led = { .pin_bit_mask = 1ULL << CONFIG_BOARD_STATUS_LED_GPIO, .mode = GPIO_MODE_OUTPUT };
		ESP_ERROR_CHECK(gpio_config(&led));
		const gpio_config_t button = { .pin_bit_mask = 1ULL << CONFIG_BOARD_BUTTON_GPIO,
					       .mode = GPIO_MODE_INPUT,
					       .pull_up_en = GPIO_PULLUP_ENABLE };
		ESP_ERROR_CHECK(gpio_config(&button));

		led_strip_config_t strip = {};
		strip.strip_gpio_num = CONFIG_BOARD_RGB_GPIO;
		strip.max_leds = 1;
		strip.led_model = LED_MODEL_WS2812;
		led_strip_rmt_config_t rmt = {};
		rmt.resolution_hz = 10 * 1000 * 1000;
		ESP_ERROR_CHECK(led_strip_new_rmt_device(&strip, &rmt, &sStrip));
	}

	void StartTicking()
	{
		static esp_timer_handle_t timer;
		esp_timer_create_args_t args = {};
		args.callback = [](void *) {
			ReadButton();
			Draw(Now());
		};
		args.name = "board";
		args.skip_unhandled_events = true;
		ESP_ERROR_CHECK(esp_timer_create(&args, &timer));
		ESP_ERROR_CHECK(esp_timer_start_periodic(timer, kTick * 1000));
	}

	/* --- Matter --- */

	void OnMatterEvent(const ChipDeviceEvent *event, intptr_t)
	{
		const bool paired = Server::GetInstance().GetFabricTable().FabricCount() > 0;

		switch (event->Type) {
		case DeviceEventType::kFabricRemoved:
			if (!paired) {
				ESP_LOGW(TAG, "Removed from the last server, back to the factory state");
				/* One second for the answer to the server */
				LogErrorOnFailure(SystemLayer().StartTimer(
					System::Clock::Seconds16(1), [](System::Layer *, void *) { esp_matter::factory_reset(); }, nullptr));
			}
			break;
		case DeviceEventType::kCommissioningWindowOpened:
			ESP_LOGI(TAG, "Ready to be paired");
			break;
		default:
			break;
		}
		sConnection = paired && ConnectivityMgr().IsThreadAttached() ? Connection::Paired :
			      ConnectivityMgr().NumBLEConnections() > 0	     ? Connection::Bluetooth :
									       Connection::Unpaired;
	}

	esp_err_t OnAttribute(esp_matter::attribute::callback_type_t type, uint16_t endpoint, uint32_t cluster, uint32_t attribute,
			      esp_matter_attr_val_t *value, void *)
	{
		if (type == esp_matter::attribute::POST_UPDATE && endpoint == sEndpoint && sApplication->onAttribute) {
			sApplication->onAttribute(cluster, attribute, *value);
		}
		return ESP_OK;
	}

	esp_err_t OnIdentify(esp_matter::identification::callback_type_t type, uint16_t, uint8_t, uint8_t, void *)
	{
		if (type != esp_matter::identification::EFFECT) {
			sIdentify = type == esp_matter::identification::START;
		}
		return ESP_OK;
	}

	void StartStorage()
	{
		esp_err_t err = nvs_flash_init();
		if (err == ESP_ERR_NVS_NO_FREE_PAGES || err == ESP_ERR_NVS_NEW_VERSION_FOUND) {
			/* A used board has foreign data there. */
			ESP_ERROR_CHECK(nvs_flash_erase());
			err = nvs_flash_init();
		}
		ESP_ERROR_CHECK(err);
		err = nvs_flash_init_partition(CONFIG_CHIP_FACTORY_NAMESPACE_PARTITION_LABEL);
		if (err != ESP_OK) {
			ESP_LOGE(TAG, "No pairing code on this board, flash the image of a unit: %s", esp_err_to_name(err));
		}
	}
} // namespace

void SetRgb(bool red, bool green, bool blue)
{
	sColor = Color(red, green, blue);
}

void Run(const Application &application)
{
	sApplication = &application;
	StartStorage();
	StartHardware();

	esp_matter::node::config_t config;
	esp_matter::node_t *node = esp_matter::node::create(&config, OnAttribute, OnIdentify);
	esp_matter::endpoint_t *endpoint = node ? application.create(node) : nullptr;
	ESP_ERROR_CHECK(endpoint ? ESP_OK : ESP_FAIL);
	sEndpoint = esp_matter::endpoint::get_id(endpoint);

	esp_openthread_platform_config_t thread = {};
	thread.radio_config.radio_mode = RADIO_MODE_NATIVE;
	thread.host_config.host_connection_mode = HOST_CONNECTION_MODE_NONE;
	thread.port_config.storage_partition_name = "nvs";
	thread.port_config.netif_queue_size = 10;
	thread.port_config.task_queue_size = 10;
	ESP_ERROR_CHECK(set_openthread_platform_config(&thread));

	ESP_ERROR_CHECK(esp_matter::start(OnMatterEvent));
	LogErrorOnFailure(PlatformMgr().ScheduleWork([](intptr_t) { sApplication->onStarted(sEndpoint); }, 0));
	/* The button comes last, because a press is handed to the Matter thread. */
	StartTicking();
}

} // namespace Board
