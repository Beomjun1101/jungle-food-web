# Jungle Food Web

Begin small in the Amazon. Eat, do not be eaten, and rise. Around you lives a complete food web:
80 feeding groups that hold 391 real species, in an endless forest that never repeats.


**Play in the browser: https://beomjun1101.github.io/jungle-food-web/** (computer with keyboard and mouse; loads about 45 MB the first time).
The browser version has simpler light and lighter models. The Mac app looks better.

## Rising in status

1. Begin as a young poison dart frog or red-bellied piranha.
2. Eat to grow. Different foods help more than the same food again and again.
3. Fully grown, you get three quests, drawn from your animal's own list.
4. Finish them and choose an animal of the next rank: tapeti, then ocelot or spectacled caiman, then jaguar.
5. If you die, you fall one rank. A jaguar that hunts 5 species and lives 7 days becomes a legend.

**Try any animal** on the start screen lets you practise with all six. It changes nothing in your climb.

| Animal | Skill 1 (click) | Skill 2 | Special sense |
|---|---|---|---|
| Poison dart frog | Leap | Toxic skin (always works) | Quick eyes |
| Red-bellied piranha | Shear bite | Frenzy (Q) | Blood in the water |
| Tapeti | Zigzag burst | Freeze (C, keep still) | Great ears |
| Ocelot | Pounce | Silent stalk (C) | Night eyes |
| Spectacled caiman | Ambush lunge | Death roll (Q) | Feeling ripples |
| Jaguar | Skull bite | Roar (Q) | Scent trails |

## Open the game on a Mac

1. Unzip `JungleFoodWeb.zip` and move **Jungle Food Web** to your Applications folder.
2. Open it. macOS will say it cannot check the app. Click **Done**. (Apple charges money for that check, so this free game does not have it.)
3. Open **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**. You do this only once.

It needs macOS 11 or newer, on an Apple Silicon or Intel Mac.
The first start checks how fast your Mac is (up to about half a minute) and chooses the best picture for it.
You can change it later: press Esc and choose Picture, Mist or **Check speed again**.

## Keys

| Key | What it does |
|---|---|
| W A S D and mouse | Walk and look |
| Shift | Run (makes you tired and hungry) |
| C | Stalk: slow, low and hard to notice |
| Click | Skill 1 |
| Q | Skill 2 |
| E | Eat what is near you, or drink |
| J | Status and quests |
| Tab | The food web around you |
| G | Field guide: the species you have met |
| Esc | Pause and settings |

## Open the project in Godot

Use Godot 4.8 or newer. Import `project.godot`, then press F5.

## For developers

- `sim/` holds the rules of nature and knows nothing about pictures. `world/`, `actors/` and `ui/` show it.
- `data/*.json`, `assets/animals`, `assets/sounds` and `icon.png` are made by the scripts in `tools/`.
- `sim/roles.gd` holds the six playable animals and their quests; `sim/progress.gd` the rules of rising.
- `tests/climb.gd` lets a simple robot live as one animal and says how fast it grows and what hurts it.
- `tests/all.sh <path to godot>` runs every test.
