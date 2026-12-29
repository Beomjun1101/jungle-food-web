# What changed, and how it was tested

This covers the work since version `cf41da7`. It holds 411 species, 86 feeding groups and six playable animals.

How sure each point is:

- **Played**: seen working in the real game, in Chromium, with real mouse clicks and keys
- **Tested**: an automatic test or a picture from the real game shows it
- **Needs you**: can only be judged on a real Mac or a real graphics card

## Faults repaired

| Fault | Cause | Now | How sure |
|---|---|---|---|
| Camera saw under the ground | the eye was moved without asking how high the soil is there | the eye always stays above soil, logs and roots | Tested |
| Black plants, black patches, leaf blackouts | leaf undersides got no light; soil and litter shared one height | leaves let light through; every thing has its own place | Tested |
| Models inside each other | things were placed without knowing about each other | trunks, logs, stones and plants keep their distance | Tested |
| A big leaf filled the view of small animals | plants ignored your head | plants bend aside in front of your eyes | Tested |
| Tree crowns looked false | flat round cards | leaves in layers on real twigs, from scanned leaves | Tested |
| Reloading healed you or saved you from danger | only rank was saved | wounds, poison, hunger, hunters, place and hour are saved | Played |
| Pausing did not save | saving was only every half minute | pausing, hiding and closing the page save | Played |
| A quick reload lost the last part of a life | browsers write files seconds late | a second copy is written at once | Played |
| Practice changed your real life | both used the same state | they are fully apart | Played |
| The speed check ran over your own life | the same | it has its own animal, and can be skipped | Played |
| Bites and meals were silent | the sounds existed but nothing played them | bite, miss, wound, chewing, drinking, and the prey's cry | Tested |
| An endless loading screen was possible | errors were not caught | clear message and **Try again**; broken downloads are tried again | Played |

## New

- Bodies you can see: muzzle, paws, jaws, the frog's tongue that really catches the insect
- Day, night, mist, rain and storm; animals wake, hunt and sleep at their own hours
- Special senses: ripples for the caiman, scent trails for the jaguar, blood in the water for the piranha
- Lessons in the first minutes of each animal
- A new food web screen and a field guide of every species

- Bodies that stay, are eaten by holding E, and rot away through flies, beetles, ants and fungi down to the bones
- One skill per animal on Q, attack on click, jump on Space
- Birth by chance among the lowest animals; death ends the climb
- Weather by chance with four seasons, ten minutes of day and ten of night, mist only from the weather
- A river that flows and carries things, with 19 new species in five new groups from algae to prawns
- Water that rises and falls with the seasons and the rain, and gives water life more or less room
- The Amazonian manatee, with its own body, eating the floating meadows
- Ears that turn to a sound, each by itself, and lie flat in fear; fins that wave, fold at speed and open to brake
- Caimans and otters swim with the tail, lie low in the water and leave a V of waves behind them, and so do you
- Soil and dead leaves near a frog's eyes keep their light at sunrise and sunset, without dark streaks
- The food web fits small windows: dots never touch, names keep off other dots, and every colour is explained
- Dangers that are not hunters: currents, eels, stingrays, vipers, herds, falling branches
- The whole game in English and Korean
- In a browser only the changed pieces are downloaded again

## All six animals, played in Chromium

This round was played before the new controls; the automatic tests cover the new ones.

Each one: begin, look, walk, run, crouch, attack, special skill, eat or drink, food web, status, pause and return.

| Animal | Result | Time to grow up (robot player) |
|---|---|---|
| Poison dart frog | all worked | about 6 minutes |
| Red-bellied piranha | all worked | 5 to 7 minutes |
| Tapeti | all worked | about 8 minutes |
| Ocelot | all worked | 8 to 13 minutes |
| Spectacled caiman | all worked | about 5 minutes |
| Jaguar | all worked | 10 to 15 minutes |

Also played: new life, reload at once and continue (same place, hunger and hour), practice and back, Low, Medium and High,
another browser tab, death, reload after death, next life. No page errors.

Every screen was checked at 1280×720, 1366×768, 1440×900, 1920×1080 and 2560×1440: no text or button outside the window.

## Speed

Same place, same sunshine, 1280×720, ocelot. Less to draw means more pictures per second.

| | Draw calls | Triangles | Graphics memory |
|---|---|---|---|
| Medium before | 607 | 4,677,000 | 940 MB |
| **Medium now** | **398** | **1,616,000** | **454 MB** |
| Low now | 220 | 660,000 | 352 MB |
| High now | 675 | 4,055,000 | 587 MB |

These are measured amounts of work, not frames per second: the test computer has no graphics card. **Needs you.**

## Old saves

Lives and settings from earlier versions still open. A save from before lives were stored keeps its rank and quests and starts
in a new place. Two copies are kept; if the newest is damaged, the one before is used.

## Known limits

- Frames per second on a real Mac and a real graphics card are not measured yet.
- The Mac app was built and its contents checked, but it was not started on a Mac.
- The browser version was opened without errors in Chromium, Firefox 153 and WebKitGTK 2.52, which shares its engine with Safari. Safari itself, on a Mac, was not tested.
- Korean names were checked against Korean sources in December 2026. About 90 matched, and over 60 were corrected. For about 250 no fixed Korean name was found, so ours describe the animal or plant.

## Pictures

![Seven low views, before and now](pictures/low-views-before-after.jpg)
![One day](pictures/one-day.jpg)
![Eating and drinking](pictures/eating-and-drinking.jpg)

Leaf in front of the eye: [before](pictures/leaf-at-eye-before.jpg), [now](pictures/leaf-at-eye-now.jpg)

## Files

Every changed file: https://github.com/Beomjun1101/jungle-food-web/compare/cf41da7...main

| Folder | What changed |
|---|---|
| `sim/` | weather, animal hours, one life on disk, quests, growth, speed check |
| `world/` | ground, plants, crowns, trunks, water, sky, rain, light, placing |
| `actors/` | your body and camera, tongue, insects, wild animals, scent trails, a life as data |
| `ui/` | signs on the screen, lessons, food web, field guide, sound, settings |
| `tests/`, `tools/` | tests for all of the above; tools that make pictures and measure |
