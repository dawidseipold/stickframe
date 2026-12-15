#pragma once
// Editor-only MuJoCo wrapper for Stickframe authoring physics (docs/PHYSICS.md "Engines").
// Spike for issue #56: load an MJCF, step it at a fixed frame rate with substeps,
// read body transforms in Godot space, hash the state for determinism checks.

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/transform3d.hpp>

struct mjModel_;
struct mjData_;

namespace godot {

class SFMujocoWorld : public RefCounted {
	GDCLASS(SFMujocoWorld, RefCounted)

public:
	SFMujocoWorld() = default;
	~SFMujocoWorld() override;

	static String get_mujoco_version();

	// Compiles an MJCF document. Returns OK or FAILED; see get_last_error().
	Error load_xml(const String &p_xml);
	bool is_loaded() const;
	String get_last_error() const;

	// Simulation runs in frames of 1 / frame_rate seconds, each split into substeps.
	void set_frame_rate(int p_frame_rate);
	int get_frame_rate() const;
	void set_substeps(int p_substeps);
	int get_substeps() const;
	double get_timestep() const;

	void reset();
	void step_frame();
	double get_time() const;

	int get_body_count() const;
	String get_body_name(int p_body) const;
	int get_body_parent(int p_body) const;
	// World transform of a body, converted from MuJoCo (z up) to Godot (y up).
	Transform3D get_body_transform(int p_body) const;
	Vector3 get_center_of_mass() const;
	double get_total_mass() const;

	PackedStringArray get_site_names() const;
	// Site positions in Godot space, in the order of get_site_names().
	PackedVector3Array get_site_positions() const;

	PackedStringArray get_actuator_names() const;
	void set_controls(const PackedFloat64Array &p_ctrl);
	PackedFloat64Array get_controls() const;
	// Actuator force divided by its force limit: the joint's effort (docs/PHYSICS.md §3).
	PackedFloat64Array get_actuator_efforts() const;
	// Joint position address in qpos for each actuator (hinges only).
	PackedInt32Array get_actuator_qpos_addresses() const;

	// Force limit of each actuator (N·m for hinge muscles).
	PackedFloat64Array get_actuator_force_limits() const;
	// Dof address in qvel for each actuator (hinges only).
	PackedInt32Array get_actuator_dof_addresses() const;
	int find_body(const String &p_name) const;
	double get_body_mass(int p_body) const;
	// Centre of mass of one body (not its subtree), Godot space.
	Vector3 get_body_center_of_mass(int p_body) const;
	// Velocity that moves qpos_a to qpos_b in dt (handles the root quaternion).
	PackedFloat64Array differentiate_qpos(const PackedFloat64Array &p_qpos_a, const PackedFloat64Array &p_qpos_b, double p_dt) const;

	// Sets the state and recomputes positions (no time step).
	void set_state(const PackedFloat64Array &p_qpos, const PackedFloat64Array &p_qvel);

	// Joint loads for a keyed frame (docs/PHYSICS.md §3): the generalized forces the muscles need to
	// hold qpos and produce qacc (gravity + inertia), without contacts, limits or damping. When the
	// root is a free joint and stance bodies are given, those bodies take the root's residual as one
	// minimum-norm wrench each, so stance legs carry the body above them. Returns one value per dof.
	PackedFloat64Array compute_loads(const PackedFloat64Array &p_qpos, const PackedFloat64Array &p_qvel,
			const PackedFloat64Array &p_qacc, const PackedInt32Array &p_stance_bodies);

	PackedFloat64Array get_qpos() const;
	PackedFloat64Array get_qvel() const;
	// 64-bit FNV-1a over time, qpos, qvel, act and ctrl, as 16 hex digits.
	String get_state_hash() const;

	// Native access for other classes of this extension (SFMujocoBalance).
	mjModel_ *native_model() const { return model; }
	mjData_ *native_data() const { return data; }

protected:
	static void _bind_methods();

private:
	void _free();
	void _apply_timestep();

	mjModel_ *model = nullptr;
	mjData_ *data = nullptr;
	mjData_ *scratch = nullptr; // compute_loads works here, never on the simulated state
	String last_error;
	int frame_rate = 60;
	int substeps = 10;
};

} // namespace godot
