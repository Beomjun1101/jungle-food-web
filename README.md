# Jungle Food Web

You are an ocelot in the Amazon. Eat, and do not be eaten. Around you lives a complete food web:
80 feeding groups that hold 391 real species, in an endless forest that never repeats.

## Open the game on a Mac

1. Unzip `JungleFoodWeb.zip` and move **Jungle Food Web** to your Applications folder.
2. Open it. macOS will say it cannot check the app. Click **Done**. (Apple charges money for that check, so this free game does not have it.)
3. Open **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**. You do this only once.

It needs macOS 11 or newer, on an Apple Silicon or Intel Mac.
If it runs slowly: press Esc and set Picture to Low, or turn Mist off.

## Keys

| Key | What it does |
|---|---|
| W A S D and mouse | Walk and look |
| Shift | Run (makes you tired and hungry) |
| C | Stalk: slow, low and hard to notice |
| Click | Pounce |
| E | Eat remains, or small food near you |
| Tab | The food web around you |
| G | Field guide: the species you have met |
| Esc | Pause and settings |

## Open the project in Godot

Use Godot 4.8 or newer. Import `project.godot`, then press F5.

## For developers

- `sim/` holds the rules of nature and knows nothing about pictures. `world/`, `actors/` and `ui/` show it.
- `data/*.json`, `assets/animals`, `assets/sounds` and `icon.png` are made by the scripts in `tools/`.
- `tests/all.sh <path to godot>` runs every test.
