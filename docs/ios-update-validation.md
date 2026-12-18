# iOS icon refresh validation

The app uses 12 icons in numeric order, displayed as four columns and three rows.
Logo1 is the default and App Store icon; Logo2 through Logo12 are iOS alternates.
Short taps select, long presses open a dismissible preview without selecting.
All icons are available without XP or level conditions.

## Uploaded source mapping

Source: the user-provided Logolar.zip. Source images are 1024 x 1024 opaque RGB
WebP files. The complete square is resized without cropping, stretching or
removing its gold frame. Native outputs are RGB PNGs with no alpha channel.

| Uploaded filename | iOS catalog | App identity |
|---|---|---|
| Logo1.webp | AppIcon | Logo1 |
| Logo2.webp | Logo2 | Logo2 |
| Logo3.webp | Logo3 | Logo3 |
| Logo4.webp | Logo4 | Logo4 |
| Logo5.webp | Logo5 | Logo5 |
| Logo6.webp | Logo6 | Logo6 |
| Logo7.webp | Logo7 | Logo7 |
| Logo8.webp | Logo8 | Logo8 |
| Logo9.webp | Logo9 | Logo9 |
| Lago10.webp | Logo10 | Logo10 |
| Lago11.webp | Logo11 | Logo11 |
| Lago12.webp | Logo12 | Logo12 |

The previous additional icon and unused mockup asset have been removed from the
current source tree, Flutter asset list, icon catalogs, localization and tests.
The native channel restores the primary icon if iOS reports a retired alternate
name. This upgrade path still needs verification on a physical device.

## Validation limits

Widget tests cover the 12 choices, native-channel selection/restoration mocks,
selection failures, long press without selection, and the 4 x 3 layout at narrow
iPhone and iPad widths in Turkish and English. Android never calls the alternate
icon channel. Native icon pixel dimensions and alpha channels are checked.

Xcode is unavailable on the Linux host. A signed build, generated icon metadata,
actual Home Screen changes and persistence across process termination must be
checked on iPhone/iPad. iPad rotation, multitasking, keyboard and large text
still require physical testing. No review submission or Codemagic build is run.

## Uploaded source SHA-256

- Logo1.webp: `6ab3eb2a25786db546877965b1784aeaa35f517c82cc913c204f4dd908ceaa99`
- Logo2.webp: `d0f50e6131fc8bf242dacc650e412894f2aafa2f89fc863bd32e40269dfb5776`
- Logo3.webp: `c16805c16c6e3c8d2d66e556674745109bd7a9d6b35aeea0f68450d24af87778`
- Logo4.webp: `8fcdd2ee228e856e64f8242fad7f68ee26480c691a61acf8668e681d6a1101ed`
- Logo5.webp: `13c8144c951f56f78bf7866e7634b4705e59c02c85f0b762a992dcbb168aea4a`
- Logo6.webp: `f7e716e467c9248e8e322262e8c8e07897e17e0a532e787a336b88143e5a9eb9`
- Logo7.webp: `ab3872f1f9cfd7e9b8ff0046a342cb890eea3b65c23ccd9bbe2875cfe3aaaacc`
- Logo8.webp: `48717659e79d0954950dfdac8ea9797d7bc9dcc45aa7bb27448ae7fc880473f5`
- Logo9.webp: `c9a5f4ffc23d215e46d114bf1cf270d5b82a1c8a9984cf3ea3846032722e7cd5`
- Lago10.webp: `2a52b1e4525a5c498ec3c3d577ee1136f5d500d6eb256533a9cf0ec6aececde9`
- Lago11.webp: `99f2e5c6f666f74aa27f58717a9d59214d8554886cab8853628adf87ce46f3f0`
- Lago12.webp: `8013f523a624114c81e1a2510f52b5685749c9100c0f2670dc1710b14084f3c0`
