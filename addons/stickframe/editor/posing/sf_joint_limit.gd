@tool
class_name SFJointLimit
extends Resource
## How far one joint turns (#93), in degrees, for a bone of the right side or the middle (the left
## side is mirrored). The joint's turn on top of its rest is split into a twist about the bone's own
## length and a swing of the bone, and the swing into two parts:
## - [member bend]: about the body's side axis (+Z, right), the bend you see from the side view.
##   Positive turns a bone that hangs down forwards (a thigh lifting, a hand coming forward) and a
##   bone pointing up backwards (the back arching).
## - [member side]: about the axis across the bone and the bend axis. Positive moves a hanging bone
##   of the right side outwards (abduction) and a bone pointing up to the right.
## - [member twist]: about the bone itself.

@export var bend: Vector2 = Vector2(-180, 180)
@export var side: Vector2 = Vector2(-180, 180)
@export var twist: Vector2 = Vector2(-180, 180)


static func make(p_bend: Vector2, p_side: Vector2, p_twist: Vector2) -> SFJointLimit:
	var limit := SFJointLimit.new()
	limit.bend = p_bend
	limit.side = p_side
	limit.twist = p_twist
	return limit
