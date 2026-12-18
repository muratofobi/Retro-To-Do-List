# iOS update: icons and image assets

## Icon mapping

Source: user-provided `Logolar.zip`. This records provenance, not a third-party
commercial license verification. The archive and its original WebP files are not
bundled in the application.

| Source | iOS asset catalog | Runtime name | Role |
|---|---|---|---|
| Logo1.webp | AppIcon | Logo1 (native alternateIconName: nil) | Default / App Store |
| Logo2.webp | Logo2 | Logo2 | Alternative 1 |
| Logo3.webp | Logo3 | Logo3 | Alternative 2 |
| Logo4.webp | Logo4 | Logo4 | Alternative 3 |
| Logo5.webp | Logo5 | Logo5 | Alternative 4 |
| Logo6.webp | Logo6 | Logo6 | Alternative 5 |
| Logo7.webp | Logo7 | Logo7 | Alternative 6 |
| Logo8.webp | Logo8 | Logo8 | Alternative 7 |
| Logo9.webp | Logo9 | Logo9 | Alternative 8 |
| Original main icon | Classic | Classic | Klasik / Classic |

All nine source images are opaque RGB, 1024 x 1024. The full square is resized;
no crop, stretching or border removal is applied. The 1024-pixel PNG outputs
match the decoded WebP pixels exactly. All iOS icon PNGs are RGB without alpha.
Classic preserves the previous iOS icon files byte for byte (main b0a03fd).
All three Runner build configurations declare the nine alternate catalogs for
actool; generated icon metadata must still be checked in a signed iOS build.
Android launcher resources and its icon generation source remain unchanged.

The settings picker is iOS-only. It uses UIApplication.supportsAlternateIcons,
alternateIconName and setAlternateIconName via a method channel, without another
dependency. iOS owns persistence; the picker reads the real system state on
creation and resume. A failed change keeps the previous selection. A long press
opens a dismissible preview and never sends a selection request. No XP/level
condition is involved.

## Image size measurements

| Existing opaque image | Original PNG bytes | Lossless WebP bytes |
|---|---:|---:|
| img/background | 2,134,365 | 1,550,586 |
| img/fd65b01d-4afc-49e7-82e7-d9081b031de5 | 2,077,766 | 1,501,820 |

Pixel equality was checked after decoding. The 55 transparent PNGs, including
all 48 character portraits, are unchanged. The original set of Flutter images
shrinks from 4,934,484 to 3,774,759 bytes: 1,159,725 bytes saved (23.5%).
New icon previews add 3,416,136 bytes, so the complete img directory is now
7,190,895 bytes. Native iOS icon PNGs total 12,856,230 bytes before actool
compilation; that number is not an IPA-size estimate. iOS release size cannot
be measured on this Linux host. Icons are excluded from the WebP optimization.

## Validation and remaining device checks

Flutter analysis and the tests cover the privacy URL/fallback, timer
start/pause/reset/resume and one-time completion, localized/narrow layouts,
icon selection, restoration from mocked OS state, failed selection, long-press
preview, and no icon method calls on Android. Native icon catalog dimensions,
alpha channels, source pixel equality and Classic preservation are checked.
Flutter assets must contain the new WebP paths without the previous PNG copies
or the removed test audio.

The host has no Xcode/UIKit runtime. Before distribution, build with Xcode and
inspect generated CFBundleIcons/CFBundleIcons~ipad and all alternates in the
archive. On iPhone and iPad, select each icon, accept any system confirmation,
verify the actual Home Screen icon, terminate/reopen the app and check selection,
then restore Logo1. Also check real browser opening and lock-screen/background
notifications. Widget channel mocks do not prove these native behaviors.

iPad supports device family 2. Info.plist lists portrait and landscape for iPad,
but Flutter requests portrait orientations. Check rotation, multitasking,
keyboard, large text and bottom navigation on the physical iPad; no broad layout
or orientation change is made without that feedback.

## Source WebP SHA-256

- `Logo1.webp`: `6ab3eb2a25786db546877965b1784aeaa35f517c82cc913c204f4dd908ceaa99`
- `Logo2.webp`: `d0f50e6131fc8bf242dacc650e412894f2aafa2f89fc863bd32e40269dfb5776`
- `Logo3.webp`: `c16805c16c6e3c8d2d66e556674745109bd7a9d6b35aeea0f68450d24af87778`
- `Logo4.webp`: `8fcdd2ee228e856e64f8242fad7f68ee26480c691a61acf8668e681d6a1101ed`
- `Logo5.webp`: `13c8144c951f56f78bf7866e7634b4705e59c02c85f0b762a992dcbb168aea4a`
- `Logo6.webp`: `f7e716e467c9248e8e322262e8c8e07897e17e0a532e787a336b88143e5a9eb9`
- `Logo7.webp`: `ab3872f1f9cfd7e9b8ff0046a342cb890eea3b65c23ccd9bbe2875cfe3aaaacc`
- `Logo8.webp`: `48717659e79d0954950dfdac8ea9797d7bc9dcc45aa7bb27448ae7fc880473f5`
- `Logo9.webp`: `c9a5f4ffc23d215e46d114bf1cf270d5b82a1c8a9984cf3ea3846032722e7cd5`
