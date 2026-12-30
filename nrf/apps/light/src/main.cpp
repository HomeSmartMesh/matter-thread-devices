// SPDX-License-Identifier: MIT
//
// An on/off light. The RGB LED of the dongle is the lamp, white when on.
#include "dongle.h"

#include "clusters/identify.h"

#include <app-common/zap-generated/attributes/Accessors.h>
#include <app-common/zap-generated/ids/Attributes.h>
#include <app-common/zap-generated/ids/Clusters.h>
#include <app/ConcreteAttributePath.h>
#include <app/clusters/on-off-server/on-off-server.h>
#include <lib/support/CodeUtils.h>

#include <atomic>

using namespace ::chip;
using namespace ::chip::app::Clusters;

namespace
{
std::atomic<bool> sOn{ false };

void ShowState()
{
	Dongle::SetRgb(sOn, sOn, sOn);
}

void OnGesture(Dongle::Gesture gesture, uint8_t)
{
	/* A short press toggles the light at once, a long one is left to the factory reset. */
	if (gesture == Dongle::Gesture::ShortRelease) {
		OnOffServer::Instance().setOnOffValue(Dongle::kEndpoint, OnOff::Commands::Toggle::Id, false);
	}
}

Nrf::Matter::IdentifyCluster sIdentify(Dongle::kEndpoint, true, ShowState);

constexpr Dongle::Application kApplication = { OnGesture, ShowState };
} // namespace

/* Called by the Matter SDK after every change of an attribute, whoever made it. */
void MatterPostAttributeChangeCallback(const app::ConcreteAttributePath &path, uint8_t, uint16_t, uint8_t *value)
{
	if (path.mEndpointId == Dongle::kEndpoint && path.mClusterId == OnOff::Id &&
	    path.mAttributeId == OnOff::Attributes::OnOff::Id) {
		sOn = *value != 0;
		ShowState();
	}
}

/* Called while the server starts, with the state that was stored before the power went off. */
void emberAfOnOffClusterInitCallback(EndpointId endpoint)
{
	bool on = false;
	if (endpoint == Dongle::kEndpoint &&
	    OnOff::Attributes::OnOff::Get(endpoint, &on) == Protocols::InteractionModel::Status::Success) {
		sOn = on;
		ShowState();
	}
}

int main()
{
	LogErrorOnFailure(Dongle::Run(kApplication));
	return EXIT_FAILURE;
}
