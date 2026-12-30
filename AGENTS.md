# Jungle Food Web: guide for coding agents

A realistic first-person Amazon survival game in Godot 4.8 (GDScript; tools in Python and Node). Playable at
https://beomjun1101.github.io/jungle-food-web/. Read this first, then [docs/STATUS.md](docs/STATUS.md): what is done and what comes next.

## The owner
- After every change, list what was fixed, how it was verified and any outstanding issues. State any design assumptions.
- Before changing a feature, check the owner’s explicit decisions and the paths a player can actually take. Preserve those decisions across saves, menus and the published build. Do not add alternative modes or shortcuts unless requested.
- Writes Korean. **Answer in Korean**, short and in plain words: the owner is not a programmer.
- Decides only questions of game design. Choose all technical things yourself, and say what you chose.
- Say plainly what was tested and what was not. Never claim a test you did not run.
- Budget is zero: only free tools, sounds and models whose licence allows it (sources go into `CREDITS.md`).

## Fixed decisions
1. Realism first: someone who knows the real animal must recognise it. Then biology, and a complete, visible food web.
2. **Do not add, remove or rename species.** There are 411. Make the present ones better.
3. **Do not flatten the ground** to solve problems with walking.
4. Everything the game says exists must really be there: seen, met, or worked.
5. Keys: click attacks, Space jumps, Q is the one skill of each animal, hold E eats.
6. A killed animal leaves a body; bodies stay after eating until decomposers finish them. Nature must keep itself going.
7. One main game, one saved life. All 302 mobile species share the six weighted pools in sim/expedition.gd (64, 87, 87, 46, 10, 8). The 22 specialised animals are part of those pools. Draw on birth, death and advancement. No species picker, extra mode or reroll button.
8. Camera shake: "normal" is the default and "min" can be chosen. Keep walking motion lighter on larger bodies. Minimum shake removes gait bob and roll.
9. The browser download (about 73 MB) and storage must not grow without need.
10. Runs on macOS, Windows, Linux and in the browser. Multiplayer may come later, so keep `sim/` free of pictures.

## Set up (Linux)
```bash
bash tools/dev/setup.sh      # once: Godot 4.8, export templates, Python modules, Korean font, Node, a test browser
. tools/dev/env.sh           # in every new shell: sets $G (Godot) and $PY (Python)
```
On a Mac or Windows open the project in Godot 4.8 by hand; the commands below then take the path of that Godot in place of `$G`.

## Where things are
| Folder | What |
|---|---|
| `sim/` | rules of nature, saves, quests; knows nothing about pictures |
| `world/` | ground, plants, water, sky, weather |
| `actors/` | the player, wild animals, bodies, coats, small animals (`tiny_shapes.gd`), dangers (`dangers.gd`) |
| `ui/` | screens, field guide, sound (`soundscape.gd`), Korean text (`say.gd`) |
| `tests/` | `test_<suite>.gd` and robots that live a life |
| `tools/` | tables and scripts that make the data; `tools/dev/` helpers for developers |

### Generated files: never edit by hand
| Result | Change this |
|---|---|
| `data/species.json` | `tools/build_species.py` |
| `data/food_web.json` | `tools/build_food_web.py` |
| `data/coats.json` | `tools/build_coats.py` (its head explains all fields) |
| `assets/animals/*.glb`, `data/shapes.json` | `tools/build_animals.py`, `tools/animal_plans.py` |
| `data/ko.json`, the Korean font | `tools/korean/*.txt` (every new text on the screen needs a Korean line) |
| `assets/sounds` | `tools/build_sounds.py`; real recordings: `tools/build_recordings.py`, `tools/recordings.json` |

After a change: `bash tools/dev/rebuild.sh`, and commit the results with it. Sounds are not part of it: run their scripts yourself.

## Test
```bash
$G --headless --path . -s tests/check_scripts.gd                       # seconds: does every script load?
$G --headless --path . -s tests/run_tests.gd -- bodies small           # only the named suites
bash tests/all.sh $G                                                   # everything, about 10 minutes, ends with ALL GOOD
bash tools/dev/sheet.sh /tmp/a.png panthera_onca atta_cephalotes       # picture of up to 10 species
```
- `tests/all.sh` uses the whole computer. Run nothing else beside it, or tests run out of time.
- "Drawing is only allowed inside..." errors in the suite `screens` are harmless.
- Do not raise the limits of a test to make it pass. Fix the cause; if the test itself is wrong, say so.
- For anything you can see, make a picture and look at it. `tools/shot.gd`, `look.gd`, `play.gd` and `plant_sheet.gd` help; each explains itself.

## Publish
The owner wants finished, tested work on GitHub and on the site without asking again.
1. Start from the newest `main`. Work in small commits with a plain English message. Conflict marks (`<<<<<<<`) must never be committed.
2. `tests/all.sh` ends with ALL GOOD, then bring the work to `main` (push, or a pull request if you cannot push).
   `Builds run` on GitHub then starts the game on real Windows, Linux and Mac computers. "No runner available" is not our fault: run it again.
3. Site: on GitHub **Actions > Publish site > Run workflow**. It builds, plays in a browser, and publishes only without errors.
   The same by hand: `bash tools/web/build.sh $G`, then `node tools/dev/web_check.js build/web /tmp/shots`, and look at the pictures.
4. Bring `docs/STATUS.md` up to date.

## Traps that cost us time
- The browser uses `gl_compatibility`. A script naming a class that build lacks (`RenderingDevice`) does not load at all: the site once
  went dark. Ask by name in text form as `world/atmosphere.gd` does; the suite `browser` guards this.
- `actors/coat.gdshader` and `actors/animal_body.gd` serve every animal. New options must change nothing for others by default.
  Paint with `zones=` in the coat table first.
- One shape serves several species (see the coat table). After changing a shape, draw all its users: paint zones are places on the body.
- One line per shape in `SHAPES`, never reordered. New shapes under about 0.7 MB. Bones keep their names. After merging, check no shape or coat got lost.
- A new `.glb`, picture or sound needs `$G --headless --path . --import`, and its `.import` file belongs in the commit.
- Animals must not stand still for ever, stutter on slopes, or have loose or overlapping faces (black flicker).
- Do not put personal data, keys or passwords in the repository: it is public.

## Working with several agents
At most 5 at once, only those the job needs. Roles: [docs/TEAM.md](docs/TEAM.md), instructions: [docs/tasks/](docs/tasks/README.md).
Each works in its own copy or branch; one brings the results together, rebuilds, tests and publishes.
Before you begin, `git fetch` and look at the last commits: another assistant may have worked here.
