# Gully Royale

An offline-first desi mobile battle royale set in an Indian colony, built with **Godot 4** and **FastAPI** (deployed on free tiers).

## Project Structure

```text
.
├── game/                   # Godot 4 project (GDScript, 2D top-down)
│   ├── assets/             # Fonts, themes, icons, sprites, audio
│   ├── data/               # JSON / Resource definitions for weapons, bots, missions
│   ├── scenes/             # Godot scenes (.tscn)
│   └── scripts/            # Modular GDScript files (one responsibility per script)
├── backend/                # FastAPI + Turso (libSQL) serverless backend (added in Step 7)
├── .env.example            # Environment variable template (copy to .env, never commit secrets)
└── .gitignore              # Git ignore rules for Godot 4 and Python
```

## How to Run (Step 1: Desktop)

1. Open **Godot 4** (4.2 or newer recommended).
2. Click **Import** and select `game/project.godot`.
3. Press **F5** (or click the **Run Project** play button in the top-right).
4. Verify the **Main Menu** opens with **Play**, **Daily Rewards**, **Profile**, and **Settings** buttons.
5. Click **Play** to load the empty map scene (`res://scenes/map.tscn`).

## Fonts Note

The UI theme (`game/assets/theme/gully_theme.tres`) uses a Godot `SystemFont` configured to prefer rounded system fonts (`Fredoka`, `Nunito`, `Quicksand`, `Varela Round`, `Arial Rounded MT Bold`, `Comic Sans MS`). Before exporting for Web/Android in later steps, drop a free SIL OFL rounded `.ttf` font (such as Fredoka or Nunito) into `game/assets/fonts/` and assign it in `gully_theme.tres` so typography stays identical across all devices.
