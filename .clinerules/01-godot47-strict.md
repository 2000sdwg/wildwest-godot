# Godot 4.7.2 & Strict GDScript 2.0 Rules

- Always use full static typing for all variables, parameters, and return types (including `-> void`).
- Forbidden Godot 3 syntax: `yield`, `emit_signal()`, string `connect()`, `TileMap`, `File`, `Directory`, `export var`, `onready var`, `KinematicBody2D`, `move_and_slide(velocity)`, `&&`, `||`, `!`.
- In Godot 4.7, NEVER call `Color.html()` inside `const`. Use `Color(r, g, b, a)` literals in `const`, or read `Global.PAL` inside methods.
- NEVER use `get_parent()` or `get_node("../...")`. Communicate via signals, `@export`, groups, or `get_tree().current_scene`.
- When reading node references from Arrays, Dictionaries, or groups, ALWAYS fetch into `var raw: Variant = ...`, check `is_instance_valid(raw)`, and only then cast (`as Bandit`, `as SaloonNpc`, etc.).
- Avoid shadowing built-in CanvasItem/Node2D properties (`material`, `scale`, `position`, `rotation`) in local parameters/variables, and avoid integer division warnings (`floori(float(a) / float(b))`).
- Use `set_deferred()` for collision layer/mask changes during physics/damage callbacks and `call_deferred("add_child", ...)` when spawning nodes.
- Script layout order: `class_name` -> `extends` -> `signals` -> `enums` -> `constants` -> `@export var` -> `var` -> `@onready var` -> `_ready` -> `_process`/`_physics_process` -> public methods -> private methods.
- NEVER read files in `old_js_reference/` unless explicitly asked.
- After edits, validate with headless Godot (`--headless --path . --import` and scene run) and confirm 0 errors / 0 warnings. Example binaries: `godot` (if in PATH), `Z:\SteamLibrary\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe` on the original Windows machine, `/Applications/Godot.app/Contents/MacOS/Godot` on macOS.