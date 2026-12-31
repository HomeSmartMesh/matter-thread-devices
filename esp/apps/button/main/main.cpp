// SPDX-License-Identifier: MIT
//
// A push button. It reports single, double, triple and long presses, and controls nothing by itself.
#include "board.h"

#include <app-common/zap-generated/ids/Clusters.h>
#include <app/clusters/switch-server/switch-server.h>
#include <lib/support/CodeUtils.h>

using namespace ::chip::app::Clusters;
using namespace ::esp_matter;

namespace
{
constexpr uint8_t kReleased = 0;
constexpr uint8_t kPressed = 1;

uint16_t sEndpoint;

endpoint_t *Create(node_t *node)
{
	endpoint::generic_switch::config_t config;
	auto &cluster = config.switch_cluster;
	namespace feature = ::esp_matter::cluster::switch_cluster::feature;
	cluster.feature_flags = feature::momentary_switch::get_id() | feature::momentary_switch_release::get_id() |
				feature::momentary_switch_long_press::get_id() | feature::momentary_switch_multi_press::get_id();
	cluster.features.momentary_switch_multi_press.multi_press_max = OneButton::GestureTiming{}.multiPressMax;
	return endpoint::generic_switch::create(node, &config, ENDPOINT_FLAG_NONE, nullptr);
}

void OnStarted(uint16_t endpoint)
{
	sEndpoint = endpoint;
}

void SetPosition(SwitchCluster &cluster, uint8_t position)
{
	LogErrorOnFailure(cluster.SetCurrentPosition(position));
	/* Blue while pressed, to see that the board noticed it. */
	Board::SetRgb(false, false, position == kPressed);
}

void OnGesture(Board::Gesture gesture, uint8_t count)
{
	SwitchCluster *cluster = Switch::FindClusterOnEndpoint(sEndpoint);
	VerifyOrReturn(cluster != nullptr);

	switch (gesture) {
	case Board::Gesture::InitialPress:
		SetPosition(*cluster, kPressed);
		cluster->OnInitialPress(kPressed);
		break;
	case Board::Gesture::MultiPressOngoing:
		cluster->OnMultiPressOngoing(kPressed, count);
		break;
	case Board::Gesture::LongPress:
		cluster->OnLongPress(kPressed);
		break;
	case Board::Gesture::ShortRelease:
		SetPosition(*cluster, kReleased);
		cluster->OnShortRelease(kPressed);
		break;
	case Board::Gesture::LongRelease:
		SetPosition(*cluster, kReleased);
		cluster->OnLongRelease(kPressed);
		break;
	case Board::Gesture::MultiPressComplete:
		cluster->OnMultiPressComplete(kPressed, count);
		break;
	default:
		break;
	}
}

constexpr Board::Application kApplication = { Create, OnStarted, OnGesture, nullptr };
} // namespace

extern "C" void app_main()
{
	Board::Run(kApplication);
}
