# Nimbra iOS issue #147 — rotation evidence

[Verification report](VERIFICATION.md) · [Test results](test-results.txt) · [UI test driver](SidebarRotationUITests.swift)

The screenshots and recordings use native simulators and Nimbra’s bundled sample data. Jabed also confirmed that the finished sample build works in both orientations on his physical iPhone Duo. Comparisons show the upstream build on the left and the fixed build on the right, both after rotation.

| Device | Starred evidence | Done evidence |
| --- | --- | --- |
| iPhone Duo internal display | [Comparison](iphone-duo/light/starred-comparison.png) · [Before video](iphone-duo/light/starred-upstream.mp4) · [After video](iphone-duo/light/starred-fixed.mp4) | [Comparison](iphone-duo/light/done-comparison.png) · [Before video](iphone-duo/light/done-upstream.mp4) · [After video](iphone-duo/light/done-fixed.mp4) |
| iPad mini (A20 Pro) | [Comparison](ipad-mini/light/starred-comparison.png) · [Before video](ipad-mini/light/starred-upstream.mp4) · [After video](ipad-mini/light/starred-fixed.mp4) | [Comparison](ipad-mini/light/done-comparison.png) · [Before video](ipad-mini/light/done-upstream.mp4) · [After video](ipad-mini/light/done-fixed.mp4) |
| iPad Pro 11-inch (M5) | [Comparison](ipad-pro-11/light/starred-comparison.png) · [Before video](ipad-pro-11/light/starred-upstream.mp4) · [After video](ipad-pro-11/light/starred-fixed.mp4) | [Comparison](ipad-pro-11/light/done-comparison.png) · [Before video](ipad-pro-11/light/done-upstream.mp4) · [After video](ipad-pro-11/light/done-fixed.mp4) |
| iPad Air 11-inch (M4) | [Comparison](ipad-air-11/light/starred-comparison.png) · [Before video](ipad-air-11/light/starred-upstream.mp4) · [After video](ipad-air-11/light/starred-fixed.mp4) | [Comparison](ipad-air-11/light/done-comparison.png) · [Before video](ipad-air-11/light/done-upstream.mp4) · [After video](ipad-air-11/light/done-fixed.mp4) |
| iPad Pro 13-inch (M5) | [Comparison](ipad-pro-13/light/starred-comparison.png) · [Before video](ipad-pro-13/light/starred-upstream.mp4) · [After video](ipad-pro-13/light/starred-fixed.mp4) | [Comparison](ipad-pro-13/light/done-comparison.png) · [Before video](ipad-pro-13/light/done-upstream.mp4) · [After video](ipad-pro-13/light/done-fixed.mp4) |
| iPhone 17e | [Comparison](iphone-17e/light/starred-comparison.png) · [Before video](iphone-17e/light/starred-upstream.mp4) · [After video](iphone-17e/light/starred-fixed.mp4) | [Comparison](iphone-17e/light/done-comparison.png) · [Before video](iphone-17e/light/done-upstream.mp4) · [After video](iphone-17e/light/done-fixed.mp4) |
| iPhone Duo cover | [Comparison](iphone-duo-cover/light/starred-comparison.png) · [Before video](iphone-duo-cover/light/starred-upstream.mp4) · [After video](iphone-duo-cover/light/starred-fixed.mp4) | [Comparison](iphone-duo-cover/light/done-comparison.png) · [Before video](iphone-duo-cover/light/done-upstream.mp4) · [After video](iphone-duo-cover/light/done-fixed.mp4) |

## Accessibility and additional navigation checks

- [Duo dark-mode Done](iphone-duo/dark/done-comparison.png) · [Before video](iphone-duo/dark/done-upstream.mp4) · [After video](iphone-duo/dark/done-fixed.mp4)
- [iPad mini dark-mode Starred](ipad-mini/dark/starred-comparison.png) · [Before video](ipad-mini/dark/starred-upstream.mp4) · [After video](ipad-mini/dark/starred-fixed.mp4)
- [iPad mini largest Dynamic Type, Starred retained](ipad-mini/largest-text/Starred-1-after.png)
- [Duo Sent after repeated rotations](iphone-duo/round-trip/Sent-roundtrip-return.png) · [Duo All inboxes after repeated rotations](iphone-duo/round-trip/All-inboxes-roundtrip.png)
- [iPad mini Sent after repeated rotations](ipad-mini/round-trip/Sent-roundtrip-return.png) · [iPad mini All inboxes after repeated rotations](ipad-mini/round-trip/All-inboxes-roundtrip.png)
- [iPhone 17e Done before Compose](iphone-17e/compact-navigation/Done-before-Compose.png) · [Composer opened](iphone-17e/compact-navigation/Compose-from-Done.png) · [Done after closing Compose](iphone-17e/compact-navigation/Done-after-Compose.png)
