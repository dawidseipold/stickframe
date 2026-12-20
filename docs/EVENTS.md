# Gameplay events

Animations in Stickframe are not only pictures: their timeline carries **gameplay**. A move's phases (startup, active, recovery), cancel windows, sounds, effects and any custom markers are placed on the same timeline as the keys, so timing changes move the gameplay with them.

**The game owns the gameplay** (Dawid, 2026-12-19, #123): damage, hitstun, knockback, launches, hitboxes and hurtboxes live in the game's data (`MoveData` / `HitboxData`), and the game's logic decides which animation plays when (hits, damage reactions are their own animations). Stickframe says *when* things happen inside an animation; the game reads those markers.

## 1. What an event is
An event is a marker (one tick) or a range (from–to) on an **event track** of an animation.

| Field | Notes |
|---|---|
| `type` | Built-in type or a user-defined one (§3). |
| anchor | Bound to a **key** (moves when the key moves) or to an absolute frame. Default: bound to the nearest key. |
| `offset` | Ticks after the anchor key. |
| `payload` | Typed parameters of the event type. |
| `bone` (optional) | Bone or item point the event follows (FX at the weapon tip, a projectile's spawn point). |

Ranges show on the timeline as coloured bars (startup / active / recovery like a fighting-game frame data view).

In code (`core/events/`): an `SFAnimation` holds `event_lanes` (`SFEventTrack`), each with `SFEvent`s. An event's `start` (and `end` for a range) is an `SFEventAnchor`: a key id plus an offset in ticks, or an absolute frame plus an offset. Keys carry a stable `id`, so events follow their key when it moves or when keys are inserted. `SFEventResolver` (`runtime/`) turns the lanes into tick-timed `SFGameEvent`s for the bake and the live fighter: frame → tick at the clip's authoring rate (rounding the position, so no drift), payload filled with the type's defaults, and every problem (missing key, range ending before it starts, range type without an end) listed in `errors` instead of being dropped silently.

### Editing events (#27)
The **Events** tab of the Pose workspace inspector (`SFEventsPanel`):
- **Add event:** one button per type (built-in and custom, each with its colour dot). The event lands at the playhead, bound to the nearest key with an offset, on the type's default lane (Phases, Cancel windows, Sounds, Effects, Camera, Projectiles; custom types on Custom), made when missing. A range gets an end 4 frames later. The payload starts with the type's defaults.
- **Lanes:** rename, mute (kept but not baked), remove with its events, add an empty lane.
- **Event card** (`SFEventCard`) for the selected event: type and lane, From / to frames and the length, a **Follows key** switch (on = moves with the nearest key; off = fixed on its frame) with the key it follows, one field per parameter (choices as a strip or a list, numbers, text, vectors, resource paths), and folded under *More* the bone and, for ranges, *stays open when cancelled*.
- Problems the bake would report (key deleted, range ending before it starts) are listed under the card.

On the **timeline**, bars take their type's colour; ranges show their main value (`cancel → specials`), markers have their name beside them (a phase marker shows `active`). Click an event to select it (the Events tab opens), drag it to move it, drag either end of a range to resize it. Moved events bind again to the nearest key. Editing code lives in `core/events/SFEventEditing` (frames in, key-bound anchors out), so tools such as the MCP server can use the same calls.

## 2. Built-in event types
Built in code as `SFBuiltinEvents` (positions in facing space, +X = forward; times in ticks; forces in N).

| Type | Payload (examples) | Game meaning |
|---|---|---|
| `cancel_window` (range) | into: normals / specials / jump / any, condition: on hit / on block / always | When the move may be cancelled. |
| `fx` | effect id, anchor bone, seed | Spawns an effect ([FX.md](FX.md)). |
| `smear` (range) | mode: auto / force / off, size, trail size, parts (bone names or `item:<hand>`, empty = all), trail style | Hand control of the motion smears over its ticks ([FX.md §2](FX.md#2-smears-from-motion-automatic)): force them on a motion too slow to smear (a staff twirl), scale them, limit them to parts, or switch them off. Editor and bake only. |
| `impact` | strength (or auto from the motion), preset | Asks the game for an impact: it builds an `SFImpactContext` (`from_event`) and plays the plan of `SFImpactDirector` (#33). |
| `sound` | sound id, volume, pitch range | Audio cue. |
| `camera` | shake / zoom / shot switch | Only in cinematics and skills with a director track ([CAMERA_DIRECTOR.md](CAMERA_DIRECTOR.md)). |
| `phase` | startup / active / recovery / loop start / loop end | Labels used by the game's state machine (charge loops, hang). |
| `projectile` | scene/resource id, spawn bone, velocity | For skills that shoot. |

~~`hitbox`, `hurtbox_override`, `launch`, `status`, `move`~~ were removed (#123; status effects are game mechanics, travel comes from the baked root motion): the game owns them. An old clip that still has such events loads; `SFEventResolver` reports each one and skips it, so delete them from the clip. The game reads `phase` for its startup/active/recovery frame data. Anything the game doesn't know yet is still stored and forwarded by name.

## 3. Custom events, variables and functions
The owner wants to define new mechanics without changing the plugin.

- **Event types are resources** (`SFEventType`): name, colour, icon, typed parameter list (int, float, bool, vector, enum, string, resource), optional range flag. Saved in the project as `.tres` files; for now they are made by hand or in Godot's inspector, the Stickframe UI to make one is still to come (#28).
- **Variables**: an animation (and a character) can declare variables (e.g. `heat_gain: int = 1`, `can_ignite: bool`). Events can read them in payload fields as `$heat_gain`. The game can override them at runtime.
- **Functions**: an event type can name a **handler** method. At runtime `SFEventBus` emits `event_fired(type, payload, fighter)`; the game connects handlers by type name. In the editor preview, a handler can be a small preview script so the effect is visible without the game.
- No code is executed from animation files themselves (safety and determinism): files only name handlers, game code implements them.
- In code: custom types are `SFEventType` resources in `stickframe/event_types/`, loaded with the built-ins by `SFEventTypes` (a custom type can't reuse a built-in name; handler names must be plain method names). `$name` payload values are filled by `SFVariables` when the event fires, from the baked variables (character, then animation) and the fighter's `SFSpritePlayer.variable_overrides`; unknown names stay as written and are warned about. `SFEventBus` calls the game's `handler_object.<handler>(type, payload, fighter)`, besides its signals and per-type callables. The bake refuses a payload that holds a script.

## 4. Firing rules
- Events fire on game **ticks**, deterministic. If the game skips ticks, missed events in between still fire in order (none are lost).
- Hitstop pauses the animation clock; events inside it wait.
- When an animation is cancelled, its open ranges close (`range_end` fires) unless marked `persist`.
- Facing left is the same animation seen from the other side (Dawid, 2026-12-15): events are authored once; positions and directions in payloads are relative to the facing and flipped by the runtime for the left bake.

## 5. Baked vs live
- **Baked sprite animation**: events are copied into the game animation resource with their tick times.
- **Live 3D fighter**: events that follow a bone use the real bone.
Both produce the same events at the same ticks for the same animation.

## 6. Debug view
`SFDebugOverlay` (`runtime/`, #30; runtime only, Dawid 2026-12-19): put over a fighter in the game or over a baked animation in a preview, it shows a frame data bar (startup, active, recovery from the `phase` events, cancel windows under it) with the current tick, the counts, and events as labels for a moment after they fire. `SFFrameData` computes the counts: a `phase` marker starts its phase until the next one; ticks before the first marker are startup; several active phases (multi-hit) are separate segments. Still to come: frame advantage when a target dummy is present (needs the game's hit logic).
