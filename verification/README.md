# Issue #175 — actual Nimbra verification

The screenshots and recordings use the built-in sample mail in the actual Nimbra reader. The source tested was `387623b` against upstream `b143397`, using iOS/iPadOS 27.3. Video clips retain the original timing, omit test setup/teardown where practical, and are upright for their orientation. Full recordings are retained locally.

[Test results and physical acceptance](TEST_RESULTS.md)

![Actual Duo before and after](screenshots/duo-comparison.png)

## Before and after on each device

| Device | Before | After | Full address | Before video | After video |
| --- | --- | --- | --- | --- | --- |
| iPhone 17e (dark) | [Screenshot](screenshots/iphone17e-before.png) | [Screenshot](screenshots/iphone17e-after.png) | [Screenshot](screenshots/iphone17e-full-link.png) | [Play](videos/iphone17e-dark-before.mp4) | [Play](videos/iphone17e-dark-after.mp4) |
| iPhone 17e (light) | [Screenshot](screenshots/iphone17e-light-before.png) | [Screenshot](screenshots/iphone17e-light-after.png) | [Screenshot](screenshots/iphone17e-light-full-link.png) | [Play](videos/iphone17e-light-before.mp4) | [Play](videos/iphone17e-light-after.mp4) |
| iPhone 18 Pro Max | [Screenshot](screenshots/iphone18promax-before.png) | [Screenshot](screenshots/iphone18promax-after.png) | [Screenshot](screenshots/iphone18promax-full-link.png) | [Play](videos/iphone18promax-before.mp4) | [Play](videos/iphone18promax-after.mp4) |
| iPhone Duo cover | [Screenshot](screenshots/duo-cover-before.png) | [Screenshot](screenshots/duo-cover-after.png) | [Screenshot](screenshots/duo-cover-full-link.png) | [Play](videos/duo-cover-before.mp4) | [Play](videos/duo-cover-after.mp4) |
| iPhone Duo inner portrait | [Screenshot](screenshots/duo-inner-portrait-before.png) | [Screenshot](screenshots/duo-inner-portrait-after.png) | [Screenshot](screenshots/duo-inner-portrait-full-link.png) | [Play](videos/duo-inner-portrait-before.mp4) | [Play](videos/duo-inner-portrait-after.mp4) |
| iPhone Duo inner landscape | [Screenshot](screenshots/duo-inner-landscape-before.png) | [Screenshot](screenshots/duo-inner-landscape-after.png) | [Screenshot](screenshots/duo-inner-landscape-full-link.png) | [Play](videos/duo-inner-landscape-before.mp4) | [Play](videos/duo-inner-landscape-after.mp4) |
| iPad mini portrait | [Screenshot](screenshots/ipad-mini-portrait-before.png) | [Screenshot](screenshots/ipad-mini-portrait-after.png) | [Screenshot](screenshots/ipad-mini-portrait-full-link.png) | [Play](videos/ipad-mini-portrait-before.mp4) | [Play](videos/ipad-mini-portrait-after.mp4) |
| iPad mini landscape | [Screenshot](screenshots/ipad-mini-landscape-before.png) | [Screenshot](screenshots/ipad-mini-landscape-after.png) | [Screenshot](screenshots/ipad-mini-landscape-full-link.png) | [Play](videos/ipad-mini-landscape-before.mp4) | [Play](videos/ipad-mini-landscape-after.mp4) |
| iPhone 17e largest text | [Screenshot](screenshots/iphone17e-largest-before.png) | [Screenshot](screenshots/iphone17e-largest-after.png) | [Screenshot](screenshots/iphone17e-largest-full-link.png) | [Play](videos/iphone17e-accessibility-before.mp4) | [Play](videos/iphone17e-accessibility-after.mp4) |
| Duo cover largest text (initial compact candidate) | [Screenshot](screenshots/duo-cover-largest-native-candidate-clipped.png) | [Screenshot](screenshots/duo-cover-largest-after.png) | [Screenshot](screenshots/duo-cover-largest-full-link.png) | [Play](videos/duo-cover-accessibility-initial-candidate.mp4) | [Play](videos/duo-cover-accessibility-after.mp4) |

## Additional cases

| Scenario | Screenshot | Scrolled address | Recording |
| --- | --- | --- | --- |
| Long hostname at largest text | [Screenshot](screenshots/iphone17e-long-hostname-largest.png) | [Screenshot](screenshots/iphone17e-long-hostname-full-link.png) | [Play](videos/iphone17e-long-hostname-after.mp4) |
| Short link | [Screenshot](screenshots/iphone17e-short-link.png) | — | [Play](videos/iphone17e-short-link.mp4) |
| Copy the original link | [Screenshot](screenshots/iphone17e-copy-original.png) | — | [Play](videos/iphone17e-copy-original.mp4) |
| Open original link in Safari | [Screenshot](screenshots/iphone17e-open-link-safari.png) | — | [Play](videos/iphone17e-open-original.mp4) |

The Duo accessibility row compares the earlier compact candidate with the final full-sheet fallback. The other before captures are from the original upstream baseline.
