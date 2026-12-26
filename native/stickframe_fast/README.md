# stickframe_fast

The pixel loops of the stick model's effects in C++ (#236): weapon trails, smears, v44 flames, drawn fire (blaze), bolts, and the ice attacks' crystals, grains and rasteriser. They are the GDScript loops of `core/stick/`, `core/fx/sf_ice_sim.gd` and `sf_ice_crystal.gd` ported number for number, so they draw the same pixels, 10 to 40 times faster, and can run on any thread.

- `SFFast` (`addons/stickframe/core/fast/`) finds the library. Without one for a platform the GDScript loops run instead; they stay as the reference (`SFFast.enabled = false`). `tests/test_stick.gd` compares both.
- Change a look in GDScript **and** here, or the two differ.
- Built against Godot's plain C interface (4.4 and later), no godot-cpp. `./build.sh` makes the Linux and the Windows library (`g++`, `x86_64-w64-mingw32-g++-posix`); both are in git, so nobody has to build anything.
