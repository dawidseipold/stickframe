@tool
class_name SFCameraState
extends RefCounted
## What one camera shows on one tick (docs/CAMERA_DIRECTOR.md §2): solved by [SFCameraSolver],
## shown by [method SFCamera.apply_state].

var transform: Transform3D = Transform3D.IDENTITY
var projection: SFCameraData.ProjectionKind = SFCameraData.ProjectionKind.PERSPECTIVE
var fov: float = 40.0
var size: float = 3.0
var fisheye: float = 0.0
var letterbox: float = 0.0
