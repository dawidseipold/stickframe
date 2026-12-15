#include "sf_mujoco_balance.h"
#include "sf_mujoco_world.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void initialize_stickframe_mujoco(ModuleInitializationLevel p_level) {
	// Registered at scene level so headless tests (--script) can create worlds. The library is
	// still editor-only: the .gdextension lists editor builds only, so exported games never load it.
	if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	GDREGISTER_CLASS(SFMujocoWorld);
	GDREGISTER_CLASS(SFMujocoBalance);
}

static void uninitialize_stickframe_mujoco(ModuleInitializationLevel p_level) {
}

extern "C" {
GDExtensionBool GDE_EXPORT stickframe_mujoco_init(GDExtensionInterfaceGetProcAddress p_get_proc_address,
		const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(initialize_stickframe_mujoco);
	init_obj.register_terminator(uninitialize_stickframe_mujoco);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
}
