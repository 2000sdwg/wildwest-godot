# UI, Modals & Art Pipeline Rules

- All modal windows in `SaloonUiOverlay` must toggle `Global.set_modal_open(true/false)` cleanly and allow `Esc` to close safely.
- Every successful `[E]` or hotkey (`[J]`, `[I]`, reload slot click) interaction MUST call `get_viewport().set_input_as_handled()` to prevent double triggers or accidental gunfire.
- Use `Global.PAL` for all procedural `_draw()` visuals until replaced by pixel-art PNG sprites.
- Pixel-art PNG assets must use `CanvasItem.TEXTURE_FILTER_NEAREST` (crisp pixels, no blur) and stay aligned to the warm frontier palette (ochre grass, weathered crimson/pale wood, turquoise sky/dusk contrast).
- Keep gameplay logic scripts decoupled from visuals so `_draw()` placeholders can be swapped for `Sprite2D` / `AnimatedSprite2D` / `TileMapLayer` without rewriting combat, economy, or quest code.