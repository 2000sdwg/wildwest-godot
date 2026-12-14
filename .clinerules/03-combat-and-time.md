# Tactical Combat, Ammo Queue & Slow-Mo Rules

- Tactical reload overlay (enlarged revolver cylinder / Winchester tube) runs in **100% real time** (NEVER pause the scene tree during reload).
- Revolver cylinder tracks exact per-chamber ammo slots (`Array[int]` / enum `AmmoType`: `STANDARD`, `AP`, `INCENDIARY`) with explicit next-to-fire index so the player can plan shot order; Winchester tracks a FIFO/LIFO tube queue visibly.
- Reload supports both fast sequential key press (`R`) and manual slot clicking + left-side ammo selector (hide selector if the player has 0 special rounds).
- Slow-Mo uses `Engine.time_scale` carefully:
  - Always restore `Engine.time_scale = 1.0` on player death, scene transition (`travel_to_scene`), pause, and `advance_day`.
  - Compensate hero movement/aim speed slightly during slow-mo so the player acts marginally faster than the slowed world.
  - UI animations, reload overlay input, and cooldown timers that must stay responsive use unscaled delta (`delta / maxf(Engine.time_scale, 0.05)` or `PROCESS_MODE_ALWAYS` only where intended).
- Camera offset in `player.gd` MUST calculate mouse vector from viewport center (`get_viewport().get_mouse_position() - vp_size * 0.5`) divided by `_camera.zoom` to prevent aim-camera feedback jitter, combining `_aim_cam_offset + _shake_offset` once per frame.