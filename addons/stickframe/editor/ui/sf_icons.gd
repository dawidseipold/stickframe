@tool
class_name SFIcons
extends RefCounted
## Line icons of the Stickframe editor (#6): 24×24 SVG bodies drawn with the current colour,
## rendered to textures at the size and colour asked and cached. Kept as text here so they need
## no import step and work in headless checks.

const _BODIES: Dictionary[StringName, String] = {
	&"person": '<circle cx="12" cy="5" r="2.5"/><path d="M12 8v7M8 11l4-2 4 2M9 21l3-6 3 6"/>',
	&"sword": '<path d="M14.5 3H21v6.5L9 21.5 2.5 15z"/><path d="M5 12l7 7M4 20l3-3"/>',
	&"undo": '<path d="M9 14L4 9l5-5"/><path d="M4 9h11a5 5 0 010 10h-3"/>',
	&"redo": '<path d="M15 14l5-5-5-5"/><path d="M20 9H9a5 5 0 000 10h3"/>',
	&"grid": '<path d="M3 9h18M3 15h18M9 3v18M15 3v18"/><rect x="3" y="3" width="18" height="18" rx="2"/>',
	&"com": '<circle cx="12" cy="12" r="8"/><path d="M12 4v16M4 12h16"/><path d="M12 4a8 8 0 018 8h-8zM12 20a8 8 0 01-8-8h8z" fill="currentColor" stroke="none"/>',
	&"frame": '<path d="M3 8V5a2 2 0 012-2h3M16 3h3a2 2 0 012 2v3M21 16v3a2 2 0 01-2 2h-3M8 21H5a2 2 0 01-2-2v-3"/><circle cx="12" cy="12" r="3"/>',
	&"pixel": '<rect x="4" y="4" width="6" height="6"/><rect x="14" y="4" width="6" height="6"/><rect x="4" y="14" width="6" height="6"/><rect x="14" y="14" width="6" height="6" fill="currentColor"/>',
	&"film": '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M7 4v16M17 4v16M3 9h4M3 15h4M17 9h4M17 15h4"/>',
	&"search": '<circle cx="11" cy="11" r="7"/><path d="M21 21l-5-5"/>',
	&"plus": '<path d="M12 5v14M5 12h14"/>',
	&"loop": '<path d="M17 2l4 4-4 4"/><path d="M3 11V9a3 3 0 013-3h15M7 22l-4-4 4-4"/><path d="M21 13v2a3 3 0 01-3 3H3"/>',
	&"gauge": '<path d="M4 16a8 8 0 1116 0"/><path d="M12 16l4-5"/>',
	&"img": '<rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="9" cy="10" r="2"/><path d="M21 17l-5-5-9 8"/>',
	&"mirror": '<path d="M12 3v18"/><path d="M8 7L3 12l5 5zM16 7l5 5-5 5z"/>',
	&"reset": '<path d="M3 12a9 9 0 109-9 9 9 0 00-6.4 2.6L3 8"/><path d="M3 3v5h5"/>',
	&"joint": '<circle cx="12" cy="12" r="3"/><path d="M5 19l5-5M14 10l5-5"/>',
	&"ground": '<path d="M12 3v11M8 10l4 4 4-4"/><path d="M3 19h18"/>',
	&"feet": '<path d="M4 17h6l2-3M14 17h6"/><path d="M3 20h18"/>',
	&"balance": '<path d="M12 3v18M7 21h10M5 7h14"/><path d="M5 7l-3 6h6zM19 7l-3 6h6z"/>',
	&"save": '<path d="M5 3h11l5 5v11a2 2 0 01-2 2H5a2 2 0 01-2-2V5a2 2 0 012-2z"/><path d="M7 3v5h8M7 21v-7h10v7"/>',
	&"open": '<path d="M3 7a2 2 0 012-2h4l2 2h8a2 2 0 012 2v9a2 2 0 01-2 2H5a2 2 0 01-2-2z"/>',
	&"first": '<path d="M6 5v14M18 5l-9 7 9 7z"/>',
	&"prev": '<path d="M15 5l-7 7 7 7"/>',
	&"play": '<path d="M7 4l13 8-13 8z" fill="currentColor"/>',
	&"next": '<path d="M9 5l7 7-7 7"/>',
	&"last": '<path d="M18 5v14M6 5l9 7-9 7z"/>',
	&"pk": '<path d="M14 12l5-5v10zM8 8l4 4-4 4-4-4z"/>',
	&"nk": '<path d="M10 12L5 7v10zM16 8l4 4-4 4-4-4z"/>',
	&"key": '<path d="M12 3l9 9-9 9-9-9z" fill="currentColor"/>',
	&"hold": '<path d="M3 12h18M3 8v8M21 8v8"/>',
	&"flag": '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>',
	&"frames": '<rect x="3" y="6" width="5" height="12" rx="1"/><rect x="10" y="6" width="5" height="12" rx="1"/><path d="M19 9v6M16 12h6"/>',
	&"bake": '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M9 5v14M15 5v14M3 12h18"/>',
	&"gear": '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1L7 17M17 7l2.1-2.1"/>',
	&"eye": '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
	&"bolt": '<path d="M13 2L4 14h7l-1 8 9-12h-7z"/>',
	&"chart": '<path d="M3 20h18M5 16l4-6 4 3 6-8"/>',
	&"warn": '<path d="M12 3l10 18H2z"/><path d="M12 10v5M12 18v.5"/>',
	&"roll": '<path d="M21 12a9 9 0 11-3-6.7"/><path d="M21 3v6h-6"/>',
	&"swap": '<path d="M7 4L3 8l4 4M3 8h14M17 12l4 4-4 4M21 16H7"/>',
	&"hands": '<rect x="4" y="10" width="6" height="8" rx="3"/><rect x="14" y="10" width="6" height="8" rx="3"/><path d="M2 14h20"/>',
	&"trash": '<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/>',
	&"check": '<path d="M4 12l5 5L20 6"/>',
	&"front": '<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M3 12h18"/>',	&"down": '<path d="M6 9l6 6 6-6"/>',
	&"pin": '<path d="M12 16v6M8 3h8l-1 6 3 4H6l3-4z"/>',
	&"layers": '<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 13l9 5 9-5"/>',
	&"hips": '<path d="M5 8h14l-2 6H7z"/><path d="M8 14l-2 7M16 14l2 7M12 3v5"/>',
	&"pause": '<path d="M7 4h3v16H7zM14 4h3v16h-3z" fill="currentColor"/>',
	&"contact_point": '<circle cx="12" cy="12" r="3" fill="currentColor"/><circle cx="12" cy="12" r="7"/>',
	&"contact_line": '<path d="M3 15h18"/><circle cx="3" cy="15" r="1.5" fill="currentColor"/><circle cx="21" cy="15" r="1.5" fill="currentColor"/><path d="M9 9v6M15 9v6"/>',
	&"contact_plane": '<path d="M2 16l6-6h14l-6 6z"/><path d="M5 19h14"/>',
	&"hold_flat": '<path d="M4 3v18"/><path d="M8 7h5v10H8zM13 8h4M13 11h5M13 14h4"/>',
	&"hold_grip": '<path d="M2 12h20"/><path d="M8 7a4 5 0 000 10h6a2 2 0 002-2V9a2 2 0 00-2-2z"/>',
	&"hold_auto": '<path d="M4 12a8 8 0 0114-5M20 12a8 8 0 01-14 5"/><path d="M18 3v4h-4M6 21v-4h4"/>',
	&"fold": '<path d="M9 6l6 6-6 6"/>',
	&"copy": '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V5a1 1 0 00-1-1H5a1 1 0 00-1 1v10a1 1 0 001 1h3"/>',
	&"paste": '<rect x="5" y="4" width="14" height="17" rx="2"/><path d="M9 4V2h6v2M9 10h6M9 14h6M9 18h3"/>',
	&"camera": '<path d="M3 8a2 2 0 012-2h9a2 2 0 012 2v8a2 2 0 01-2 2H5a2 2 0 01-2-2z"/><path d="M16 10l5-3v10l-5-3"/>',
	&"pilot": '<path d="M3 8a2 2 0 012-2h7a2 2 0 012 2v8a2 2 0 01-2 2H5a2 2 0 01-2-2z"/><path d="M14 10l4-2v8l-4-2"/><path d="M20 4l2 2-2 2M20 16l2 2-2 2"/>',
	&"follow": '<circle cx="17" cy="12" r="3" fill="currentColor"/><path d="M3 12h9M9 8l4 4-4 4"/>',
	&"look": '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="3" fill="currentColor"/><path d="M12 1v4M12 19v4M1 12h4M19 12h4"/>',
	&"rail": '<path d="M3 18c4-10 14-10 18 0"/><path d="M5 13l2 2M10 9l1 3M14 9l-1 3M19 13l-2 2"/>',
	&"shake": '<path d="M2 12l3-5 3 10 3-10 3 10 3-10 3 10 2-5"/>',
	&"letterbox": '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 8h18M3 16h18" stroke-width="3"/>',
	&"persp": '<path d="M2 12l9-6v12zM11 6l11-3v18l-11-3"/>',
	&"ortho": '<rect x="3" y="7" width="8" height="10"/><rect x="13" y="7" width="8" height="10"/>',
	&"fisheye": '<circle cx="12" cy="12" r="9"/><path d="M12 3c-4 4-4 14 0 18M12 3c4 4 4 14 0 18M3 12c4-3 14-3 18 0"/>',
	&"distance": '<path d="M3 12h18M7 8l-4 4 4 4M17 8l4 4-4 4"/><path d="M3 5v14M21 5v14"/>',
	&"actor": '<circle cx="8" cy="5" r="2"/><path d="M8 7v6M5 10h6M6 20l2-7 2 7"/><circle cx="17" cy="5" r="2"/><path d="M17 7v6M14 10h6M15 20l2-7 2 7"/>',
	&"cut": '<circle cx="6" cy="6" r="3"/><circle cx="6" cy="18" r="3"/><path d="M8.5 7.5L20 18M8.5 16.5L20 6"/>',
	&"blend": '<path d="M3 18h6l6-12h6"/><path d="M3 6h6l6 12h6" opacity="0.5"/>',
	&"slowmo": '<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2 2M10 2h4"/>',
	&"program": '<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M10 9l5 3-5 3z" fill="currentColor"/>',
	&"shutter": '<circle cx="12" cy="12" r="9"/><path d="M12 3l3 7M21 12l-7 3M12 21l-3-7M3 12l7-3M18.4 5.6L14 10M18.4 18.4L14 14M5.6 18.4L10 14M5.6 5.6L10 10"/>',
	&"filter": '<circle cx="9" cy="12" r="6"/><circle cx="15" cy="12" r="6"/>',
	&"onion": '<circle cx="12" cy="12" r="4" fill="currentColor"/><circle cx="7" cy="12" r="4" opacity="0.6"/><circle cx="17" cy="12" r="4" opacity="0.6"/>',
}

static var _cache: Dictionary[String, Texture2D] = {}


## Names of every icon.
static func get_names() -> Array[StringName]:
	return _BODIES.keys()


static func has_icon(name: StringName) -> bool:
	return _BODIES.has(name)


## The icon [param name] as a [param size]-pixel texture in [param colour]. Unknown names give an
## empty texture of that size and a warning, so a missing icon never breaks a screen.
static func get_icon(name: StringName, colour: Color, size: int) -> Texture2D:
	var cache_key: String = "%s|%s|%d" % [name, colour.to_html(), size]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var image: Image
	if _BODIES.has(name):
		var hex: String = "#" + colour.to_html(false)
		var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" opacity="%.3f">%s</svg>' % [hex, colour.a, _BODIES[name].replace("currentColor", hex)]
		image = Image.new()
		if image.load_svg_from_string(svg, size / 24.0) != OK:
			image = null
	else:
		push_warning("SFIcons: no icon named %s." % name)
	if image == null:
		image = Image.create_empty(maxi(size, 1), maxi(size, 1), false, Image.FORMAT_RGBA8)
	var texture := ImageTexture.create_from_image(image)
	_cache[cache_key] = texture
	return texture
