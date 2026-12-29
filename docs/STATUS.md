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
| 31, 32 | 103 plants and fungi | model pass done |
| 34 | background ecosystem without stutter | hourly work reduced, region catch-up open |
| 39 | speed of the picture, size of the download | open |
| 35, 36, 37 | aim, Windows and Linux, tests | only when something is wrong there |

Instructions for the open roles: [tasks/](tasks/README.md).

## Ten playable animals
- Birth and rebirth still draw a frog or piranha. The next draws have two, three and three possible animals. All ten use existing species and models from the 411. See the README for controls.
- In rank 2 the red-rumped agouti can bite to escape a hunter. Sniff marks real fruit in nearby plant cells for 12 seconds. E checks reach, blocked paths, hunger and depleted patches. A save keeps the scent timer and cooldown.
- In rank 3 the giant otter catches a small fish by swimming through a shoal with Q. Small fish are its staple. Swimming distance counts movement through the water and excludes passive drift.
- In rank 4 the puma leaps from land and the black caiman surges from water. Each needs three kills with its skill and seven days as an adult. The jaguar keeps its original goals. An attack leaves a body to eat.
- Amphibious animals prefer a bank beside water deep enough for fish. In the first playthrough a shallow flooded patch had no fish nearby. The new search found a river for both new swimmers. The fallback still accepts a shallow bank if the search finds no deeper water.
- The four new roles have first-person jaws, teeth, paws, Korean and English lessons, skill icons and objectives. On the Mac compatibility renderer, the agouti ate a marked fruit, the otter caught a fish, the puma leapt and the black caiman rushed ashore. The automated role checks also put prey in front of both ambush hunters.

## Small life and field guide
- The 98 assigned species have had their model pass. The other six tiny species were already covered by the ant pass. Real lengths, habitats and the 411 species IDs remain unchanged.
- Butterflies use the same two-sided markings in flight and in the guide. Keep the wing pigment parameters as vectors when copying materials for flight.
- The guide reuses the current forest library for all 103 plant and fungus entries. Only the selected tree is assembled. Small creatures now fit through a full turn.
- On an M1 Mac the compatibility renderer showed all 103 plant portraits and all 104 tiny ones without cropping at 1280 × 800. The tiny ones were checked at six angles.

## Forest shapes and the view from the ground
- All 103 entries in `docs/tasks/plants.txt` use the in-game models. The first 25 use `world/understory.gd`. The others use `TreeFactory` with the species settings in `PlantLibrary`. The two submerged species root at the river bed. Shelf fungi face out from their wood, including on sloping logs. The short piece of wood in a shelf portrait belongs to the guide.
- Render all eight groups with `tools/plant_sheet.gd -- all <existing directory>`. On macOS the compatibility renderer checked four views of each species. All were visible inside the frame. This checks the portraits, not every random placement.
- During a walk, hop and strikes from frog height we found a high dry leaf, a flat shrub base and a tongue that could appear disconnected when looking down. The fallen leaves, twig positions, root collar, tongue origin and missed strikes were adjusted. Ground height and shake settings stayed the same.

## Goals and nearby food
- During growth the corner shows the daily rations still needed, after food preference, snack size and variety are accounted for. One insect is not a fixed unit. The estimate rounds up to hundredths. The actual quest draw is made at birth and saved. These tasks only become active at adulthood. Older young saves get a preview on first load. J explains the conditions, shows progress, and offers a random rise once eligible.
- Up to three green food marks and four warnings share the edges. Danger gets priority. The nearest eligible food in a direction must have a clear path. A full player sees no green marks. Marks show a direction to explore, not a guaranteed catch. A quick E still searches a patch. Hold E on a body.
- The relative body temperature in J depends on weather, exposure, water, exertion and animal type. Extreme heat or cold slows natural healing by at most 10%. Saves without this field load at a comfortable temperature.
- The food web indexes links and shares the diet weights for each kind within an hour. In two 24-hour comparisons with seeds 7 and 42, population and serialized state matched before and after. Long absences may still cause a pause on returning to a region. Measure this separately from the regular background work.

## Frog hunting
- The first lesson explains the gold aiming cross. The tongue makes a soft flick as it launches. Only a catch makes the contact sound and flattens the pad against the insect for a 45 ms hold. The forest keeps moving.
- A missed shot starts returning immediately. Releasing movement brakes a strike. Only an available attack shows a gold cross. An insect is removed after swallowing. An insect that flees can still escape. `tests/test_tongue.gd` checks both sound sequences and the timing.

## Frog camera
- Reproduced dark, oversized green spikes in the compatibility renderer. Disabling just the moss isolated them. Shoots now have folded blades, use the renderer's colour space and yield under the frog. The ground and camera height are unchanged.
- Chrome also showed triangular tips poking through fallen leaves. New moss now avoids the tilted footprint of both the large forest leaves and the small near-camera fragments. Check the same path at ground level when adjusting leaf density or the moss patch radius.
- `tools/look.gd` reads the current plant variants again. For repeatable pictures use `make=1` once, then reuse the spots file. A broad leaf can still fill the upward view from underneath.
- The old stack of free-floating brown discs was not seen in this check. The current shelf fungi grow on wood. Recheck a reported site from the same coordinates if the stack returns.

## Checked against the handoff
- Vampire bats feed on a compatible host without killing or scattering it. The local interaction respects the host's region.
- Failed bites and full hunters leave the fish in its school. Moving to another carcass resets the time spent holding E.
- An early or duplicate rise request no longer draws from an empty list.

## Suspicions, not proven
- The spelling "Wimpel piranha" looks wrong. It is a display name, so ask before renaming.
- Dwarf caimans share the head of the big caimans.
- *Serrasalmus brandtii* may not live in the Amazon basin. *Gymnopithys bicolor* there may be *G. leucaspis*. Ask the owner before any change of species.
- Some mammals and monkeys stand a little like dogs.
- Folded bird wings have a lump at the bend.

## Not tested or not possible so far
- Nobody has measured frames per second on a real graphics card. Safari on a Mac was not tried.
- The sounds were chosen by their spectrogram, not by ear. For jaguar, harpy eagle and tapir no free recording was found: these are made by computer.

## Small faults known in finished species
- Uakari: the coat is not shaggy. Twist-necked turtle: shell not flat enough, no groove. Smoky jungle frog: hind legs of a toad.
- Tinamou, toucan and tapeti come out a little short. The vultures share one body, so their wings are a compromise.
- Tambaqui: faint ripples on the back. Tetras: fins grey instead of clear.
- Bee wing membranes and the rim of Stolas are opaque. Very thin web strands and hairs fade at a distance. The peacock katydid holds a static display pose.
