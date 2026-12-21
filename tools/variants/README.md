# Variant sets (#231)

Blue's animation set, written as short key lists and built into stick clips.

- `variant_kit.gd`: turns a key list into an `SFStickClip` (blue's proportions, limbs, both hands on the spear, spacing of the drawings, effects, markers). The key format is described at the top of the file.
- `blue_*.gd`: the key lists, one file per set.
- `make_variants.gd`: writes the clips to `animations/variants/blue/` and prints what looks wrong (spear under the ground, a hand off the shaft).

```bash
godot --headless --path . --script res://tools/variants/make_variants.gd              # everything
godot --headless --path . --script res://tools/variants/make_variants.gd -- skill1_03 # clips with this in the name
```
