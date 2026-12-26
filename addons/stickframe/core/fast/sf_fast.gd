@tool
class_name SFFast
extends RefCounted
## The effects' pixel loops in C++ (native/stickframe_fast), when the library is there. They give the
## same pixels as the GDScript loops they stand in for, which stay as the fallback and the reference.

## Off = always GDScript, to compare the two.
static var enabled: bool = true

static var _kernels: RefCounted
static var _looked: bool = false


static func is_available() -> bool:
	return enabled and kernels() != null


## The loops without a state of their own; safe to call from any thread.
static func kernels() -> RefCounted:
	if not _looked:
		_kernels = make()
		_looked = true
	return _kernels


## A new set of loops with its own grains (an ice attack), or null without the library.
static func make() -> RefCounted:
	return ClassDB.instantiate(&"SFFastKernels") if ClassDB.class_exists(&"SFFastKernels") else null


## [param colours] ([r, g, b] each) as bytes.
static func bytes(colours: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for c: Array in colours:
		out.append_array(PackedByteArray([c[0], c[1], c[2]]))
	return out


static func put(image: Image, data: PackedByteArray) -> void:
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)
