# Merge conflict verification

Rebased the five open Nimbra iOS fixes onto upstream `91031cd`, which includes the merged full-width Duo portrait navigation in #165.

All checks used iOS/iPadOS 27.3 simulators and bundled sample mail. The original PR verification contains baseline and physical acceptance evidence. These recordings and screenshots document the refreshed branches.

| PR | Previous head | Updated head | Unit tests |
| --- | --- | --- | --- |
| [#160](https://github.com/nimbra-mail/ios/pull/160) | `ffddf74` | `734d794` | 625 passed in 64 suites |
| [#167](https://github.com/nimbra-mail/ios/pull/167) | `0b4edb0` | `1068ea1` | 626 passed in 64 suites |
| [#169](https://github.com/nimbra-mail/ios/pull/169) | `a343516` | `e4c258e` | 625 passed in 64 suites |
| [#178](https://github.com/nimbra-mail/ios/pull/178) | `67c0059` | `d7756a2` | 625 passed in 64 suites |
| [#180](https://github.com/nimbra-mail/ios/pull/180) | `215c3dc` | `87c4173` | 632 passed in 65 suites |

## Simulator verification

- [#160](pr-160/README.md). The capsule remains at the bottom in split and fullscreen reading, including scrolling and restoration. The iPad keeps its top actions. The new portrait tab bar height remains part of the shared action capsule.
- [#167](pr-167/README.md). The closed Duo at Inbox Zero and the unfolded portrait and landscape with and without mail passed. Search returned sample conversations and More remained available. Portrait now uses the full-width Inbox introduced in #165.
- [#169](pr-169/README.md). The Duo cover, the unfolded display in both orientations, iPhone 17e and iPad passed refresh tests. Center and right-side pulls worked on the full-width portrait mailbox. New sample mail arrived, the full-width list remained visible, and opening the message worked. The iPad also passed All inboxes and refresh-to-arrival checks.
- [#178](pr-178/README.md). Duo landscape passed final removal, Undo, repeat removal and restoration after the toast expired. The full-width portrait mailbox returned after removal. iPad landscape and portrait checks passed.
- [#180](pr-180/README.md). Done and Undo were exercised on the Duo cover, unfolded portrait and landscape, iPhone 18 Pro Max and iPad landscape with the sidebar docked. The toast tracked the reader with mail remaining and the Inbox Zero artwork after removing the final conversation.
