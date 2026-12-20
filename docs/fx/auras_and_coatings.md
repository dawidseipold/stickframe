# Auras and weapon coatings

Read [README.md](README.md) first.

## 1. Status (2026-12-20)
Not started. Dawid wants, for every element (lightning, fire, ice, later others): an **aura on a weapon** (weapon coating) and an **aura on the body**. Order in his queue: weapon coatings come after plasma and other magic, but lightning examples include both auras.

## 2. What is known
- Lightning weapon coating reference 3ZMGD6yApLE (Lightning Smash VFX UE5): a soft charge flash on the raised weapon, a bolt from the sky hits it and branches to the ground; after that the weapon stays charged with small crackling arcs.
- Auras follow the body and the weapon (anchor bones and weapon points: `RightHand/tip`, `/grip`, `/sweet_spot`), so in the plugin they are tied to the motion of the clip, not placed in the world.
- Old v44/v45 aura shaders were ugly; nothing is ported from them.
- Smears and weapon trails already exist (`SFWeaponTrail`, `SFTrailStyle`); a coating may add a matching trail style.

## 3. Questions to ask Dawid before starting
1. Which element first? Suggest: lightning (references exist).
2. Body aura shape: flames or arcs rising off the silhouette, a glow shell, both? Suggest: both, as settings.
3. Should a coated weapon change the trail and the sparks? Suggest: yes, matching colour.
