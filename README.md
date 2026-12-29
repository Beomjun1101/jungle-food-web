# Jungle Food Web

Begin small in the Amazon. Eat, do not be eaten, and rise. Around you lives a complete food web:
86 feeding groups that hold 411 real species, each with its own model, in an endless forest that never repeats.


**Play in the browser: https://beomjun1101.github.io/jungle-food-web/** (computer with keyboard and mouse; loads about 70 MB
the first time; after that only what changed).
The browser version has simpler light and lighter models. The app for Mac, Windows or Linux looks better.

## Rising in status

1. You do not choose your birth: you begin as a young poison dart frog or red-bellied piranha, by chance.
2. Eat to grow. Different foods help more than the same food again and again.
3. Press **J** to see your growth and upcoming quests. In ranks 1 to 3, three quests open when you reach adulthood.
4. Finish them and rise. Chance gives you one of the animals in the next rank. The table below lists all ten.
5. In rank 4, survive seven days as an adult and complete your hunting goal to become a legend.
   A jaguar hunts five different species. A puma or black caiman makes three kills with its own Q attack.
   After death you start again in rank 1.

Every animal has the same keys: **Click** attacks, **Space** jumps, **Q** is its one skill.

| Rank | Animal | Click | Space | Q skill | Sense |
|---|---|---|---|---|---|
| 1 | Poison dart frog | Tongue | Leap | Poison burst | Quick eyes |
| 1 | Red-bellied piranha | Shear bite | Dart | Frenzy | Blood in the water |
| 2 | Tapeti | Kick | Leap | Zigzag | Great ears |
| 2 | Red-rumped agouti | Bite a hunter | Leap | Sniff out fallen fruit | Alert ears |
| 3 | Ocelot | Claw and bite | Jump | Pounce | Night eyes |
| 3 | Spectacled caiman | Lunge | Push off | Death roll | Feeling ripples |
| 3 | Giant otter | Snap | Push off | River rush through a shoal | Feeling ripples |
| 4 | Jaguar | Skull bite | Jump | Roar | Scent trails |
| 4 | Puma | Claw and bite | Jump | Ambush leap from land | Scent on the wind |
| 4 | Black caiman | Lunge | Push off | Shore ambush from water | Feeling ripples |

As an agouti, follow the fruit marks for 12 seconds and tap **E** beside a fruit.
As an otter, swim toward a school of small fish and press **Q** to catch and swallow one.
As a puma, creep with **C** before leaping. As a black caiman, wait in the water for prey to approach the bank.
Hold **E** over a kill to feed.

## A forest that keeps itself

- **Bodies stay.** What is killed lies there. Hold E over it: the ring around the E fills, and you have eaten. What you
  leave feeds vultures, flies, beetles, ants and fungi, until only bones are left and the soil is richer.
- **The river flows** and carries leaves, foam, bodies and swimmers. It has its own web: algae, plankton, prawns, mud and
  the microbes that clean the water, up to river dolphins, manatees and black caimans.
- **The water rises and falls.** The seasons move it by 84 cm, and rain adds up to 24 cm more. The low forest goes under
  in the wet season; in the dry season creeks shrink, fish crowd together, and a fish that stays too long dries out.
- **Day and night** last ten minutes each. Animals wake, hunt and sleep at their real hours.
- **Weather** comes by chance: clear 60 % of the time, light rain 20 %, wind 10 %, heavy rain 2.5 %, and overcast, mist or
  storm 7.5 %. Four seasons shift these odds, and a thin mist rises after rain.
- **Dangers** besides hunters: strong currents, electric eels, stingrays, hidden vipers, peccary herds, falling branches.

The first minutes of a new animal teach it by doing. X skips the lessons; **Settings > Show the first lessons again** repeats them.

## Your saved life

Your life is saved every half minute, when you pause and when you close the game: animal, growth, quests, wounds, hunger,
place, hour, weather and the forest around you. Lives saved by older versions still open. A damaged file never stops the
game: the copy before it is used. In a browser the life belongs to that browser on that computer.

## Open the game on a Mac

1. Unzip `JungleFoodWeb.zip` and move **Jungle Food Web** to your Applications folder.
2. Open it. macOS will say it cannot check the app. Click **Done**. (Apple charges money for that check, so this free game does not have it.)
3. Open **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**. You do this only once.

It needs macOS 11 or newer, on an Apple Silicon or Intel Mac.
The first start checks how fast your computer is (up to about half a minute) and chooses the best picture for it.
You can change it later: press Esc and choose Picture or **Check speed again**.

## Open the game on Windows or Linux

These files are not signed either, so Windows warns you the first time.

- Windows 10 or 11, 64 bit: open `JungleFoodWeb.exe`. If a blue window says that Windows protected your PC, click **More info**, then **Run anyway**.
- Linux, 64 bit: `chmod +x JungleFoodWeb.x86_64`, then `./JungleFoodWeb.x86_64`.

Every change on `main` is built for all three systems, and each build is started on a real computer of that system: see **Actions** on GitHub.

## Keys

| Key | What it does |
|---|---|
| W A S D and mouse | Walk and look |
| Shift | Run (makes you tired and hungry) |
| C | Stalk: slow, low and hard to notice |
| Click | Attack |
| Space | Jump |
| Q | Your skill |
| Hold E | Eat from a dead body |
| E | Drink, or find small food |
| J | Status and quests |
| Tab | The food web around you |
| G | Field guide: all 411 species, and which you have met |
| F | Lines round everything you can eat, on or off |
| M | Small map, on or off |
| X | Skip the lessons of the first minutes |
| Esc | Pause and settings |

**Eng / Kor** in the corner of the start screen, the pause screen and the settings changes the language at once.

## Open the project in Godot

Use Godot 4.8 or newer. Import `project.godot`, then press F5.

What changed and how it was tested: [docs/REPORT.md](docs/REPORT.md)

## For developers

Working on it with an AI assistant: [AGENTS.md](AGENTS.md), [state of the work](docs/STATUS.md), [한국어 안내](docs/GPT로-이어서-작업하기.md). `bash tools/dev/setup.sh` installs everything on Linux.

- `sim/` holds the rules of nature and knows nothing about pictures. `world/`, `actors/` and `ui/` show it.
- `data/*.json`, `assets/animals`, `assets/sounds` and `icon.png` are made by the scripts in `tools/`.
- `sim/roles.gd` holds the ten playable animals and their quests. `sim/progress.gd` handles rising.
- `tools/korean/*.txt` holds the Korean words; `tools/build_korean.py` makes `data/ko.json` from them, and
  `ui/say.gd` puts them on the screen.
- `tests/climb.gd` lets a simple robot live as one animal and says how fast it grows and what hurts it.
- `tests/all.sh <path to godot>` runs every test (about 10 minutes) and ends with ALL GOOD.
  `<godot> --headless --path . -s tests/run_tests.gd -- hits saves` runs only the named suites.
- `tools/measure.gd` measures the cost of a picture at one fixed place: `-- q=0|1|2 role= hour= "sky=heavy rain"`.
- `tools/day.gd`, `tools/look.gd`, `tools/moves.gd` and `tools/web_shot.gd` make the pictures used to check the game.

### Builds

- Browser: `tools/web/build.sh <path to godot>` makes `build/web`. Put that folder on any web host; it needs no special
  headers. The game is cut into
  pieces named after their content, so a returning player only downloads the pieces that changed.
- Mac: `<godot> --headless --path . --export-release macOS build/JungleFoodWeb.zip`
- Windows: `<godot> --headless --path . --export-release Windows build/windows/JungleFoodWeb.exe`
- Linux: `<godot> --headless --path . --export-release Linux build/linux/JungleFoodWeb.x86_64`
- Any build tests itself: `<game> -- --self-check=<folder>` plays for a moment and writes pictures and `report.txt` there.
