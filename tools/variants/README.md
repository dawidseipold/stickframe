# Variant sets (#231, #43)

Blue's animation set and the moves red was missing, written as short key lists and built into stick clips.

- `variant_kit.gd`: turns a key list into an `SFStickClip` (blue's proportions, limbs, both hands on the spear, spacing of the drawings, effects, markers). The key format is described at the top of the file.
- `blue_*.gd`: the key lists, one file per set.
- `red_*.gd`: red's key lists (#43); `figure_red.gd` holds what they share (v44 stance and run, fire on the blade). `make_variants.gd` tells the kit whose body and weapon to use (`Kit.use`) from the first word of the file name and writes to `animations/variants/<character>/`.
- `duel_kit.gd`: for ults; writes blue and his opponent on one clock and gives two clips, `<id>` and `<id>_opponent` (the grey stickman, no weapon). Its building blocks: `swing`/`combo` (blows that send him somewhere), `dashes`, `carry` (to a wall of ice), `drag` (through the ground), `pounce`, `parry` (he attacks first), `erupt`, `crash`, `freeze` (locked in a crystal), `judgement` (the giant strike), `sky` (a bolt from the sky), `ice` (breaks at a given tick).
- `make_variants.gd`: writes the clips to `animations/variants/blue/` and prints what looks wrong (spear under the ground, a hand off the shaft).

```bash
godot --headless --path . --script res://tools/variants/make_variants.gd              # everything
godot --headless --path . --script res://tools/variants/make_variants.gd -- skill1_03 # clips with this in the name
```

Helpers in the kit:

- `guard`, `load_up`, `stab`: common poses at a given place, with any params changed; `mix` puts params on top of a pose.
- `seq`: a clip from phases (`[ticks, {params}, ease, marker]`) that closes itself; used by all the basic moves.
- `run`: running steps as keys.
- `to_left`: the same move facing left (`<id>_lewo`): the figure turned round, not mirrored, so the spear stays in the right hand; effects move to the other side.
- `tempo` in a spec shortens wind-ups and recoveries, strikes keep their length.
- Effects: `to` says where the ice or bolt comes up, `from` where a lance grows, `turn: 180` sends ice to the left.

The sets hold what Dawid picked ([Blue's picks](../../docs/ANIMATION_STATUS.md#blues-picks)) and all skills and ults, which are not picked yet; the variants he turned down were taken out on 2026-12-22. `running_kit.gd` is what the moves out of the run share. Running the tool again overwrites the clips, so save a clip you polished by hand to `animations/ready/`.
