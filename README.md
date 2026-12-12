# Sunnybrook Trade-Up! (Godot 4.7 + Blender 5.2)

A stylized 3D **Trade-Up** adventure set inside **Sunnybrook Elementary**, crafted for 5th graders and older with high visual fidelity, warm golden-morning PBR lighting, and strategic trading across the entire school community.

Start the morning with a single glossy **Red Paperclip** (`3 pts`) and trade with **14 unique characters** across **Students, Teachers, Administrators, and School Staff** to climb all the way to Principal Vance's legendary **1985 Golden Owl Trophy** (`250 pts`)!

---

## How to Play

### Launch Directly in Godot 4.7
From Terminal:
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/david/Documents/TradeUpGame/godot_project
```
Or open `/Users/david/Documents/TradeUpGame/godot_project/project.godot` in the **Godot 4.7** Editor and press **Play (Cmd + B / F5)**.

### Controls
- **WASD**: Walk around the school
- **Arrow Keys (`←` `→` `↑` `↓`)** or **Right-Click + Drag**: Orbit and tilt camera viewing angle
- **Mouse Wheel**: Zoom camera in / out
- **Shift**: Sprint
- **E / Space**: Trade with a nearby person OR pick up a gleaming collectible object
- **Tab / J**: Open the **Trade-Up Journal, Live School Trade Feed & Directory**
- **Esc**: Step back from a trade

---

## Living School Features
1. **Pickable World Collectibles**: 10 gleaming 3D items (with glowing rarity halos, sparkle particles, and pickup chimes) are hidden on desks, lunch tables, benches, and counters throughout Sunnybrook Elementary to jump-start your trades.
2. **Autonomous Roaming & NPC-to-NPC Trading**: All 14 students, teachers, administrators, and staff members stroll naturally through the hallways and rooms using an obstacle-free waypoint graph (`SchoolNav`), pause politely when you approach, and periodically walk up to one another to negotiate real inventory swaps with 3D trade bubbles and celebratory sparkle bursts (logged in the live **School Buzz** ticker and `[Tab]` Journal). Principal Vance's 1985 Golden Trophy stays safely protected for the player's grand challenge.

---

## Trading Strategy (For 5th Graders & Older!)
1. **Category Multipliers (`1.55×`)**: Every character loves two specific item categories (such as *Art*, *Snacks*, *Gadgets*, *Collectibles*, *Sports*, *Books*, *School Spirit*, *Stationery*, or *Prestige*) and values items in those categories at **1.55×** their base points—while valuing their disliked category at **0.7×**.
2. **Secret Wishlists (`2.1×`)**: Every character has one specific dream item they value at **2.1×**! Click **Ask for Tip** during any trade to uncover school rumors and log them in your Journal (`Tab`).
3. **Strategic Haggling (`+20%`)**: Once per trade, pick one of three persuasion pitches (*Highlight Rarity*, *Appeal to Interest*, or *Friendly Charm*). Matching the character's personality boosts your offer value by **+20%**!
4. **Bundle Trades**: Click multiple items in your backpack or their collection to propose 2-for-1 or 1-for-2 bundle swaps. Every NPC keeps the items you trade them!

---

## School Locations & Traders (14 Characters)

| Group | Characters | Locations |
|---|---|---|
| **Students (5)** | Leo, Maya, Toby, Chloe, Sam | Classroom 101, Cafeteria, Sunny Courtyard, Library Nook |
| **Teachers (3)** | Ms. Maple, Mr. Finch, Coach Rivera | Classroom 101, Library Nook, Sunny Courtyard |
| **Administrators (3)** | Principal Vance, VP Grant, Ms. Evelyn | Principal's Office, Main Hallway, Front Reception |
| **Other Staff (3)** | Chef Rosa, Gus (Custodian), Nurse Penny | Cafeteria, Custodian's Corner, Main Hallway |

---

## Project Structure & Blender 5.2 Pipeline

All 68 3D models (`.glb` + editable `.blend` source files) and 30 procedural PBR textures (albedo, roughness, and normal maps) were generated via modular Blender 5.2 Python scripts:

- `blender_scripts/generate_textures.py` — Generates 1024px PBR texture sets (terrazzo tiles, honey-oak planks, checkerboard cafeteria linoleum, woven carpet, wainscoted school walls, brick masonry, sandstone pavers, chalkboard art, corkboard flyers, and 4 illustrated school posters).
- `blender_scripts/build_characters.py` — Builds the Player + 14 stylized articulated NPCs (`godot_project/assets/models/characters/*.glb`).
- `blender_scripts/build_items.py` — Builds all 30 collectible 3D trade items (`godot_project/assets/models/items/*.glb`).
- `blender_scripts/build_school_props.py` — Builds 23 beveled school furniture & courtyard props (`godot_project/assets/models/props/*.glb`).
- `assets/blend/` — Saved editable `.blend` source files for key models.
- `godot_project/` — Complete Godot 4.7 Forward+ project (MSAA 4x, SSAO, ACES Filmic tonemapping, glow, procedural sound effects, live 3D rotating item turntables).

### Regenerating Assets in Blender
```bash
/Applications/Blender.app/Contents/MacOS/Blender --factory-startup --background --python blender_scripts/generate_textures.py
/Applications/Blender.app/Contents/MacOS/Blender --factory-startup --background --python blender_scripts/build_characters.py
/Applications/Blender.app/Contents/MacOS/Blender --factory-startup --background --python blender_scripts/build_items.py
/Applications/Blender.app/Contents/MacOS/Blender --factory-startup --background --python blender_scripts/build_school_props.py
```

---

## Roadmap: Online Multiplayer
All inventories, world pickups (`GameState.add_picked_up_item`), player trades (`GameState.execute_trade`), and autonomous NPC trades (`GameState.record_npc_trade`) are centralized in `GameState` to make transitioning to **Godot 4 Online Multiplayer** straightforward:
- Host an authoritative school server via `ENetMultiplayerPeer` or `WebSocketMultiplayerPeer`
- Sync player & roaming NPC transforms via `MultiplayerSynchronizer`
- Route pickups, player-to-NPC trades, and **player-to-player live trades** through `@rpc("any_peer")` validated on the host `GameState`
