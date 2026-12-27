# Crazy Leg

A 32-bit pixel-art (GBA / Sega Saturn style) top-down arcade action game built with **Godot 4**.

Mom called from the grocery store and told you to clean the house before she gets home! Play as **Crazy Leg** — a wacky kid with one oversized coiled spring-loaded leg — and kick **every table, CRT TV, bouncy ball, toy, and wandering pet** straight out through the house's windows before Mom's minivan pulls into the driveway.

- **Cartoon Slapstick Physics**: Quick tap-kicks punt balls and toys across the room; **hold to coil Crazy Leg's spring** for glowing mega-kicks that launch heavy dining tables like bowling balls into lighter clutter and shatter intact window panes!
- **Safe Parachuting Pets**: Kick the tabby cat, hamster ball, corgi pup, or floppy bunny out any window and they'll cheerfully pop a striped safety parachute and trot around the front lawn (`SAFE! +Bonus`).
- **3 Escalating Stages**:
  1. **The Living Room Blitz** — 1 room, 4 windows (including a wide bay window), 12 objects, 65s
  2. **Playroom & Kitchen Chaos** — 2 rooms, 6 windows, 20 objects, 85s
  3. **Full House Mega-Clean!** — 4 rooms, 9 windows, 30 objects, 110s
- **Mom Road Tracker**: Watch Mom's red minivan cruise from the grocery store toward your house along the top HUD, with urgency banners, faster music tempo, and countdown ticks in the final 10 seconds!
- **Ranks & Saved Bests**: Earn `S`, `A`, `B`, or `C` ranks with combos, window-smash bonuses, and time bonuses saved locally to `user://crazy_leg_save.cfg`.

## Controls

| Action | Keys / Mouse |
| :--- | :--- |
| Move | `WASD` or Arrow keys |
| Aim | Movement direction or Mouse cursor |
| Quick Punt | Tap `Space`, `J`, `Z`, or Left Click |
| Charged Spring Mega-Kick | Hold & release `Space`, `J`, `Z`, or Left Click |
| Hop-Dash | `Shift`, `K`, `X`, or Right Click |
| Pause / Resume | `P` or `Esc` |
| Restart Stage | `R` |

## Playing in Godot 4

1. Open **Godot 4.4+** (uses GL Compatibility; compatible with Godot 4.3–4.8).
2. Import this folder (`project.godot`).
3. Press **F5** (or **Play**) to launch `scenes/main.tscn`.

## Project Structure

```text
├── project.godot
├── icon.png
├── tools/
│   └── generate_assets.py        # Procedural 32-bit sprites & retro PCM WAV audio generator
├── assets/
│   ├── sprites/
│   │   ├── player/               # Crazy Leg 4x4 spritesheet & comic kick burst FX
│   │   ├── objects/              # Furniture, balls, toys, animated pets & parachute
│   │   ├── environment/          # Floors, grass, driveway, walls, intact/cracked/broken windows
│   │   └── ui/                   # Title logo, Mom portraits, minivan, HUD icons
│   └── audio/                    # Retro SFX + seamless looping funk-arcade BGM
├── scenes/
│   ├── main.tscn
│   ├── game/house_level.tscn
│   ├── entities/                 # player, kickable_object, house_window
│   └── ui/                       # title_screen, hud, result_overlay
├── scripts/
│   ├── main.gd
│   ├── autoload/                 # game_state.gd, audio_manager.gd
│   ├── levels/level_data.gd      # 15 object specs + 3 multi-room stage layouts
│   ├── entities/                 # player.gd, kickable_object.gd, house_window.gd
│   ├── fx/                       # floating_text, glass_shard, kick_burst, dust_puff
│   ├── game/house_level.gd
│   └── ui/                       # title_screen.gd, hud.gd, result_overlay.gd
└── tests/
    └── test_smoke.gd             # Headless Godot 4 automated smoke test suite
```

## Regenerating Assets

All pixel-art PNGs and WAV audio files are procedurally generated using Python 3 and Pillow (`PIL`):

```bash
python3 tools/generate_assets.py
```

## Running Automated Smoke Tests

With a Godot 4 executable installed (e.g. `godot4`):

```bash
godot4 --headless --path . --import
godot4 --headless --path . --script res://tests/test_smoke.gd
```

The smoke suite verifies:
- Title screen and main scene loading
- Mathematical alignment of walls vs. window openings and valid room bounds across all 3 stages
- Tap kicks launching balls and charged spring-kicks shattering intact windows with heavy furniture
- Pet parachute deployment and safe lawn landings
- Stage Clear victory overlay and Mom Caught You timeout overlay flows
