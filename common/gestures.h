// SPDX-License-Identifier: MIT
//
// Turns the presses of one button into the events of the Matter Switch cluster, plus the factory reset.
// It has no dependency on the SDK, so that tests/gestures_test.cpp runs on any computer.
//
// The order of the Switch events follows the certification test TC_SWTCH.py of the Matter SDK:
// a long press counts as one only at the start of a sequence, and more presses than the maximum report 0.
#pragma once

#include <cstdint>
#include <optional>

namespace OneButton
{

enum class Gesture : uint8_t {
	InitialPress,
	MultiPressOngoing, // with the number of presses so far
	LongPress,
	ShortRelease,
	LongRelease,
	MultiPressComplete, // with the number of presses, 0 for more than the maximum
	ResetWarning, // held so long that a factory reset is near
	ResetCancelled, // released after the warning, before the reset
	FactoryReset,
};

struct GestureTiming {
	uint32_t longPress = 600;
	uint32_t multiPressGap = 400;
	uint32_t resetWarning = 5000;
	uint32_t reset = 10000;
	uint8_t multiPressMax = 3;
};

class Gestures
{
public:
	using Callback = void (*)(Gesture gesture, uint8_t count, void *context);

	Gestures(Callback callback, void *context, GestureTiming timing = {})
		: mCallback(callback), mContext(context), mTiming(timing)
	{
	}

	/// Times are milliseconds of a clock that may wrap around.
	void Press(uint32_t now)
	{
		if (mPressed) {
			return;
		}
		Tick(now);
		mPressed = true;
		mSince = now;
		mStage = Stage::Short;
		if (mCount <= mTiming.multiPressMax) {
			mCount++;
		}
		Emit(Gesture::InitialPress);
		if (mCount > 1 && mCount <= mTiming.multiPressMax) {
			Emit(Gesture::MultiPressOngoing, mCount);
		}
	}

	void Release(uint32_t now)
	{
		if (!mPressed) {
			return;
		}
		Tick(now);
		mPressed = false;
		mSince = now;
		if (mStage == Stage::Warned) {
			Emit(Gesture::ResetCancelled);
		}
		if (mLong) {
			mLong = false;
			mCount = 0;
			Emit(Gesture::LongRelease);
		} else {
			Emit(Gesture::ShortRelease);
		}
	}

	/// Emits everything that is due. Call it at the time that NextTick gives.
	void Tick(uint32_t now)
	{
		const uint32_t elapsed = now - mSince;
		if (!mPressed) {
			if (mCount > 0 && elapsed >= mTiming.multiPressGap) {
				const uint8_t count = mCount <= mTiming.multiPressMax ? mCount : 0;
				mCount = 0;
				Emit(Gesture::MultiPressComplete, count);
			}
			return;
		}
		if (mStage == Stage::Short && elapsed >= mTiming.longPress) {
			mStage = Stage::Long;
			if (mCount == 1) {
				mLong = true;
				Emit(Gesture::LongPress);
			}
		}
		if (mStage == Stage::Long && elapsed >= mTiming.resetWarning) {
			mStage = Stage::Warned;
			Emit(Gesture::ResetWarning);
		}
		if (mStage == Stage::Warned && elapsed >= mTiming.reset) {
			mStage = Stage::Reset;
			Emit(Gesture::FactoryReset);
		}
	}

	/// Milliseconds until the next Tick is due, or nothing while the button rests.
	std::optional<uint32_t> NextTick(uint32_t now) const
	{
		uint32_t due;
		if (!mPressed) {
			if (mCount == 0) {
				return std::nullopt;
			}
			due = mTiming.multiPressGap;
		} else if (mStage == Stage::Short) {
			due = mTiming.longPress;
		} else if (mStage == Stage::Long) {
			due = mTiming.resetWarning;
		} else if (mStage == Stage::Warned) {
			due = mTiming.reset;
		} else {
			return std::nullopt;
		}
		const uint32_t elapsed = now - mSince;
		return elapsed >= due ? 0 : due - elapsed;
	}

private:
	enum class Stage : uint8_t { Short, Long, Warned, Reset };

	void Emit(Gesture gesture, uint8_t count = 0) { mCallback(gesture, count, mContext); }

	Callback mCallback;
	void *mContext;
	GestureTiming mTiming;
	uint32_t mSince = 0;
	uint8_t mCount = 0;
	bool mPressed = false;
	bool mLong = false;
	Stage mStage = Stage::Short;
};

} // namespace OneButton
