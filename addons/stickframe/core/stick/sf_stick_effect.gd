@tool
class_name SFStickEffect
extends SFVersionedResource
## An effect placed on a stick clip (#228): what it is, when it starts, what it hangs from and how
## it is aimed. Added in the Simple workspace's Effects window; drawn on top of the figure.

## Effect kinds: label, icon, length in frames (0 = as long as the clip runs), what it hangs from by
## default, description, category (CATEGORIES), the simulation it runs (SFStickParticles, or "" for
## the v44 drawings in SFStickFx) and settings it starts with. Water and wind are hidden for now
## (Dawid 2026-12-21: not finished).
const KINDS: Dictionary = {
	&"weapon_trail": ["Steel trail", &"sword", 0, 100, "v44's steel trail behind the moving weapon", &"trails", &"", {}],
	&"fire_trail": ["Fire trail", &"warn", 0, 100, "v44's flames on the weapon, streaming off it when it swings", &"trails", &"", {}],
	&"body_smear": ["Body smear", &"person", 0, 2, "v44's jagged smears of fast limbs", &"smears", &"", {}],
	&"sparks": ["Clash sparks", &"bolt", 20, 100, "Sparks where two blades hit", &"sparks", &"sparks", {}],
	&"sparks_scrape": ["Scrape sparks", &"bolt", 30, 100, "Sparks of a blade scraping along", &"sparks", &"sparks", {&"mode": 1}],
	&"fire_wave": ["Fire wave", &"warn", 24, 100, "A straight wave of v44 fire flying off along the strike", &"fire_v44", &"", {}],
	&"fireball": ["Fireball", &"warn", 30, 100, "A ball of fire flying along the strike, bursting at the end", &"fire_v44", &"", {&"skill": &"balls", &"speed": 200.0, &"reach": 150.0, &"spread": 5.0, &"per_row": 8, &"radius": 1.3, &"life": 0.2, &"burst_ms": 90.0, &"burst_speed": 110.0, &"burst_per_row": 12}],
	&"fire_big_ball": ["Great fireball", &"warn", 40, 100, "A big, slow ball of fire with a long tail and a heavy burst", &"fire_v44", &"", {&"skill": &"balls", &"speed": 130.0, &"reach": 140.0, &"spread": 9.0, &"per_row": 12, &"radius": 1.7, &"life": 0.3, &"burst_ms": 120.0, &"burst_speed": 130.0, &"burst_per_row": 14}],
	&"fire_triple": ["Triple fireball", &"warn", 30, 100, "Three fireballs fanned out", &"fire_v44", &"", {&"skill": &"balls", &"count": 3, &"fan": 16.0, &"gap": 40.0, &"speed": 220.0, &"reach": 140.0, &"spread": 3.0, &"per_row": 4, &"life": 0.16, &"burst_ms": 60.0, &"burst_speed": 70.0}],
	&"fire_spiral": ["Fire spiral", &"warn", 40, 100, "Two flames twisting around each other as they fly", &"fire_v44", &"", {&"skill": &"balls", &"count": 2, &"helix": 7.0, &"turns": 3.0, &"speed": 170.0, &"reach": 160.0, &"spread": 2.5, &"per_row": 4, &"life": 0.2}],
	&"fire_meteor": ["Meteor", &"warn", 40, 100, "A big ball of fire falling from the sky ahead, exploding on the ground", &"fire_v44", &"", {&"skill": &"balls", &"drop": 150.0, &"slant": 0.6, &"ahead": 60.0, &"speed": 260.0, &"spread": 8.0, &"per_row": 10, &"radius": 1.5, &"life": 0.25, &"burst_ms": 160.0, &"burst_speed": 150.0, &"burst_per_row": 18}],
	&"fire_rain": ["Fire rain", &"warn", 60, 100, "Small fireballs raining down on the ground ahead", &"fire_v44", &"", {&"skill": &"balls", &"count": 9, &"gap": 70.0, &"drop": 130.0, &"slant": 0.25, &"ahead": 20.0, &"area": 90.0, &"speed": 240.0, &"spread": 2.5, &"per_row": 3, &"life": 0.15, &"burst_ms": 70.0, &"burst_speed": 70.0, &"burst_per_row": 6}],
	&"fire_pillar": ["Fire pillar", &"warn", 40, 100, "A tall column of fire bursting from the ground ahead", &"fire_v44", &"", {&"skill": &"columns", &"ahead": 35.0, &"height": 80.0, &"width": 11.0, &"depth": 11.0, &"per_row": 11, &"radius": 1.3, &"rise": 120.0, &"grow_ms": 90.0}],
	&"fire_wall": ["Fire wall", &"warn", 60, 100, "A wide wall of fire rising in front, burning on", &"fire_v44", &"", {&"skill": &"columns", &"ahead": 22.0, &"height": 55.0, &"width": 34.0, &"depth": 34.0, &"per_row": 18, &"radius": 1.2, &"rise": 70.0, &"grow_ms": 160.0}],
	&"fire_eruption": ["Eruption line", &"warn", 50, 100, "Pillars of fire erupting one after another along the ground", &"fire_v44", &"", {&"skill": &"columns", &"count": 5, &"ahead": 25.0, &"spacing": 26.0, &"gap": 70.0, &"last_ms": 220.0, &"height": 45.0, &"width": 6.0, &"per_row": 6, &"rise": 110.0, &"grow_ms": 60.0}],
	&"fire_geyser": ["Fire geyser", &"warn", 25, 100, "A quick, narrow jet of fire shooting up from the ground", &"fire_v44", &"", {&"skill": &"columns", &"ahead": 30.0, &"height": 30.0, &"width": 4.0, &"depth": 4.0, &"per_row": 6, &"rise": 320.0, &"grow_ms": 40.0, &"life": 0.3}],
	&"fire_tornado": ["Fire tornado", &"warn", 70, 100, "A turning funnel of fire travelling forward", &"fire_v44", &"", {&"skill": &"columns", &"ahead": 20.0, &"travel": 60.0, &"height": 75.0, &"width": 18.0, &"swirl": 2.5, &"per_row": 12, &"radius": 1.2, &"rise": 60.0, &"grow_ms": 150.0}],
	&"fire_cage": ["Flame cage", &"warn", 60, 2, "Pillars of fire rising in a ring around the caster", &"fire_v44", &"", {&"skill": &"columns", &"count": 6, &"ring": 26.0, &"gap": 30.0, &"height": 50.0, &"width": 4.0, &"depth": 4.0, &"per_row": 4, &"rise": 90.0, &"grow_ms": 100.0, &"ground": true}],
	&"fire_ring": ["Flame ring", &"warn", 30, 2, "A ring of fire running out along the ground in every direction", &"fire_v44", &"", {&"skill": &"ring", &"speed": 170.0, &"per_row": 20, &"rise": 50.0, &"life": 0.28, &"ground": true}],
	&"fire_nova": ["Fire nova", &"warn", 8, 1, "Fire bursting out of the body in every direction", &"fire_v44", &"", {&"skill": &"nova", &"burst_ms": 110.0, &"speed": 190.0, &"per_row": 18, &"radius": 1.3, &"life": 0.32, &"drag": 4.0}],
	&"fire_flare": ["Fire burst", &"warn", 6, 100, "A short burst of fire where the blow lands", &"fire_v44", &"", {&"skill": &"flare", &"burst_ms": 60.0, &"speed": 110.0, &"per_row": 10, &"radius": 1.0, &"life": 0.22, &"drag": 6.0}],
	&"fire_breath": ["Fire breath", &"warn", 30, 0, "A cone of fire sprayed forward from the head", &"fire_v44", &"", {&"skill": &"cone", &"from": 0, &"speed": 230.0, &"spread": 16.0, &"per_row": 7, &"radius": 1.2, &"life": 0.35, &"drag": 1.5, &"facing": true}],
	&"fire_thrower": ["Flamethrower", &"warn", 40, 100, "A long, narrow jet of fire from the weapon", &"fire_v44", &"", {&"skill": &"cone", &"from": 100, &"speed": 360.0, &"spread": 7.0, &"per_row": 9, &"radius": 1.3, &"life": 0.4, &"drag": 1.0}],
	&"fire_aura": ["Flame aura", &"warn", 0, 2, "Flames licking up from the whole body", &"fire_v44", &"", {&"skill": &"aura", &"per_row": 7, &"life": 0.24, &"radius": 1.2, &"out": 3.0}],
	&"fire_fists": ["Burning hands", &"warn", 0, 4, "Fire on both hands and forearms", &"fire_v44", &"", {&"skill": &"aura", &"bones": [[3, 4], [5, 6]], &"per_row": 5, &"life": 0.22, &"radius": 1.1, &"out": 2.5}],
	&"fire_dash": ["Burning dash", &"warn", 30, 2, "Fire left burning on the ground where the body passes", &"fire_v44", &"", {&"skill": &"path", &"from": 2, &"per_row": 6, &"radius": 1.3, &"life": 0.5}],
	&"fire_wave_ground": ["Ground fire wave", &"warn", 30, 2, "A wave of fire rolling forward along the ground", &"fire_v44", &"", {&"skill": &"wave", &"speed": 200.0, &"half": 14.0, &"per_row": 13, &"radius": 1.2, &"life": 0.3, &"on_ground": true, &"flat": true, &"ground": true}],
	&"fire_inferno": ["Inferno pillar", &"warn", 60, 100, "A huge column of fire roaring up from the ground ahead", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 150, &"area": Vector3(5.0, 12.0, 5.0), &"area_shift": 1.6, &"emitter_radius": 0.5, &"offset": Vector2(1.6, 0.0), &"side_emission": 0.1, &"a_count": 4000, &"a_start": 0, &"a_end": 30, &"a_speed": 22.0, &"b_count": 600, &"b_start": 4, &"b_end": 24, &"b_speed": 9.0, &"buoyancy": 1.2}],
	&"fire_jet": ["Fire jet", &"warn", 40, 100, "A long roaring jet of fire shot forward from the hands", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 120, &"area": Vector3(14.0, 5.0, 4.0), &"area_shift": 6.5, &"emitter_radius": 0.15, &"emitter_height": 0.1, &"side_emission": 0.0, &"tilt_degrees": 90.0, &"offset": Vector2(0.4, 0.9), &"a_count": 4500, &"a_start": 0, &"a_end": 50, &"a_life": 30, &"a_speed": 20.0, &"a_spread": 1.2, &"b_count": 0, &"particle_gravity": 2.0, &"buoyancy": 0.4, &"stop_on_ground": true}],
	&"fire_wave_roll": ["Rolling fire wave", &"warn", 50, 100, "A wall of fire rolling forward along the ground", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 150, &"area": Vector3(16.0, 6.0, 5.0), &"area_shift": 7.0, &"emitter_radius": 0.6, &"side_emission": 0.0, &"tilt_degrees": 80.0, &"offset": Vector2(0.6, 0.2), &"a_count": 3500, &"a_start": 0, &"a_end": 24, &"a_speed": 14.0, &"a_spread": 1.5, &"b_count": 1200, &"b_start": 6, &"b_end": 30, &"b_speed": 7.0, &"wind": 4.0, &"buoyancy": 0.5}],
	&"fire_blast_ahead": ["Fireball blast", &"warn", 40, 100, "A ball of fire bursting in the air ahead", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 120, &"area": Vector3(7.0, 8.0, 7.0), &"area_shift": 3.0, &"shape": 1, &"emitter_radius": 0.35, &"offset": Vector2(3.0, 1.4), &"a_count": 3000, &"a_start": 0, &"a_end": 10, &"a_speed": 8.0, &"a_spread": 1.0, &"b_count": 800, &"b_start": 2, &"b_end": 16, &"b_speed": 5.0, &"particle_gravity": 3.0}],
	&"fire_meteor_impact": ["Meteor impact", &"warn", 60, 100, "A massive blast of fire where a meteor lands ahead", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 180, &"area": Vector3(11.0, 12.0, 11.0), &"area_shift": 3.5, &"emitter_radius": 1.2, &"offset": Vector2(3.5, 0.0), &"side_emission": 0.5, &"a_count": 5000, &"a_start": 0, &"a_end": 14, &"a_speed": 17.0, &"b_count": 2500, &"b_start": 3, &"b_end": 30, &"b_speed": 10.0, &"b_spread": 3.0}],
	&"fire_volcano": ["Volcano", &"warn", 60, 100, "A volcano of fire: a fast core and burning spray raining down", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 180, &"area": Vector3(9.0, 14.0, 9.0), &"area_shift": 2.0, &"emitter_radius": 0.4, &"offset": Vector2(2.0, 0.0), &"a_count": 3500, &"a_start": 0, &"a_end": 40, &"a_speed": 25.0, &"b_count": 2500, &"b_start": 8, &"b_end": 50, &"b_speed": 12.0, &"b_spread": 4.5, &"particle_gravity": 14.0, &"buoyancy": 1.0}],
	&"fire_ring_burst": ["Ring of fire", &"warn", 50, 2, "Fire racing out along the ground all round the caster", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 140, &"area": Vector3(11.0, 6.0, 11.0), &"emitter_radius": 1.4, &"emitter_height": 0.3, &"side_emission": 1.0, &"a_count": 800, &"a_start": 0, &"a_end": 10, &"a_speed": 4.0, &"b_count": 3500, &"b_start": 0, &"b_end": 18, &"b_speed": 9.0, &"b_spread": 2.0, &"buoyancy": 0.5}],
	&"fire_nova_body": ["Fire nova", &"warn", 40, 2, "A sphere of fire bursting out of the body", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 120, &"area": Vector3(11.0, 10.0, 11.0), &"shape": 1, &"emitter_radius": 0.3, &"offset": Vector2(0.0, 0.8), &"a_count": 4000, &"a_start": 0, &"a_end": 8, &"a_speed": 12.0, &"a_spread": 2.0, &"b_count": 1000, &"b_start": 2, &"b_end": 14, &"b_speed": 6.0, &"particle_gravity": 2.0}],
	&"fire_breath_cone": ["Dragon breath", &"warn", 50, 0, "A wide cone of fire breathed forward and down", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 130, &"area": Vector3(13.0, 6.0, 5.0), &"area_shift": 6.0, &"emitter_radius": 0.12, &"side_emission": 0.0, &"tilt_degrees": 105.0, &"offset": Vector2(0.4, 1.4), &"a_count": 4000, &"a_start": 0, &"a_end": 55, &"a_life": 30, &"a_speed": 15.0, &"a_spread": 3.5, &"b_count": 0, &"particle_gravity": 3.0, &"buoyancy": 0.5}],
	&"fire_barrier": ["Flame barrier", &"warn", 90, 2, "A thick wall of fire rising in front and burning on", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 200, &"area": Vector3(6.0, 8.0, 7.0), &"area_shift": 1.8, &"emitter_radius": 1.1, &"emitter_height": 0.2, &"offset": Vector2(1.8, 0.0), &"side_emission": 0.2, &"a_count": 5000, &"a_start": 0, &"a_end": 120, &"a_life": 30, &"a_speed": 7.0, &"a_spread": 1.0, &"b_count": 0, &"buoyancy": 1.0}],
	&"fire_geyser_jet": ["Fire geyser", &"warn", 40, 100, "A narrow, very fast jet of fire shooting straight up", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 120, &"area": Vector3(3.5, 14.0, 3.5), &"area_shift": 1.6, &"emitter_radius": 0.2, &"offset": Vector2(1.6, 0.0), &"side_emission": 0.0, &"a_count": 3000, &"a_start": 0, &"a_end": 12, &"a_speed": 30.0, &"b_count": 0, &"buoyancy": 1.4}],
	&"fire_rising_slash": ["Rising flame slash", &"warn", 40, 100, "Fire blasting up and forward along an uppercut", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 130, &"area": Vector3(11.0, 11.0, 5.0), &"area_shift": 4.0, &"emitter_radius": 0.25, &"side_emission": 0.0, &"tilt_degrees": 35.0, &"offset": Vector2(0.5, 0.6), &"a_count": 4000, &"a_start": 0, &"a_end": 14, &"a_speed": 20.0, &"a_spread": 1.5, &"b_count": 1000, &"b_start": 4, &"b_end": 20, &"b_speed": 10.0, &"b_spread": 2.5}],
	&"fire_hellfire": ["Hellfire drop", &"warn", 60, 100, "A column of fire slamming down from above onto the spot ahead", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 150, &"area": Vector3(9.0, 12.0, 9.0), &"area_shift": 3.0, &"emitter_radius": 0.5, &"side_emission": 0.0, &"tilt_degrees": 180.0, &"offset": Vector2(3.0, 8.0), &"a_count": 4500, &"a_start": 0, &"a_end": 20, &"a_speed": 24.0, &"a_spread": 1.0, &"b_count": 0, &"particle_gravity": 12.0, &"buoyancy": 0.8}],
	&"fire_dash_jet": ["Fire dash", &"warn", 30, 2, "Fire blasting out behind the body, pushing it forward", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 110, &"area": Vector3(12.0, 5.0, 4.0), &"area_shift": -5.5, &"emitter_radius": 0.2, &"side_emission": 0.0, &"tilt_degrees": -90.0, &"offset": Vector2(-0.3, 0.9), &"a_count": 3500, &"a_start": 0, &"a_end": 25, &"a_speed": 18.0, &"a_spread": 1.5, &"b_count": 0, &"particle_gravity": 2.0, &"buoyancy": 0.6}],
	&"fire_ember_storm": ["Ember storm", &"warn", 90, 1, "A storm of burning embers blown forward by the wind", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 200, &"area": Vector3(14.0, 8.0, 6.0), &"area_shift": 5.0, &"emitter_radius": 0.8, &"offset": Vector2(0.5, 0.5), &"shape": 1, &"a_count": 1000, &"a_start": 0, &"a_end": 10, &"a_speed": 6.0, &"b_count": 3500, &"b_start": 0, &"b_end": 90, &"b_life": 50, &"b_speed": 6.0, &"b_spread": 3.0, &"wind": 6.0, &"particle_gravity": 1.0, &"buoyancy": 0.3}],
	&"fire_blue_inferno": ["Blue inferno", &"warn", 60, 100, "The inferno pillar in hot blue flame", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 150, &"area": Vector3(5.0, 12.0, 5.0), &"area_shift": 1.6, &"emitter_radius": 0.5, &"offset": Vector2(1.6, 0.0), &"side_emission": 0.1, &"a_count": 4000, &"a_start": 0, &"a_end": 30, &"a_speed": 22.0, &"b_count": 600, &"b_start": 4, &"b_end": 24, &"b_speed": 9.0, &"buoyancy": 1.2, &"flame": 3}],
	&"fire_violet_nova": ["Violet nova", &"warn", 40, 2, "The fire nova in violet flame", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 120, &"area": Vector3(11.0, 10.0, 11.0), &"shape": 1, &"emitter_radius": 0.3, &"offset": Vector2(0.0, 0.8), &"a_count": 4000, &"a_start": 0, &"a_end": 8, &"a_speed": 12.0, &"a_spread": 2.0, &"b_count": 1000, &"b_start": 2, &"b_end": 14, &"b_speed": 6.0, &"particle_gravity": 2.0, &"flame": 5}],
	&"fire_green_ring": ["Cursed ring", &"warn", 50, 2, "The ring of fire in green flame", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 140, &"area": Vector3(11.0, 6.0, 11.0), &"emitter_radius": 1.4, &"emitter_height": 0.3, &"side_emission": 1.0, &"a_count": 800, &"a_start": 0, &"a_end": 10, &"a_speed": 4.0, &"b_count": 3500, &"b_start": 0, &"b_end": 18, &"b_speed": 9.0, &"b_spread": 2.0, &"buoyancy": 0.5, &"flame": 4}],
	&"fire_white_impact": ["White-hot impact", &"warn", 60, 100, "The meteor impact in white-hot flame", &"fire", &"explosion", {&"cell_size": 0.06, &"preview_cell_size": 0.16, &"length_ticks": 180, &"area": Vector3(11.0, 12.0, 11.0), &"area_shift": 3.5, &"emitter_radius": 1.2, &"offset": Vector2(3.5, 0.0), &"side_emission": 0.5, &"a_count": 5000, &"a_start": 0, &"a_end": 14, &"a_speed": 17.0, &"b_count": 2500, &"b_start": 3, &"b_end": 30, &"b_speed": 10.0, &"b_spread": 3.0, &"flame": 2}],
	&"blaze_slash": ["Burning crescent", &"warn", 8, 100, "The path of the blade stands in the air as one burning crescent, eaten away from the inside", &"fire", &"", {&"skill": &"blaze", &"blaze": &"slash", &"life": 270.0, &"count": 22, &"after": 420.0}],
	&"blaze_wave": ["Flying crescent", &"warn", 8, 100, "The burning crescent cut loose, flying on along the strike", &"fire", &"", {&"skill": &"blaze", &"blaze": &"slash", &"life": 330.0, &"fly": 330.0, &"count": 26, &"after": 520.0}],
	&"blaze_burst": ["Spiked burst", &"warn", 6, 100, "A burst of uneven spikes of fire where the blow lands, opening into a ring", &"fire", &"", {&"skill": &"blaze", &"blaze": &"burst", &"life": 270.0, &"reach": 27.0, &"grow_ms": 28.0, &"count": 26, &"after": 420.0}],
	&"blaze_lance": ["Fire lance", &"warn", 6, 100, "A lance of fire shot out of the point along the thrust", &"fire", &"", {&"skill": &"blaze", &"blaze": &"jet", &"life": 260.0, &"reach": 78.0, &"width": 27.0, &"grow_ms": 38.0, &"count": 24, &"after": 420.0}],
	&"blaze_ground": ["Running flames", &"warn", 12, 100, "A front of flames running over the ground, its tongues higher and higher", &"fire", &"", {&"skill": &"blaze", &"blaze": &"ground", &"ground": true, &"life": 330.0, &"reach": 95.0, &"width": 25.0, &"grow_ms": 210.0, &"count": 24, &"after": 560.0}],
	&"blaze_pillar": ["Flame eruption", &"warn", 10, 100, "A column of fire shooting out of the ground and torn off at its foot", &"fire", &"", {&"skill": &"blaze", &"blaze": &"pillar", &"ground": true, &"life": 460.0, &"reach": 74.0, &"width": 36.0, &"grow_ms": 60.0, &"count": 34, &"after": 480.0}],
	&"explosion": ["Great explosion", &"warn", 60, 100, "The big fire explosion", &"fire", &"explosion", {}],
	&"ice_wave": ["Ice wave", &"pin", 60, 8, "Ever bigger ice clusters bursting out of the ground, heading forward", &"ice", &"ice", {&"attack": 0}],
	&"ice_crown": ["Ice crown", &"pin", 60, 2, "Rings of huge ice blades around the caster", &"ice", &"ice", {&"attack": 1}],
	&"ice_wall": ["Ice wall", &"pin", 60, 100, "One huge fan of ice blades bursting up in front", &"ice", &"ice", {&"attack": 2}],
	&"ice_rain": ["Ice rain", &"pin", 60, 100, "A dense, fast rain of icicles ahead", &"ice", &"ice", {&"attack": 3}],
	&"ice_lance": ["Ice lance", &"pin", 60, 0, "One big icicle charged over the head, shot far", &"ice", &"ice", {&"attack": 4}],
	&"ice_barrage": ["Ice barrage", &"pin", 60, 2, "Many small icicles fired one after another", &"ice", &"ice", {&"attack": 5}],
	&"bolt_strike": ["Lightning strike", &"bolt", 20, 100, "A bolt from the sky onto the spot ahead, with re-strikes", &"lightning", &"", {&"skill": &"strikes", &"ahead": 30.0, &"height": 150.0, &"lead_ms": 60.0, &"last_ms": 260.0, &"ground_arcs": 3}],
	&"bolt_quick": ["Quick bolt", &"bolt", 10, 100, "One short, sharp bolt", &"lightning", &"", {&"skill": &"strikes", &"ahead": 30.0, &"height": 120.0, &"lead_ms": 25.0, &"last_ms": 90.0, &"ground_arcs": 2, &"after": 80.0}],
	&"bolt_point": ["Bolt onto a point", &"bolt", 8, 100, "A bolt from the sky that ends at its own spot in the air instead of running on to the ground", &"lightning", &"", {&"skill": &"strikes", &"in_air": true, &"height": 120.0, &"lead_ms": 25.0, &"last_ms": 90.0, &"ground_arcs": 0, &"after": 80.0}],
	&"bolt_slant": ["Slanted strike", &"bolt", 20, 100, "A bolt coming down at an angle from behind", &"lightning", &"", {&"skill": &"strikes", &"ahead": 40.0, &"height": 130.0, &"lean": 80.0, &"lead_ms": 50.0, &"last_ms": 220.0}],
	&"bolt_triple": ["Triple strike", &"bolt", 30, 100, "Three bolts striking one after another, further and further", &"lightning", &"", {&"skill": &"strikes", &"count": 3, &"ahead": 25.0, &"spacing": 32.0, &"gap": 110.0, &"height": 140.0, &"lead_ms": 40.0, &"last_ms": 160.0}],
	&"bolt_storm": ["Thunderstorm", &"bolt", 70, 100, "Bolts striking all over the ground ahead", &"lightning", &"", {&"skill": &"strikes", &"count": 9, &"ahead": 10.0, &"area": 110.0, &"gap": 110.0, &"height": 150.0, &"lead_ms": 30.0, &"last_ms": 120.0}],
	&"bolt_cage": ["Lightning cage", &"bolt", 40, 2, "Bolts striking in a ring around the caster", &"lightning", &"", {&"skill": &"strikes", &"count": 6, &"ring": 28.0, &"gap": 35.0, &"height": 130.0, &"lead_ms": 30.0, &"last_ms": 300.0, &"ground_arcs": 1}],
	&"bolt_beam": ["Lightning beam", &"bolt", 30, 100, "A crackling beam from the weapon along the aim", &"lightning", &"", {&"skill": &"beams", &"from": 100, &"length": 120.0, &"branches": 3, &"rough": 0.12}],
	&"bolt_fork": ["Forked lightning", &"bolt", 20, 4, "A fan of bolts shot from the hand", &"lightning", &"", {&"skill": &"beams", &"from": 4, &"count": 5, &"fan": 28.0, &"length": 70.0, &"branches": 1, &"rough": 0.2}],
	&"bolt_nova": ["Shock nova", &"bolt", 15, 1, "Bolts bursting out of the body in every direction", &"lightning", &"", {&"skill": &"beams", &"from": 1, &"count": 10, &"all_round": true, &"length": 45.0, &"branches": 1, &"rough": 0.25, &"grow_ms": 40.0}],
	&"bolt_chain": ["Chain lightning", &"bolt", 30, 100, "A bolt jumping forward from point to point", &"lightning", &"", {&"skill": &"chain", &"count": 5, &"hop": 30.0, &"gap": 45.0}],
	&"bolt_ball": ["Ball lightning", &"bolt", 50, 100, "A crackling ball flying forward, throwing bolts to the ground", &"lightning", &"", {&"skill": &"orb", &"speed": 110.0, &"radius": 9.0, &"arcs": 4, &"throws": 2, &"spin": 2.0}],
	&"bolt_orb": ["Spinning orb", &"bolt", 70, 100, "A turning orb of lightning flying forward, throwing bolts all around", &"lightning", &"", {&"skill": &"orb", &"speed": 70.0, &"radius": 13.0, &"arcs": 7, &"throws": 4, &"spin": 4.0, &"throw": 34.0}],
	&"bolt_spear": ["Lightning spear", &"bolt", 25, 100, "A spear of lightning thrown fast along the aim", &"lightning", &"", {&"skill": &"orb", &"speed": 320.0, &"radius": 3.0, &"arcs": 2, &"throws": 1, &"spin": 6.0, &"spear": true, &"to_ground": false, &"throw": 14.0}],
	&"bolt_ground": ["Ground arcs", &"bolt", 30, 2, "Arcs crawling over the ground around the caster", &"lightning", &"", {&"skill": &"arcs", &"count": 7, &"reach": 30.0, &"up": 4.0}],
	&"bolt_rising": ["Rising bolts", &"bolt", 30, 2, "Bolts shooting up out of the ground, travelling forward", &"lightning", &"", {&"skill": &"arcs", &"count": 4, &"ahead": 20.0, &"reach": 10.0, &"up": 45.0, &"travel": 160.0}],
	&"bolt_aura": ["Lightning aura", &"bolt", 0, 2, "Arcs crackling all over the body", &"lightning", &"", {&"skill": &"aura", &"count": 5, &"flip_ms": 40.0, &"in_front": true}],
	&"bolt_weapon": ["Charged weapon", &"bolt", 0, 100, "Arcs crawling along the weapon", &"lightning", &"", {&"skill": &"aura", &"weapon": true, &"count": 4, &"flip_ms": 40.0, &"in_front": true}],
	&"bolt_fist": ["Thunder blow", &"bolt", 8, 100, "A flash and bolts bursting where the blow lands", &"lightning", &"", {&"skill": &"burst", &"count": 7, &"reach": 24.0, &"after": 120.0, &"in_front": true}],
	&"bolt_dash": ["Lightning dash", &"bolt", 20, 2, "A bolt left behind along the body's path", &"lightning", &"", {&"skill": &"dash", &"tail_ms": 200.0}],
	&"bolt_swing": ["Lightning wave", &"bolt", 12, 100, "A wave of lightning that follows the blade through its swing and spreads out behind it", &"lightning", &"", {&"skill": &"swing", &"tail_ms": 170.0, &"spread": 0.25, &"min_speed": 1.1, &"after": 170.0}],
	&"lightning": ["Giant strike (3D)", &"bolt", 30, 100, "The big 3D strike from the sky (the plugin's lightning simulation)", &"lightning", &"lightning", {}],
	&"ice_glacier": ["Glacier wave", &"pin", 80, 8, "A huge, slow wave of ever bigger ice", &"ice", &"ice", {&"attack": 0, &"size": 1.7, &"steps": 9, &"density": 0.8, &"front_speed": 9.0}],
	&"ice_shards": ["Shard line", &"pin", 50, 8, "Many small, sharp shards racing along the ground", &"ice", &"ice", {&"attack": 0, &"size": 0.5, &"density": 2.2, &"reach": 1.6, &"steps": 12, &"front_speed": 24.0}],
	&"ice_spikes": ["Spike steps", &"pin", 60, 8, "Ice spikes in timed steps along the ground", &"ice", &"ice", {&"attack": 0, &"rhythm": 1, &"size": 0.8, &"density": 0.6, &"steps": 8}],
	&"ice_frost_ground": ["Frozen ground", &"pin", 50, 8, "Low frost and tiny crystals spreading over the ground", &"ice", &"ice", {&"attack": 0, &"size": 0.3, &"density": 3.0, &"reach": 1.4, &"mist": 2.0}],
	&"ice_spike": ["Ice spike", &"pin", 40, 100, "One sharp fan of spikes bursting up ahead", &"ice", &"ice", {&"attack": 2, &"size": 0.6, &"reach": 0.5, &"density": 0.7}],
	&"ice_rampart": ["Ice rampart", &"pin", 70, 100, "A huge, upright wall of ice", &"ice", &"ice", {&"attack": 2, &"size": 1.6, &"lean_degrees": 10.0, &"hold_ticks": 120}],
	&"ice_prison": ["Ice prison", &"pin", 70, 2, "Upright blades closing like a cage", &"ice", &"ice", {&"attack": 1, &"size": 0.8, &"lean_degrees": 4.0, &"steps": 2, &"hold_ticks": 120}],
	&"ice_nova": ["Frost nova", &"pin", 40, 2, "A quick ring of low blades bursting out all round", &"ice", &"ice", {&"attack": 1, &"size": 0.6, &"steps": 3, &"lean_degrees": 62.0, &"hold_ticks": 20}],
	&"ice_burst": ["Shatter burst", &"pin", 40, 2, "A crown that shatters at once", &"ice", &"ice", {&"attack": 1, &"hold_ticks": 0, &"ending": 0}],
	&"ice_crystal": ["Hanging crystal", &"pin", 60, 2, "A crystal hanging in the air, blades growing out of it every way; it falls and shatters", &"ice", &"ice", {&"attack": 6}],
	&"ice_great_spikes": ["Great spikes", &"pin", 60, 2, "A few great, needle-sharp spikes shooting out of the ground", &"ice", &"ice", {&"attack": 7, &"sharpness": 1.7, &"lean_degrees": 14.0}],
	&"ice_hail": ["Hailstorm", &"pin", 70, 100, "A thick hail of small icicles", &"ice", &"ice", {&"attack": 3, &"size": 0.55, &"density": 2.5}],
	&"ice_icicles": ["Falling icicles", &"pin", 60, 100, "A few huge icicles dropping from above", &"ice", &"ice", {&"attack": 3, &"size": 1.8, &"density": 0.3}],
	&"ice_lance_far": ["Long lance", &"pin", 80, 0, "A longer lance shot further, hitting harder", &"ice", &"ice", {&"attack": 4, &"lance_length": 5.0, &"lance_distance": 18.0, &"impact_strength": 1.8}],
	&"ice_lance_quick": ["Quick lance", &"pin", 40, 0, "A short lance charged fast and shot", &"ice", &"ice", {&"attack": 4, &"lance_length": 2.4, &"charge_ticks": 90, &"lance_distance": 9.0}],
	&"ice_volley": ["Heavy volley", &"pin", 60, 2, "Fewer, bigger icicles fired in a row", &"ice", &"ice", {&"attack": 5, &"size": 1.5, &"density": 0.5}],
	&"water": ["Water", &"roll", 40, 100, "Water slash", &"hidden", &"water", {}],
	&"wind": ["Wind", &"loop", 40, 100, "Wind slash", &"hidden", &"wind", {}],
}
## Categories of the effects panel, in order: id, label. Skills are split by element.
const CATEGORIES: Array = [
	[&"trails", "Trails"],
	[&"smears", "Smears"],
	[&"sparks", "Sparks"],
	[&"fire", "Fire skills"],
	[&"ice", "Ice skills"],
	[&"lightning", "Lightning skills"],
]
## Tabs of the effects panel: label, categories.
const TABS: Array = [
	["Trails", [&"trails"]],
	["Smears", [&"smears"]],
	["Sparks", [&"sparks"]],
	["Skills", [&"fire", &"ice", &"lightning"]],
]

## Anchor value for the weapon's tip (points 0-10 are SFStickRig points).
const WEAPON_TIP: int = 100

enum Aim { FOLLOW_MOTION, FIXED }
## Where the effect starts: the effect's own habit (ice and explosions from the ground, the rest at
## the point), at the point it hangs from, on the ground below that point, or at a spot picked on
## the stage ([member spot]).
enum Origin { DEFAULT, POINT, GROUND, SPOT }
## How far ahead (frames) an effect that follows motion looks for its anchor's next move.
const DIRECTION_LOOK_FRAMES: int = 40

@export var kind: StringName = &"sparks"
@export var frame: int = 0
## Frames it lasts; 0 = until the clip ends.
@export var length: int = 20
## The point it hangs from: an SFStickRig point or [constant WEAPON_TIP].
@export var anchor: int = WEAPON_TIP
@export var aim: Aim = Aim.FOLLOW_MOTION
## Direction on the side view when [member aim] is FIXED, degrees (0 forward, +90 down).
@export var angle: float = 0.0
## Colour; transparent = the effect's own default colour.
@export var color: Color = Color(0, 0, 0, 0)
@export_range(0.1, 4.0) var size: float = 1.0
@export var rng_seed: int = 1
@export var origin: Origin = Origin.DEFAULT
## Clip-space point an effect starts at when [member origin] is SPOT.
@export var spot: Vector3 = Vector3.ZERO
## The plugin's own settings of a simulated effect (SFSparkSettings, SFIceSettings...; see
## SFStickParticles): every control of the effect. Null for the v44 trail and smear.
@export var settings: Resource
## Trails: how long the trail lives (ms) and how fast the weapon must move to leave one (screen
## pixels per second); 0 = v44's defaults (125 ms, the weapon's own speed).
@export var life_ms: float = 0.0
@export var threshold: float = 0.0
## Strength over time: (frames after [member frame], [member size] from there on). Empty = size
## all along. Imported clips carry v44's fire strength this way.
@export var size_track: PackedVector2Array = PackedVector2Array()
## Degrees round the vertical when [member aim] is FIXED: 0 in the side view's plane, +90 straight
## at its viewer (Dawid 2026-12-21: aim skills in 3D).
@export var turn: float = 0.0
## Where the effect is and how it aims over time (keys by frame after [member frame]); empty = it
## stays where it starts. With keys it is always at the keys' spot and angle (Dawid 2026-12-21).
@export var moves: Array[SFStickEffectKey] = []
## How far it reaches (flies, spreads, strikes away): 1 = as designed (Dawid 2026-12-21).
@export_range(0.1, 4.0) var reach: float = 1.0
## How much of it there is (particles, bolts, crystals): 1 = as designed.
@export_range(0.1, 4.0) var amount: float = 1.0


func get_current_version() -> int:
	return 4


func _migrate_step(from: int) -> bool:
	# 1 -> 2: settings added; 2 -> 3: life_ms, threshold, size_track, origin, spot; 3 -> 4: turn,
	# moves, reach, amount (defaults keep the look).
	return from >= 1 and from <= 3


## The unit direction of side-view [param angle_deg] and [param turn_deg] (clip space).
static func aim_vector(angle_deg: float, turn_deg: float) -> Vector3:
	var a: float = deg_to_rad(angle_deg)
	var t: float = deg_to_rad(turn_deg)
	return Vector3(cos(a) * cos(t), sin(a), cos(a) * sin(t))


## [angle, turn] in degrees of clip-space direction [param d] (the inverse of [method aim_vector]).
static func aim_angles(d: Vector3) -> Vector2:
	return Vector2(rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.z, d.x)))


## The path's [spot, angle, turn] at [param at] frames after the start (keys interpolated).
func move_at(at: float) -> Array:
	if moves.is_empty():
		return []
	var keys: Array[SFStickEffectKey] = moves.duplicate()
	keys.sort_custom(func(a: SFStickEffectKey, b: SFStickEffectKey) -> bool: return a.frame < b.frame)
	if at <= keys[0].frame:
		return [keys[0].spot, keys[0].angle, keys[0].turn]
	for i in keys.size() - 1:
		var a: SFStickEffectKey = keys[i]
		var b: SFStickEffectKey = keys[i + 1]
		if at <= b.frame:
			var u: float = (at - a.frame) / maxf(1.0, float(b.frame - a.frame))
			return [a.spot.lerp(b.spot, u), lerpf(a.angle, b.angle, u), lerp_angle(deg_to_rad(a.turn), deg_to_rad(b.turn), u) * 180.0 / PI]
	var last: SFStickEffectKey = keys[keys.size() - 1]
	return [last.spot, last.angle, last.turn]


## The key on [param at] frames after the start, or null.
func move_key(at: int) -> SFStickEffectKey:
	for k in moves:
		if k.frame == at:
			return k
	return null


## [member size] at clip frame [param at] ([member size_track] when there is one).
func size_at(at: int) -> float:
	var out: float = size
	for p in size_track:
		if at - frame >= int(p.x):
			out = p.y
	return out


## [member settings], made with the plugin's defaults the first time a simulated effect needs them.
func get_settings() -> Resource:
	if settings == null and SFStickParticles.is_simulated(kind):
		settings = SFStickParticles.make_settings(kind)
	return settings


## Where effect [param e] starts, clip space: its anchor on its first frame, on the ground below
## it, or its picked spot ([member origin]). [param ground_default] is the DEFAULT habit.
## Where effect [param e] is at clip [param frame]: on its path when it has keys, else where it
## started.
static func point_at(clip: SFStickClip, e: SFStickEffect, frame: float, ground_default: bool = false) -> Vector3:
	if not e.moves.is_empty():
		return e.move_at(frame - e.frame)[0]
	return start_point(clip, e, ground_default)


static func start_point(clip: SFStickClip, e: SFStickEffect, ground_default: bool = false) -> Vector3:
	if not e.moves.is_empty():
		return e.move_at(0.0)[0]
	if e.origin == Origin.SPOT:
		return e.spot
	var p: Vector3 = anchor_point(SFStickTiming.pose_at(clip, e.frame), e.anchor)
	if e.origin == Origin.GROUND or (e.origin == Origin.DEFAULT and ground_default):
		p.y = 0.0
	return p


## Where effect [param e] aims at clip frame [param at]: along its anchor's motion (from the drawing
## before to the one after) or at its fixed angle. Falls back to the weapon's direction when the
## anchor stands still.
static func direction(clip: SFStickClip, e: SFStickEffect, at: int) -> Vector3:
	if not e.moves.is_empty():
		var m: Array = e.move_at(float(at - e.frame))
		return aim_vector(m[1], m[2])
	if e.aim == Aim.FIXED:
		return aim_vector(e.angle, e.turn)
	# A skill on the 3D explosion blasts the way its settings say (a geyser up, a jet forward).
	var s: Resource = e.settings if e.settings != null else null
	if s == null and simulation_of(e.kind) == &"explosion":
		s = e.get_settings()
	if s is SFExplosionSettings:
		return aim_vector((s as SFExplosionSettings).tilt_degrees - 90.0, (s as SFExplosionSettings).turn_degrees)
	# Where the anchor goes next: to the next drawing that moves it (a strike's swing), else where
	# it came from.
	var now: Vector3 = anchor_point(SFStickTiming.pose_at(clip, at), e.anchor)
	var length: int = clip.get_length_frames()
	for f in range(at + 1, mini(at + DIRECTION_LOOK_FRAMES, length)):
		var move: Vector3 = anchor_point(SFStickTiming.pose_at(clip, f), e.anchor) - now
		if move.length_squared() > 0.25:
			return move.normalized()
	var back: Vector3 = now - anchor_point(SFStickTiming.pose_at(clip, maxi(at - 2, 0)), e.anchor)
	if back.length_squared() > 0.25:
		return back.normalized()
	return SFStickTiming.pose_at(clip, at).weapon_direction()


## Where an effect hangs from on [param pose]: an SFStickRig point or the weapon's tip.
static func anchor_point(pose: SFStickPose, at: int) -> Vector3:
	if at == WEAPON_TIP:
		return pose.weapon_root() + pose.weapon_direction() * 30.0 * pose.weapon_size
	return pose.points[clampi(at, 0, SFStickRig.COUNT - 1)]


static func make(effect_kind: StringName, at_frame: int) -> SFStickEffect:
	var e := SFStickEffect.new()
	e.kind = effect_kind
	e.frame = at_frame
	var info: Array = KINDS.get(effect_kind, ["", &"", 20, WEAPON_TIP, "", &"", &"", {}])
	e.length = info[2]
	e.anchor = info[3]
	if SFStickParticles.is_simulated(effect_kind):
		# A simulated effect runs as long as its settings say (clips draw 60 frames a second).
		e.get_settings()
		e.length = maxi(SFStickParticles.length_ticks(e), 1)
	return e


## The simulation [param effect_kind] runs (&"sparks", &"ice"...; &"" for v44 drawings).
static func simulation_of(effect_kind: StringName) -> StringName:
	return KINDS.get(effect_kind, ["", &"", 0, 0, "", &"", &"", {}])[6]


static func category_of(effect_kind: StringName) -> StringName:
	return KINDS.get(effect_kind, ["", &"", 0, 0, "", &"hidden", &"", {}])[5]


func label() -> String:
	return KINDS.get(kind, [String(kind)])[0]


## Whether it plays at [param at] of a clip [param clip_length] frames long.
func is_on(at: int, clip_length: int) -> bool:
	var end: int = frame + length if length > 0 else clip_length
	return at >= frame and at < end


func end_frame(clip_length: int) -> int:
	return frame + length if length > 0 else clip_length
