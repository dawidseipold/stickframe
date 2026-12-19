# weapons

The weapon creator (#10), the **Weapon** tab of the Stickframe main screen. Editor-only.

- `sf_weapon_workspace.gd`: `SFWeaponWorkspace`: drawing, preview column and panel (file, weapon, tools, parts, weight). Library = `core/model/weapons/`. Undo/redo (Ctrl+Z, Ctrl+Shift+Z).
- `sf_weapon_canvas.gd`: `SFWeaponCanvas`: the drawing (weapon seen from the character's right side, X to the tip, Y up). Left = current tool, right = delete, middle = pan, wheel = zoom.
  - Shape: drag a corner, drag an edge to add a corner, drag inside to move the part, Ctrl+click adds a corner at the end of the selected outline (that is how a new part starts).
  - Grip zone (drag along the handle), Grip A (fist centre; claws: wrist), Grip B (second hand), Tip, Edge (drag from end to end), Balance (where the centre of mass should be), Density (paint heavier, Shift = lighter, right click wipes), Stretch (#94: drag along the weapon to mark a zone whose length may change, drag an end to resize, right click deletes).
- Panel: stretch zones (name, shortest/longest), grip rules (limit the wrist, reverse allowed), round parts, brush radius/strength, test swing (`core/physics/sf_weapon_swing.gd`). Preview column: lengths of the stretch zones on the chosen character, saved by "Give to this character".
- `sf_weapon_creator_settings.gd`: `SFWeaponCreatorSettings`: snap size, game pixel, grid, zoom, colours.

Mesh and mass: `core/model/sf_weapon_builder.gd`. Putting weapons in the hands: `core/model/sf_weapon_mount.gd` (used by `SFStickman` for `SFCharacter.right_hand` / `left_hand`).
