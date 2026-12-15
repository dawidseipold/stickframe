# Impact frames (ショックコマ)

Impact frames are drawings that break the normal look of a shot for one to a few frames at the moment of a hit: the colour is replaced by flat black, white or one or two colours, the figure becomes a silhouette or ink lines, and graphic shapes (rays, cracks, spikes) radiate from the contact point. Japanese studios call them ショックコマ ("shock frames", [Sakugabooru wiki](https://www.sakugabooru.com/wiki/show?title=impact_frames)). They have been used in TV anime since at least the early 1990s; Yutaka Nakamura made them famous, and the Wano and Egghead arcs of *One Piece* (Vincent Chansard, Sota Shigetsugu and others at Toei) made them a trademark of modern action animation ([Know Your Meme overview](https://knowyourmeme.com/memes/cultures/impact-frames)).

Dawid's direction (2026-12-15): **the new One Piece TV anime is the main reference**, for its interesting shapes. This page is the vocabulary for designing ours. How Stickframe generates and times them is in [../FX.md §3](../FX.md#3-impact-frames); the house look (flat fields, inverted silhouettes, lines) is in [../STYLE.md](../STYLE.md). Impact frames may exceed the [flash-safety guideline](PRINCIPLES.md#flash-safety-photosensitivity); the game shows an epilepsy warning (Dawid, 2026-12-15).

**How this was researched.** Seven *One Piece* clips tagged `impact_frames` on Sakugabooru were stepped through frame by frame at 24 fps (frames sampled from the video, luminance and saturation measured to find the impact frames, then looked at). Time codes below point into those clips. No stills are copied into this repository: the frames belong to Toei, so we link to them. The full tag has hundreds more examples ([one_piece + impact_frames](https://www.sakugabooru.com/post?tags=impact_frames+one_piece), [all impact_frames by score](https://www.sakugabooru.com/post?tags=impact_frames+order%3Ascore)).

## 1. The building blocks (what we saw)
| # | Block | What it looks like | Seen in |
|---|---|---|---|
| 1 | **Black frame** | One fully black frame exactly at contact, before the burst appears. Reads as the eye "blinking" from the force. | [#159272](https://www.sakugabooru.com/post/show/159272) at 20.04 s (Yong-Ce Tu); [#188358](https://www.sakugabooru.com/post/show/188358) at 5.99 s (Yen BM) |
| 2 | **Dark build-up** | The shot darkens over several frames to near black, then the hit explodes out of it in colour. | [#236300](https://www.sakugabooru.com/post/show/236300) 12.8-13.3 s: ~12 frames fading to black, then a red and yellow star burst |
| 3 | **White frame / white-out** | One white frame before a beam fires, or a white field held for several frames after the biggest hit. | [#283893](https://www.sakugabooru.com/post/show/283893) at 3.40 s (Takashi Kojima); [#204510](https://www.sakugabooru.com/post/show/204510) at 12.2 s: a red disc ringed in yellow on black, then 8 frames of white (Takeshi Maenami) |
| 4 | **Black field + one-colour shape** | Everything black except the effect, drawn in one bright colour: neon shards, a spark cross, star spikes. | #188358 at 6.03 s (purple shards); [#314657](https://www.sakugabooru.com/post/show/314657) at 6.90 s (orange spark cross, Rama); [#191198](https://www.sakugabooru.com/post/show/191198) at 4.40 s (white and yellow spikes, Vincent Chansard) |
| 5 | **Ink frame** | Colour removed; the figure redrawn as black lines with hatching on white, like a manga panel, for one frame between colour frames. | #188358 at 7.03 s; #236300 at 59.7-59.8 s (white field cut by black crack lines) |
| 6 | **Palette cycling** | Each frame a new drawing in a different flat 2-4 colour palette (black, cream, red, magenta), on ones, for about a third of a second. The colours are graphic, not lighting. | #191198 9.45-9.78 s (Chansard): about 8 different drawings |
| 7 | **One-hue shot** | The whole shot tinted one colour (red) with flat dark shadows, white highlights and streaked speed lines behind the fist. | #204510 7.7-9.0 s |
| 8 | **Inverted silhouette** | The fighter or the weapon as a flat black shape on a bright field, or bright on black. | #159272 at 15.58 s (black weapon on yellow); #283893 at 0.15 s (white and red flame shapes on black) |
| 9 | **Shock cone** | A wedge or fan of white streaks from the contact point in the direction of the force, on a dark field, with geometric debris. | #314657 at 11.70 s (Rama) |

## 2. The shapes
- **Concentration lines (集中線)** converging on the contact point, often on a cream or white field (#191198 at 4.36 s).
- **Star spikes**: long thin triangles from the contact point, uneven lengths (#191198 at 4.40 s, #236300 at 13.3 s).
- **Cracks and lightning**: jagged lines with branches, sometimes thick and coloured, sometimes thin black lines over a white field (#191198 at 4.44 s, #236300 at 59.7 s).
- **Discs and rings**: a flat circle (sun or blast core) with a contrasting ring, the classic Kanada-school shape (#204510 at 12.2 s; Sakugabooru tag [kanada_light_flare](https://www.sakugabooru.com/post?tags=kanada_light_flare)).
- **Wedges and shards**: sharp geometric pieces flying out (#314657 at 11.70 s; tag [yutapon_cubes](https://www.sakugabooru.com/post?tags=yutapon_cubes) for Nakamura's cube debris).
- **Crescents and arcs**: curved slashes cutting through the burst (#236300 at 13.28 s).

The shapes are **asymmetric and uneven**: different spike lengths, broken lines, irregular gaps. Perfect radial symmetry reads as a sticker.

## 3. Timing (what we measured)
- Impact frames are **on ones**: one drawing per frame at 24 fps (≈ 2-3 game ticks each), never the 2s or 3s of the motion around them.
- A sequence is short: **1-12 frames**, most often 2-5. The biggest hits use a longer sequence or a held white-out (#204510: 8 frames).
- Order seen most often: **contact → black (or white) frame → burst shape on a flat field → 1-3 alternating palettes → back to colour** with the aftermath (smoke, debris).
- Every frame of a sequence is a **different drawing**; nothing is repeated or only scaled.
- The flash rate inside a sequence is high (#191198: about 8 changes in 0.33 s). This is why the [flash-safety](PRINCIPLES.md#flash-safety-photosensitivity) guideline is best effort and not a hard limit.

## 4. For Stickframe
Approved as a direction by Dawid (2026-12-15, [../DECISIONS.md](../DECISIONS.md)): the blocks rendered on red's real hit frame (v44 `attack1`, frame 6, contact point = sword tip from the clip data), in his flat FX palette, plus seven more types the generator can combine.

![Impact frame building blocks on red](img/impact/impact_blocks.png)

The same move played in its v44 timing, twice: frame 6 is replaced by an impact sequence on ones (2-3 ticks per drawing), with a different seed and different blocks each time.

![attack1 with two different impact sequences](img/impact/impact_attack1.gif)

Rules that follow from the study, within [../FX.md §3](../FX.md#3-impact-frames) and the house style:
- **Anchor on the contact point and the force direction.** Rays, cracks, the shock cone and the debris come from the contact point and lean in the direction of the hit (the `hitbox` event already carries both, [../EVENTS.md](../EVENTS.md)).
- **Keep the silhouette.** The fighters stay readable as flat shapes (block 8); effects never cover the eyes or hide the action, smoke never covers the fighter during impact frames ([MOTION_RULES.md §1](MOTION_RULES.md#1-general)).
- **Flat colours only**, from the character's palette plus black and white (red: fire colours). No gradients, no blur: the pixel-art look of [../STYLE.md](../STYLE.md) holds on impact frames too.
- **Vary every hit.** A seeded generator gives each hit different spike lengths, crack paths and shard positions; the same move hitting twice must not show the same frames.
- **Scale with force.** Light hits: no impact frame or one frame (block 1 or 4). Medium: 2-3 frames. Heavy and ults: the full sequence with a build-up or white-out (the force bands already in FX.md).
- **Hitstop around it**: freeze before, sequence, then the aftermath with screen shake decaying ([../FX.md](../FX.md)).
- **Check without them first** ([WORKFLOW.md](WORKFLOW.md) stage 13): the hit must read in the plain animation; impact frames add force, they don't fix a weak pose.

Still open: whether the plugin ships these blocks as named presets (black frame, white field, black field, ink frame, palette swap, shock cone, disc, negative, split field, shock rings, lightning cracks, hatching, one-hue shot, after-images) and how many colours palette cycling may use.

## 5. References
**Clips studied** (Sakugabooru, *One Piece*):
- [#236300](https://www.sakugabooru.com/post/show/236300): Shuu Sugita, Sota Shigetsugu, Vincent Chansard, Yen BM, Yuu Yoshiyama, Keisuke Okura. The same team is credited for the Luffy vs Kaido fight of episode 1074 in [Full Frontal's Sakuga Espresso](https://fullfrontal.moe/?p=4329), so this is most likely that fight.
- [#191198](https://www.sakugabooru.com/post/show/191198): Vincent Chansard.
- [#188358](https://www.sakugabooru.com/post/show/188358): Yen BM.
- [#283893](https://www.sakugabooru.com/post/show/283893): Takashi Kojima.
- [#204510](https://www.sakugabooru.com/post/show/204510): Takeshi Maenami.
- [#159272](https://www.sakugabooru.com/post/show/159272): Yong-Ce Tu.
- [#314657](https://www.sakugabooru.com/post/show/314657): Rama (a recent post).

**More to study** (highest rated with `impact_frames` + `one_piece`): [#217484](https://www.sakugabooru.com/post/show/217484) (Akihiro Ota), [#283898](https://www.sakugabooru.com/post/show/283898), [#283895](https://www.sakugabooru.com/post/show/283895) (Katsumi Ishizuka), [#234966](https://www.sakugabooru.com/post/show/234966) (Akihiro Ota, Shinya Ohira), [#228603](https://www.sakugabooru.com/post/show/228603) (Vincent Chansard), [#209006](https://www.sakugabooru.com/post/show/209006), [#259237](https://www.sakugabooru.com/post/show/259237), [#216609](https://www.sakugabooru.com/post/show/216609) (Vincent Chansard), [#172477](https://www.sakugabooru.com/post/show/172477) (Sota Shigetsugu), [#311067](https://www.sakugabooru.com/post/show/311067) (Hayato Kurosaki). Outside One Piece, Yutaka Nakamura's work is the origin of the modern style: [#165486](https://www.sakugabooru.com/post/show/165486) (*Kekkai Sensen*), [#281209](https://www.sakugabooru.com/post/show/281209) (*My Hero Academia*), [#162980](https://www.sakugabooru.com/post/show/162980) (*One-Punch Man*).

**Reading:**
- [Sakugabooru wiki: impact_frames](https://www.sakugabooru.com/wiki/show?title=impact_frames) (definition, ショックコマ).
- [Know Your Meme: Impact Frames](https://knowyourmeme.com/memes/cultures/impact-frames) (history, Nakamura, Chansard and Shigetsugu in One Piece).
- [Full Frontal, Sakuga Espresso on One Piece 1074](https://fullfrontal.moe/?p=4329) (who animated what, Yutapon-style impact frames).
- [Vincent Chansard's impact frames in One Piece (FandomWire)](https://fandomwire.com/one-piece-zoro-and-luffy-vs-the-seraphim-isnt-the-only-time-vincent-chansard-has-shocked-fans-with-his-impact-frames/) (episodes 1109 and others).
- Takashi Hashimoto, effects talk at CEDEC 2011 ([GIGAZINE, Japanese](https://www.gigazine.net/news/20111019_anime_effect_cedec2011/)): showing or skipping the contact frame changes how a hit feels.
- Dong Chang, [Smears in Japanese animation](https://www.youtube.com/watch?v=5VgnF3QxTqM) and [How to animate explosions](https://www.youtube.com/watch?v=LUeELkfGR-I) (shock lines first, burst on ones).
