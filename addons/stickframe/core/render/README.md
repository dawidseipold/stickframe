# render

Stylised render: palette, light, pixelation (docs/RENDERING.md).

- `sf_pixel_view.gd`: `SFPixelView`, renders one character in the pixel look from a followed camera; `get_texture()` is the result in art pixels.
- `sf_pixel_look.gd`: `SFPixelLook`, pixel density, supersampling, colour steps and the light.
- `sf_camera.gd`: `SFCamera`, a camera with its own pixel scale (#24) that shows a solved scene camera (`apply_state`, #35).
- `sf_camera_solver.gd`, `sf_camera_state.gd`: `SFCameraSolver` turns an `SFCameraData` into an `SFCameraState` per tick (keys, rail, follow, look-at, shake).
- `sf_shot_solver.gd`: `SFShotSolver`, the edited picture (shot on, transitions) and the time track's shown times (#36).
- `sf_fisheye.gdshader`: the lens post pass (fisheye, whip smear, smash flash).
- `sf_film.gd`, `sf_film.gdshader`: `SFFilm`, a camera's film filters and the scene's shutter as one screen pass (#37).
- `sf_palette.gd`: `SFPalette`, a character's ramp, item and eye colours, and the mirror-match negative.
- `sf_pixel_light.gdshader` (light pass) and `sf_pixel_post.gdshader` (pixel pass).

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).
