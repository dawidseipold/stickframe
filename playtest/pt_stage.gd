class_name PTStage
extends Node2D
## The test stage (#234): a floor between two walls, a high block with ledges to hang from and
## platforms to jump through. World space in stick pixels, Y down, the floor at 0.

const LEFT_WALL: float = -900.0
const RIGHT_WALL: float = 900.0
const WALL_HEIGHT: float = 700.0
## Solid block: left, right, top.
const BLOCK := Vector3(430.0, 640.0, -150.0)
## One-way platforms: left, right, height.
const PLATFORMS: Array[Vector3] = [
	Vector3(-560.0, -400.0, -62.0), Vector3(-330.0, -170.0, -118.0), Vector3(150.0, 290.0, -62.0),
]
const NONE: float = INF
## Feet this close to a surface stand on it.
const SNAP: float = 4.0

const SKY: Color = Color("#e9e7e2")
const FAR: Color = Color("#dcd9d2")
const SOLID: Color = Color("#8d8a86")
const EDGE: Color = Color("#5f5c59")
const GRID: float = 100.0


## Highest surface under [param at] at or below its height (solid ground and platforms), NONE never
## happens inside the walls. [param solid_only] looks through the platforms.
static func floor_under(at: Vector2, solid_only: bool = false) -> float:
	var best: float = 0.0
	if at.x > BLOCK.x and at.x < BLOCK.y and at.y <= BLOCK.z + SNAP:
		best = minf(best, BLOCK.z)
	if not solid_only:
		for p in PLATFORMS:
			if at.x > p.x and at.x < p.y and at.y <= p.z + SNAP:
				best = minf(best, p.z)
	return best


static func is_platform(at: Vector2) -> bool:
	for p in PLATFORMS:
		if at.x > p.x and at.x < p.y and absf(at.y - p.z) <= SNAP:
			return true
	return false


## X of the next solid face from [param at] in direction [param way] (feet at at.y).
static func wall_ahead(at: Vector2, way: int) -> float:
	var out: float = RIGHT_WALL if way > 0 else LEFT_WALL
	if at.y > BLOCK.z + SNAP:
		if way > 0 and at.x <= BLOCK.x + 1.0:
			out = BLOCK.x
		elif way < 0 and at.x >= BLOCK.y - 1.0:
			out = BLOCK.y
	return out


## The block's upper corner that faces [param at], for a body looking [param way].
static func ledge_near(at: Vector2, way: int, reach: Vector2) -> Vector2:
	var corner := Vector2(BLOCK.x if way > 0 else BLOCK.y, BLOCK.z)
	var ahead: float = (corner.x - at.x) * way
	if ahead > -2.0 and ahead < reach.x and absf(at.y - corner.y) < reach.y:
		return corner
	return Vector2(NONE, NONE)


## Ends of the ground [param at] stands on.
static func surface_ends(at: Vector2) -> Vector2:
	if absf(at.y - BLOCK.z) <= SNAP and at.x > BLOCK.x and at.x < BLOCK.y:
		return Vector2(BLOCK.x, BLOCK.y)
	for p in PLATFORMS:
		if absf(at.y - p.z) <= SNAP and at.x > p.x and at.x < p.y:
			return Vector2(p.x, p.y)
	return Vector2(LEFT_WALL - 100.0, RIGHT_WALL + 100.0)


func _draw() -> void:
	draw_rect(Rect2(-2000, -1500, 4000, 2500), SKY)
	var x: float = LEFT_WALL
	while x < RIGHT_WALL:
		draw_rect(Rect2(x, -WALL_HEIGHT, 1, WALL_HEIGHT), FAR)
		x += GRID
	_solid(Rect2(-2000, 0, 4000, 600))
	_solid(Rect2(-2000, -WALL_HEIGHT, 2000 + LEFT_WALL, WALL_HEIGHT + 600))
	_solid(Rect2(RIGHT_WALL, -WALL_HEIGHT, 2000, WALL_HEIGHT + 600))
	_solid(Rect2(BLOCK.x, BLOCK.z, BLOCK.y - BLOCK.x, -BLOCK.z))
	draw_rect(Rect2(LEFT_WALL, 0, RIGHT_WALL - LEFT_WALL, 2), EDGE)
	for p in PLATFORMS:
		draw_rect(Rect2(p.x, p.z, p.y - p.x, 4), SOLID)
		draw_rect(Rect2(p.x, p.z, p.y - p.x, 1), EDGE)


func _solid(rect: Rect2) -> void:
	draw_rect(rect, SOLID)
	draw_rect(rect, EDGE, false, 1.0)
