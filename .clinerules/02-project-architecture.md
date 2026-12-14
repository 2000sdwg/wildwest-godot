# WildWest_Godot Architecture & Contracts

- Root project folder: the folder that contains `project.godot` (in the original Windows workspace `Z:\games\WildWest_Godot\game\`; in this repository it is the repo root).
- Collision Layers:
  - Layer 1 (1): High walls (`StaticBody2D`).
  - Layer 2 (2): Low destructible covers & unlockable props.
  - Layer 3 (4): Shootable props (bottles, oil lamps).
  - Layer 4 (8): Player.
  - Layer 5 (16): Bandits.
  - Layer 6 (32): Peaceful NPCs (`SaloonNpc`, `SupplyBroker`, `Gunsmith`).
- Collision Masks:
  - All `CharacterBody2D` actors (`Player`, `Bandit`, `SaloonNpc`, `SupplyBroker`): `collision_mask = 59`, circle radius `14.0`, AI actors use `_compute_separation_push()` to avoid doorway deadlocks.
  - `Bullet`: `collision_mask = 29` (never hits Layer 32 peaceful NPCs).
- Core Groups: `player`, `bandits`, `saloon_npcs`, `supply_broker`, `interactables`, `blood_puddles`, `shootable_props`, `low_cover`, `nav_obstacles`, `ui_overlay`, `vfx`.
- `Global.gd` owns economy (`atmosphere`, `alcohol_stocks`, `hired_couriers`), quest registry (`QuestBranch.MAIN/SUPPLY/BOUNTY`), modal lock (`Global.ui_modal_open`), mop state, and scene travel.
- When editing `.tscn` files manually, keep `load_steps` equal to `ext_resource_count + sub_resource_count + 1`, and set `mouse_filter = 2` (IGNORE) on any decorative `ColorRect` inside world scenes.