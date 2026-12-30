// SPDX-License-Identifier: MIT
//
// A push button. It reports single, double, triple and long presses, and controls nothing by itself.
#include "dongle.h"

#include "clusters/identify.h"

#include <app/clusters/switch-server/switch-server.h>
#include <lib/support/CodeUtils.h>

using namespace ::chip;
using namespace ::chip::app::Clusters;

namespace
{
constexpr uint8_t kReleased = 0;
constexpr uint8_t kPressed = 1;

void ShowState()
{
	Dongle::SetRgb(false, false, false);
}

void SetPosition(SwitchCluster &cluster, uint8_t position)
{
	LogErrorOnFailure(cluster.SetCurrentPosition(position));
	/* Blue while pressed, to see that the dongle noticed it. */
	Dongle::SetRgb(false, false, position == kPressed);
}

void OnGesture(Dongle::Gesture gesture, uint8_t count)
{
	SwitchCluster *cluster = Switch::FindClusterOnEndpoint(Dongle::kEndpoint);
	VerifyOrReturn(cluster != nullptr);

	switch (gesture) {
	case Dongle::Gesture::InitialPress:
		SetPosition(*cluster, kPressed);
		cluster->OnInitialPress(kPressed);
		break;
	case Dongle::Gesture::MultiPressOngoing:
		cluster->OnMultiPressOngoing(kPressed, count);
		break;
	case Dongle::Gesture::LongPress:
		cluster->OnLongPress(kPressed);
		break;
	case Dongle::Gesture::ShortRelease:
		SetPosition(*cluster, kReleased);
		cluster->OnShortRelease(kPressed);
		break;
	case Dongle::Gesture::LongRelease:
		SetPosition(*cluster, kReleased);
		cluster->OnLongRelease(kPressed);
		break;
	case Dongle::Gesture::MultiPressComplete:
		cluster->OnMultiPressComplete(kPressed, count);
		break;
	default:
		break;
	}
}

Nrf::Matter::IdentifyCluster sIdentify(Dongle::kEndpoint, true, ShowState);

constexpr Dongle::Application kApplication = { OnGesture, ShowState };
} // namespace

int main()
{
	LogErrorOnFailure(Dongle::Run(kApplication));
	return EXIT_FAILURE;
}
