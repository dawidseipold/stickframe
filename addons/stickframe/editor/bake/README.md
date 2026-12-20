# bake

Sprite baking, sheet packing, game animation export (docs/RENDERING.md §5, #25).

- `sf_sprite_baker.gd` (SFSpriteBaker): plays a clip tick by tick on the character, renders both facings through `SFPixelView` + `SFFxView`, joins unchanged ticks into frames (holds = durations), crops and packs the sheet and fills an `SFGameAnimation` (frames per facing, ticks, pivots, weapon points, events, variables, loop, root motion). `SFSpriteBaker.save()` writes the PNG and the `.tres` with fixed ids, so a re-bake is byte-identical.
- The settings are `SFBakeProfile` (`core/data/`), kept on the character.
- `sf_bake_workspace.gd` (SFBakeWorkspace): the Bake workspace (#196): pick clips, edit the character's bake profile, bake several clips, preview the result.
- Also started from the Pose workspace's Bake button or `tools/bake/bake.gd` (headless, needs a renderer).

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
