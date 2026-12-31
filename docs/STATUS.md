# Where the work stands

Date: 31 December 2026. Bring this up to date with every bundle that is published.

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

## First-person views at ground level

- The forest, ant hills, chambers and small stones share one 512 × 512 soil texture. Run `python3 tools/build_soil.py` with NumPy to reproduce the slope and occlusion data. The smallest detail fades out within 1.8 mm of the eye. All extra soil layers on the forest floor fade out by 22 cm.
- The ground uses rotated sampling footprints and a nearby coordinate origin. At insect scale, crossing a square or walking far from the world origin should leave the grain in place. The terrain heights and the camera scale are unchanged.
- Mound clods have rounded shoulders. Their texture follows the sloping sides, and the same triangles determine walking height. The burrow tests compare the mesh with the surface lookup in intact and raided colonies.
- Fallen leaves have lower tips. Sticks sit beside the leaves, and nearby moss and pebbles fit under the litter. Rosette blades meet at the crown, upright stalks have tapered sheaths and three creeping grasses follow the slope. Check the bank grass in front of an Atta sexdens colony from the worker's eye level.
- Ant and termite models share vertices along the shell, bend at closed joints and move each antenna separately. The small-animal tests cover 15 ants and four termites. These are visual changes to existing species.
- Closing a browser world mid-load now breaks the unfinished planting tasks' references to their own square.

## One saved life across all 302 playable species

- Begin draws a first-stage species. Continue resumes the saved life. The title and pause screens share a single progression and offer no species selector. Browsing the guide or switching to a colony member preserves the current species.
- The six stages contain 64, 87, 87, 46, 10 and 8 species. All 297 animals and 5 mobile river microbes are eligible. The 99 plants (including algae) and 10 species in the fungi group remain in the forest and field guide. Birth weights are independent of current regional population counts.
- Complete the current goal to advance via J or Enter. Each advance draws once from the next stage using its species weights. A new life after death or the final stage starts at stage 1.
- Existing saves keep their progress. A red-bellied piranha saved at stage 1 finishes that stage as before. New draws use stage 4 for that species. The 22 original animals keep their specialised skills and growth quests. Other species receive objectives based on how they move and feed.

## Scale and camera

- A leafcutter worker is 9 mm long. Its eyes rest 2.43 mm above the surface at its head, and it walks about 46 mm per second. Small walkers use body-scaled clearance, reach, speed and steps. Short walking goals use centimetres. Workers cover the same distance per second underground, and the odometer records metres.
- Small animals react to the actual player's size. Wild schools use the playable length of each of the 14 fish species with 10% variation in either direction. The simplified school mesh remains shared.
- The camera follows the terrain at the head even on downhill slopes. Gait bob, roll and terrain response diminish with length. Minimum shake suppresses gait bob and roll. A real jump still lifts the view.
- Tests exercise the 302 bodies, ant trails and chamber distances. The camera check compares a rat, an ocelot and a jaguar at the same walk phase.

## Consistency checks for this release

- The browser prepares each file in memory and keeps the current and backup names stable. This prevents IndexedDB from looking up a temporary file that has already been renamed. The save format and immediate localStorage copy are unchanged.
- The common start, pause, save, quest, death and continue screens use the actual species. The old temporary play mode and picker are gone. The controller saves location, needs, quest, movement and colony state in the normal life file.
- Click hunts larger prey, leaving a carcass. E feeds on it. The growth bonus uses named species, even within a single patch of ants. Completing a mission no longer protects the player from attacks, hunger or drowning. The world keeps its clock at each rise.
- The start screen uses a forest viewing distance even if the saved camera is inside a tunnel. Land grass runners sit closer to the soil, and have finer, darker, curved stems.
- Check the full six-stage route via the production buttons in tests/menus.gd. A seeded draw selects each test case, while simulated objective completion and death isolate the transitions. This test is separate from playing every quest to completion.

## Stamina and settings

- The original 100-point reserve now averages about 150 across all 302 playable species. The weights in `sim/endurance.gd` reflect travel style, ambush, body size and other traits. Saved stamina remains a fraction.
- Hiding on land and sprinting both cost 11.5 points per second. Resting or walking restores 8.5 per second. Exhaustion clears C until the player has recovered above 30% and presses C again. Fliers, climbers and diving animals with vertical movement use C to descend. The stamina meter is separate from food.
- J shows the current and maximum reserve. Esc opens the pause menu with settings. Changing graphics settings underground preserves the camera and colony role. The speed check stays available on the title screen.

## First-person sight and rain

- The camera follows the head landmarks of the current species or caste. On land the lens follows the soil under the head, including the triangles of loose dirt on an ant mound. Ant chambers use the same scale as their colony outdoors. A worker carrying food sees a small portion at the edge of its view.
- Different species share the movement keys, aiming cross, food outlines, map, journal, field guide and web. F at a ground-ant entrance or underground and G inside a burrow keep their local actions. Birds, climbers and swimmers with vertical controls hold Space or C to rise or descend.
- The web build prepares ambient recordings and thunder while loading. Browser playback continues across slow frames and silent layers stop. Rain renders only the active groups of drops, with ground samples for splashes spread across frames.
- In a paired test using Chrome 159, the public WebAssembly runtime and local packs, the same stationary frog made two turns in a storm at low quality. The measured 30 seconds of audio contained 5.52 seconds of gaps before the change and zero after. Median frame time went from 27 to 25 ms and the 95th percentile from 41 to 34 ms. Three frames still exceeded 100 ms in 42.5 seconds. Preparing the clips used roughly 113 MiB in browser memory and added about two seconds to startup in this test. Other hardware and the smaller published packs can differ.

## Ant homes and playable colony members

- Both F and the food delivery shortcut now check the live entrance and its exact species. A remembered coordinate, a different species, an unloaded mound, water or a raid cannot grant entry. The session keeps each mound's food and brood separate. A dry fallback site can host a real new mound without changing an existing colony.
- G hands control to another ant inside the burrow. Workers carry and feed, defenders call a patrol and can go outside, and reproductives use stored food for a clutch. The 12-second patrol and 15-second laying interval are game timings. The colony roles share one entry per species in the draw and the guide.
- The models distinguish the large defensive workers of [Atta](https://resjournals.onlinelibrary.wiley.com/doi/full/10.1111/j.1365-2311.2007.00877.x) and [Pheidole](https://pubmed.ncbi.nlm.nih.gov/28521942/). [Dinoponera](https://jhr.pensoft.net/article_preview.php?id=1626) uses a reproductive worker. Guards and reproductive workers retain the body of their species.
- Tested all 301 other playable kinds against an Atta cephalotes entrance and tried food delivery by the other five ground ants. In 216 sampled births across six species, all landed within range of a matching entrance. Five needed the wider search beyond eight metres.

## Opening view, animal eyes and understory

- The title, performance check and results have their own forest camera. On land it tests nine positions and 24 headings against the trunks and leaf clusters before panning. The animal still walks for the performance check. The menu hides its body and food outlines and returns the view to its own eyes on entry.
- The resting muzzle stays low as the field of view changes. The spiny rat's muzzle covered about 21% of the picture height and now covers about 5%. Reaching, biting and eating retain their movement. The forelegs now share the coat around the elbow. The tegu and caimans keep their feet farther from the centre on a crouching turn. A fine edge can still show on the caiman forearm at the limit of a downward lean.
- Ground seedlings keep clear of flared roots. Only species with a climbing or nest growth form can attach to bark. The placement review found 12 intrusions in 36 sampled squares before the change and none on the same squares afterwards.
- Wind and distant models keep the stems connected to their leaves. Leaf damage no longer cuts through stems or bark. Visual checks covered 15 plant species at four detail levels and the original 22 animals in six poses.

## Close views and habitat behaviour

- The six soil-nesting ant species can enter a mound with F. The passage, pantry and nursery are a separate underground scene at the same location. The player carries portions between rooms and can feed larvae. The surface simulation stays at the entrance. Ants emerge on the worker trail. The camera rises near the shaft so the lip cannot hide the player.
- Birds launch, turn, glide, flare and fold their wings on landing. Hummingbirds hover. Large soaring birds lose height slowly. A returning parent can feed chicks at its own nest. Wild birds have feeding trips. Swimmers respond to currents, turn with inertia and move more slowly relative to the bank when swimming upstream. Air-breathing dive times are scaled for gameplay. Surface insects have a skimming objective.
- Ground contact follows slopes. Antennae, wings and legs have independent motion on selected small species. The underside and rim of shelf fungi are visible up close. First-person changes address the eel fins, tayra elbows and extreme downward bites. The review covered six poses for each of the 22 original animals.
- Initial insect geometry is spread over loading frames. River texture updates are spread over multiple frames. These changes target individual stalls. Region catch-up and sustained frame times still need work.
- The default suite includes burrow, flight and motion checks. The Korean guide covers nest controls, water and air.

## Wildlife and habitat balance

- The regional population rules live in `sim/population.gd`. The habitat-free reference simulation remains unchanged. New 500 m regions support more vegetation, insects and prey. Apex predators occupy distinct core areas and patrol adjacent regions. Vacancies are counted across active neighbours before an arrival. Existing saves keep individuals and use the new limits as time advances.
- In the same 64-region sample below, initial individual counts rose from 47,291 to 54,507 across the same 190 species. Rats went from 3,698 to 6,007, tapetis from 1,210 to 1,980 and capybaras from 913 to 1,305. Jaguars fell from 148 to 39 and pumas from 131 to 28. The two cats shared 6 regions initially, down from 64. Counts are gameplay targets. A second check ran the nine neighbouring regions for 30 days each with seeds 7, 42 and 105. Seed 7 started with 6 jaguars and 4 pumas and ended with the same counts.
- Ant mounds have walkable relief, returning workers, clipped leaves and edible individuals. Digging temporarily closes an entrance. In one 240-position frog sample, nearby edible insects within 70 cm averaged 25.53, up from 12.75. Five nest styles use real tree surfaces, species-specific placement and visits from adults. The nine-day brood animation leaves population accounting to the simulation.
- Native play checks included a leafcutter delivery and an Enter transition to a moth, a macaw flight, a sloth climbing, a swimming arapaima and a bacterium dividing. The movement check covers the 302 playable species. It does not complete every possible quest in every habitat.

## Species-specific growth and abilities

- The README lists controls and senses for the 22 animals with growth quests. For these animals, stages 1 to 5 have one objective drawn at birth. An old save retains a finished objective or the best progress fraction. The final legend pair remains. Saves from four ranks keep their animal and objectives. Best ranks 3 and 4 map to 4 and 6.
- The 12 additions have matching first-person faces, lessons in both languages, cooldowns, ability icons and quests. The new skills include digging for real colonies, stunning nearby fish, tracking food by touch or echo and constricting live prey. Air-breathing swimmers surface before their air runs out.
- Press C to crouch on land and press it again to stand. Sprinting, jumping and opening a menu also clear it. A nearby hungry predator checks the path through the terrain, roots and trunks. Detection at close range depends on hunter length, from 1.1 to 2.5 metres.
- The frog and food variety goals count named prey separately within the same group. Old group counts are retained and matched to the latest corresponding meal where possible. Growth still uses dietary groups for its variety bonus.

## Earlier wildlife activity and frame times
- Seed 7, 64 habitat regions, initial census of individually simulated animals counted 47,291 individuals in all 190 animal species across 56 groups. Small life and vegetation are separate biomass pools. Keep the existing animal budget per quality level. Reserve some nearby encounters when distant groups fill the view. Incoming herds now spread model creation across updates.
- A second 50-second jaguar observation after a 10-second warm-up at the same seed averaged 3.57 animals within 24 m, up from zero. This sample kept the camera still and excluded player interactions. It is a spot check. Groups vary with light, location and habitat.
- Perched animals avoid returning to their exact perch. They retry a failed search promptly. Ground animals that try to walk without advancing change direction. Sleep, feeding and deliberate rests remain.
- Periodic saves now span five frames. Pause, death and exit supersede pending writes. In a Chrome test on a 385 KB snapshot, file work averaged 19.9 ms in one step before the change and 8.2 ms for the longest step after it. Snapshot capture is separate.
- Staged vegetation generation and mesh uploads matched the original placement and triangle counts for 20 medium-quality chunks. CPU upload p95 on the M1 fell from 18.73 to 6.10 ms in a paired trial. Extra mesh surfaces can increase draw calls. Measure frame times independently on each renderer.

## Small life and field guide
- The 98 assigned species have had their model pass. The other six tiny species were already covered by the ant pass. Real lengths, habitats and the 411 species IDs remain unchanged.
- Butterflies use the same two-sided markings in flight and in the guide. Keep the wing pigment parameters as vectors when copying materials for flight.
- The guide reuses the current forest library for all 103 plant and fungus entries. Only the selected tree is assembled. Small creatures now fit through a full turn.
- On an M1 Mac the compatibility renderer showed all 103 plant portraits and all 104 tiny ones without cropping at 1280 × 800. The tiny ones were checked at six angles.

## Forest shapes and the view from the ground
- Ground-level foliage now bends from the base. The close shader no longer cuts every blade at a fixed height. Leaf stalks, grass tips, Monstera holes, small trunk roots and bending branch connections were checked in field and guide views.
- All 103 entries in `docs/tasks/plants.txt` use the in-game models. The first 25 use `world/understory.gd`. The others use `TreeFactory` with the species settings in `PlantLibrary`. The two submerged species root at the river bed. Shelf fungi face out from their wood, including on sloping logs. The short piece of wood in a shelf portrait belongs to the guide.
- Render all eight groups with `tools/plant_sheet.gd -- all <existing directory>`. On macOS the compatibility renderer checked four views of each species. All were visible inside the frame. This checks the portraits, not every random placement.
- During a walk, hop and strikes from frog height we found a high dry leaf, a flat shrub base and a tongue that could appear disconnected when looking down. The fallen leaves, twig positions, root collar, tongue origin and missed strikes were adjusted. Ground height and shake settings stayed the same.

## Goals and nearby food
- During growth the corner shows the daily rations still needed, after food preference, snack size and variety are accounted for. One insect is not a fixed unit. The estimate rounds up to hundredths. The actual quest draw is made at birth and saved. These tasks only become active at adulthood. Older young saves get a preview on first load. J explains the conditions, shows progress, and offers a random rise once eligible.
- Food is outlined on the object only. No edge, screen or minimap markers point to meals. Tapping E still searches, holding E feeds from a body. One icon at the top shows the strongest threat and a direction where applicable.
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
