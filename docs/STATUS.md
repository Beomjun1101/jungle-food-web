# Where the work stands

Date: 30 December 2026. Bring this up to date with every bundle that is published.

## The plan the owner approved
Improve the looks of everything, at most 5 agents at once, and publish after each bundle:

| Roles ([list](TEAM.md)) | What | State |
|---|---|---|
| 1-16 | 160 animal species | done |
| 38, 40 | food web balance, code review and Korean | done |
| 17-21 | 50 animal species | done |
| 22-30, 33 | 98 small animals and microbes, plants in the field guide | done |
| 31, 32 | 103 plants | open: the next step |
| 34 | background ecosystem without stutter | open |
| 39 | speed of the picture, size of the download | open |
| 35, 36, 37 | aim, Windows and Linux, tests | only when something is wrong there |

Instructions for the open roles: [tasks/](tasks/README.md).

## Small life and field guide
- The 98 assigned species have had their model pass. The other six tiny species were already covered by the ant pass. Real lengths, habitats and the 411 species IDs remain unchanged.
- Butterflies use the same two-sided markings in flight and in the guide. Keep the wing pigment parameters as vectors when copying materials for flight.
- The guide reuses the current forest library for all 103 plant and fungus entries. Only the selected tree is assembled. Small creatures now fit through a full turn.
- On an M1 Mac the compatibility renderer showed all 103 plant portraits and all 104 tiny ones without cropping at 1280 × 800. The tiny ones were checked at six angles.

## Frog hunting
- The first lesson explains the gold aiming cross. The tongue makes a soft flick as it launches. Only a catch makes the contact sound and flattens the pad against the insect for a 45 ms hold. The forest keeps moving.
- A missed shot starts returning immediately. The food check, camera movement and swallow time are unchanged. `tests/test_tongue.gd` checks both sound sequences and the timing.

## Frog camera
- Reproduced dark, oversized green spikes in the compatibility renderer. Disabling just the moss isolated them. Shoots now have folded blades, use the renderer's colour space and yield under the frog. The ground and camera height are unchanged.
- `tools/look.gd` reads the current plant variants again. For repeatable pictures use `make=1` once, then reuse the spots file. A broad leaf can still fill the upward view from underneath.
- The old stack of free-floating brown discs was not seen in this check. The current shelf fungi grow on wood. Check the edges of individual caps on sloping logs when revisiting fungi.

## Suspicions, not proven
- Vampire bats may stalk the player like big hunters.
- A full hunter that snaps at a small fish makes it vanish instead of leaving it.
- `Progress.lot()` may divide by zero.
- The spelling "Wimpel piranha" looks wrong. It is a display name, so ask before renaming.
- Dwarf caimans share the head of the big caimans.
- *Serrasalmus brandtii* may not live in the Amazon basin. *Gymnopithys bicolor* there may be *G. leucaspis*. Ask the owner before any change of species.
- Some mammals and monkeys stand a little like dogs.
- Folded bird wings have a lump at the bend.

## Not tested or not possible so far
- Nobody has measured frames per second on a real graphics card. Safari on a Mac was not tried.
- The sounds were chosen by their spectrogram, not by ear. For jaguar, harpy eagle and tapir no free recording was found: these are made by computer.

## Open question for the owner
Should more animals be playable in ranks 2 and 4?

## Small faults known in finished species
- Uakari: the coat is not shaggy. Twist-necked turtle: shell not flat enough, no groove. Smoky jungle frog: hind legs of a toad.
- Tinamou, toucan and tapeti come out a little short. The vultures share one body, so their wings are a compromise.
- Tambaqui: faint ripples on the back. Tetras: fins grey instead of clear.
- Bee wing membranes and the rim of Stolas are opaque. Very thin web strands and hairs fade at a distance. The peacock katydid holds a static display pose.
