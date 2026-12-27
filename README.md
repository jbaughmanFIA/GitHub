# Crazy Leg 64

A **high-res, rounded Super Mario 64–style 3D** action-arcade game built with **Godot 4**, featuring a custom **`AccelerationEngine`**, 3D physics interpolation, 4× MSAA, doubled timers, and secret Easter eggs.

Mom called from Grandma's house and told you to clean the house before she gets home! Play as **Crazy Leg** — a plump, goofy kid with a domed backwards red cap, oversized rounded white gloves, and one glowing spring-loaded giant sneaker — and kick **every table, CRT TV, bouncy ball, toy, and wandering pet** straight out through the house's windows before Mom's minivan pulls into the driveway.

## Visual & Smoothness Upgrades
- **Rounded Super Mario 64 3D Style**: Rendered at native **`1280×720`** (`canvas_items`, **4× MSAA** + FXAA), smooth `256×256` painted textures (`512×384` rug), high-segment curved primitives (`24×14` spheres, capsules, beveled rounded slabs), cached materials, ACES tonemapping, and dual warm-sun + cool-sky-fill lighting with fast single-pass orthogonal shadows.
- **Custom `AccelerationEngine` & Silky Motion**:
  - Smooth ramp-up acceleration & deceleration (zero binary snaps)
  - Sprint momentum build-up feeding directly into **kick power** (`get_kick_momentum_mult()`)
  - Curved turning traction, sharp 180° **Mario 64 skid reversals** with dust puffs, and dynamic forward lean + corner banking
  - Godot 4.4 **3D physics interpolation**, frame-rate-independent exponential camera smoothing (`exp_damp_vec3`), and VSync enabled
- **Doubled Stage Timers**:
  1. **The Living Room Blitz** — 1 room, 4 windows (wide bay window), 13 objects, **`2:10` (`130s`)**
  2. **Playroom & Kitchen Chaos** — 2 rooms, 6 windows, 22 objects, **`2:50` (`170s`)**
  3. **Full House Mega-Clean!** — 4 rooms, 9 windows, 34 objects, **`3:40` (`220s`)**
- **Grandma's House Departure Tracker**: Mom's red minivan starts parked outside **Grandma's Cottage** for the first `35s`, with a mini **McDonald's** pit-stop marker along the road home!

## Easter Eggs (`5 / 5`)
1. **Portable Cordless Phone — Ask Mom for McDonald's!**: Walk up to the blinking 90s cordless phone stand and press **`E`** (or **`F`**) *before* Mom leaves Grandma's house (first `35s`):
   - **Mom says YES (55%)**: adds **`+1:00` (`+60s`)** to the timer and `+250` bonus!
   - **Mom says NO (45%)**: *"WE HAVE FOOD AT HOME!"* — deducts **`-0:30` (`-30s`)** and Mom leaves Grandma's immediately!
   - **Too late (after `35s`)**: busy tone!
2. **Cat-Butt Kitten Shoot**: Kick the tabby cat and a pint-sized **Secret Kitten** shoots out of its behind in the opposite direction (up to 3 per cat)! Bonus kittens don't block stage completion, and kicking them out a window pops a tiny 3D safety parachute for **`+BONUS KITTEN`**.
3. **CRT TV Channel Surf & Golden 64-Bit Cart**: Kick the TV to cycle 4 retro 3D channels (`CH 01`, color bars, `REC MOM-CAM!`, `64! BLAST`), and land a **charged mega-kick** to pop a spinning **Golden 64-Bit Cartridge** (`+500`)!
4. **Boomshakalaka Basketball Shot**: Punt the basketball through a window from long range (`>= 4.5m`) or off a wall bank shot for **`+300`**!
5. **Porcelain Vase & Golden Egg Room-Clear**: Kick the royal porcelain vase **off its sofa stand** first, then kick it **against a house wall** to shatter it! There is a random **55% chance** a gleaming **Golden Egg** pops out — kick the egg to blast **every remaining object in that room** out through the windows (`+500` bonus)!

## Controls

### Mouse-Only (Zero Keyboard Required)
Toggle movement style anytime via **Mouse Mode** on the Title Screen or the top-right HUD button:

| Action | Right-Click Move (Default) | Follow Cursor Mode |
| :--- | :--- | :--- |
| Move | **Right-Click** (waypoint) or **Hold Right-Click** | Move cursor (`> 0.95m` away) |
| Aim | Mouse cursor | Mouse cursor |
| Quick Punt | **Left-Click** | **Left-Click** |
| Charged Spring Mega-Kick | **Hold & Release Left-Click** | **Hold & Release Left-Click** |
| Hop-Dash | **Double Right-Click** or **Middle-Click** | **Right-Click** or **Middle-Click** |
| Call Mom (Portable Phone) | **Left-Click the phone** or HUD **`CALL MOM!`** button | **Left-Click the phone** or HUD **`CALL MOM!`** button |
| Pause / Retry | HUD **`Pause`** / **`Retry`** buttons | HUD **`Pause`** / **`Retry`** buttons |

### Optional Controller / Gamepad (Xbox, PlayStation, Switch Pro)

| Action | Button / Stick |
| :--- | :--- |
| Move | Left Stick or D-Pad (analog speed) |
| Aim (optional twin-stick) | Right Stick |
| Quick Punt / Charged Mega-Kick | `A` / `Cross`, `RB` / `R1`, or `RT` / `R2` |
| Hop-Dash | `B` / `Circle`, `LB` / `L1`, or `LT` / `L2` |
| Call Mom (Portable Phone) | `X` / `Square` or `Y` / `Triangle` |
| Pause / Restart | `Start` / `Back` (Select) |

### Keyboard Fallback

| Action | Keys |
| :--- | :--- |
| Move | `WASD` or Arrow keys |
| Kick / Charge | `Space`, `J`, or `Z` |
| Hop-Dash | `Shift`, `K`, or `X` |
| Call Mom | `E` or `F` |
| Pause / Restart | `P` / `Esc` and `R` |

## Playing in Godot 4

1. Open **Godot 4.4+** (GL Compatibility; compatible with 4.3–4.8).
2. Import this folder (`project.godot`).
3. Press **F5** (or **Play**) to launch `scenes/main.tscn`.

## Regenerating Assets & Running Tests

```bash
python3 tools/generate_assets.py
godot4 --headless --path . --import
godot4 --headless --path . --script res://tests/test_smoke.gd
```
