#pragma once
namespace MizzeCapturePolicy {
// Capture settings never grant access and never hide the local licensed view.
constexpr bool LocalVisible(bool licensed,bool streamer){(void)streamer;return licensed;}
constexpr bool CaptureRequested(bool streamer){return streamer;}
}
