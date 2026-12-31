// SPDX-License-Identifier: MIT
//
// An on/off light. The RGB LED of the board is the lamp, white when on.
#include "board.h"

#include <app-common/zap-generated/ids/Attributes.h>
#include <app-common/zap-generated/ids/Clusters.h>
#include <app/clusters/on-off-server/on-off-server.h>

using namespace ::chip::app::Clusters;
using namespace ::esp_matter;

namespace
{
uint16_t sEndpoint;

endpoint_t *Create(node_t *node)
{
	endpoint::on_off_light::config_t config;
	/* No fixed state for the start, so the light comes back as it was before the power went off. */
	config.on_off_lighting.start_up_on_off = nullptr;
	return endpoint::on_off_light::create(node, &config, ENDPOINT_FLAG_NONE, nullptr);
}

bool IsOn()
{
	esp_matter_attr_val_t value = esp_matter_invalid(nullptr);
	return attribute::get_val(sEndpoint, OnOff::Id, OnOff::Attributes::OnOff::Id, &value) == ESP_OK && value.val.b;
}

void Show(bool on)
{
	Board::SetRgb(on, on, on);
}

void OnStarted(uint16_t endpoint)
{
	sEndpoint = endpoint;
	Show(IsOn());
}

void OnGesture(Board::Gesture gesture, uint8_t)
{
	/* A short press toggles the light at once, a long one is left to the factory reset. */
	if (gesture == Board::Gesture::ShortRelease) {
		OnOffServer::Instance().setOnOffValue(sEndpoint, OnOff::Commands::Toggle::Id, false);
	}
}

void OnAttribute(uint32_t cluster, uint32_t attribute, const esp_matter_attr_val_t &value)
{
	if (cluster == OnOff::Id && attribute == OnOff::Attributes::OnOff::Id) {
		Show(value.val.b);
	}
}

constexpr Board::Application kApplication = { Create, OnStarted, OnGesture, OnAttribute };
} // namespace

extern "C" void app_main()
{
	Board::Run(kApplication);
}
