#pragma once
// Automatic stabilisation (docs/PHYSICS.md §4, issue #54): standing balance with a step reflex on
// top of keyed upper-body poses. C++ port of tools/physics_proto/ctrl.py (Fighter + Balance, PR #60):
// legs by IK (planted feet stay put, the pelvis is pulled over the support), ankle and hip strategy,
// a virtual force through the stance legs, and a step when the capture point leaves the support.
// Works on the humanoid of SFMujocoModelBuilder (same joint, body, site and geom names).

#include "sf_mujoco_world.h"

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include <array>
#include <string>
#include <unordered_map>
#include <vector>

namespace godot {

class SFMujocoBalance : public RefCounted {
	GDCLASS(SFMujocoBalance, RefCounted)

public:
	using Vec2 = std::array<double, 2>;
	using Vec3 = std::array<double, 3>;
	using Pose = std::unordered_map<std::string, double>; // joint name -> degrees

	SFMujocoBalance() = default;
	~SFMujocoBalance() override;

	// Binds a loaded world. params: flat dictionary of tunables (SFStabiliserTuning.to_params()).
	Error setup(const Ref<SFMujocoWorld> &p_world, const Dictionary &p_params);
	// Puts the fighter in a stance: front foot (left) [front] m ahead, feet [width] m apart, pelvis
	// [drop] m lower, upper body in [upper] (degrees per joint). Feet on the floor, time 0.
	void set_stance(double p_front, double p_width, double p_drop, const Dictionary &p_upper);
	// Keyed upper-body pose (degrees per joint) the controller follows from now on.
	void set_upper(const Dictionary &p_upper);
	// An outside force on a body, Godot frame, from [start] for [duration] seconds of sim time.
	void push(const String &p_body, const Vector3 &p_force, double p_start, double p_duration);
	// A planned (voluntary) step: foot [side] ("l"/"r") moves [forward] m along the facing direction,
	// starting at [start] s of sim time (or as soon as no other step is running). It keeps its target:
	// unlike reflex steps it is not re-aimed at the capture point.
	void plan_step_forward(const String &p_side, double p_forward, double p_start);
	// One frame of the world (its substeps), the controller runs every control_every substeps.
	void step_frame();

	// Steps taken: { time, side ("l"/"r"), from, to } with positions in the Godot frame.
	Array get_steps() const;
	Vector3 get_capture_point() const;
	double get_support_margin() const;
	bool is_foot_planted(const String &p_side) const;

protected:
	static void _bind_methods();

private:
	struct Swing {
		bool active = false;
		int side = 0;
		double t0 = 0.0;
		Vec3 p0{};
		Vec3 pT{};
		bool planned = false;
	};
	struct Planned {
		int side;
		double forward;
		double start;
	};
	struct Step {
		double t;
		int side;
		Vec3 from;
		Vec3 to;
		bool planned = false;
	};
	struct Push {
		int body = -1;
		Vec3 force{};
		double start = 0.0;
		double duration = 0.0;
	};

	double param(const char *p_key, double p_default) const;
	int joint_id(const std::string &p_name) const;
	int qadr(const std::string &p_name) const;
	int dadr(const std::string &p_name) const;
	int act(const std::string &p_name) const;

	// Fighter
	double sword_inertia();
	void set_wrist_damping();
	void set_pose(const Pose &p_q);
	Vec3 com() const;
	Vec3 com_vel();
	std::array<Vec3, 4> foot_corners(int p_side) const;
	bool foot_contact(int p_side) const;
	void apply(const Pose &p_q, const std::vector<std::string> &p_ff_joints, const Pose &p_tau,
			const std::vector<std::string> &p_no_vff);
	Pose leg_ik(int p_side, const Vec3 &p_pelvis_pos, const double p_pelvis_quat[4], const Vec3 &p_ankle_target,
			double p_foot_yaw, int p_iters = 10);
	Vec3 site_pos(const char *p_name) const;

	// Balance
	double height(const Vec2 &p_pxy) const;
	std::vector<Vec2> support() const;
	Vec2 capture_point();
	double g_over_h(const Vec3 &p_c) const;
	Vec2 predict_xi(const Vec2 &p_xi, int p_stance, double p_t_left) const;
	Vec3 step_target(int p_swing, const Vec2 &p_xi, const Vec2 &p_cen, double p_t_left);
	void plan_step(double p_t, const Vec2 &p_xi, const std::vector<Vec2> &p_support);
	void control(double p_t);

	Ref<SFMujocoWorld> world;
	mjModel_ *m = nullptr;
	mjData_ *d = nullptr;
	mjData_ *scratch = nullptr;
	Dictionary params;

	std::vector<std::string> joints;
	std::unordered_map<std::string, int> act_ids;
	std::unordered_map<std::string, int> joint_ids;
	std::array<std::vector<std::string>, 2> leg_dofs;
	std::array<int, 2> foot_body{};
	std::array<int, 2> foot_geom{};
	int floor_geom = -1;
	int pelvis = -1;
	double gravity = 9.81;
	int control_every = 5;
	int substep_counter = 0;

	Pose upper;
	Pose prev_targets;
	bool has_prev = false;
	double t_prev = 0.0;

	std::array<Vec3, 2> plant{};
	std::array<bool, 2> stance{ { true, true } };
	Swing swing;
	double last_touch = -1.0;
	double stand_height = 0.0;
	std::vector<Step> steps;
	std::vector<Push> pushes;
	std::vector<Planned> planned_steps;
	// A planned step first moves the weight over the stance foot (shift), then lifts the foot.
	bool shifting = false;
	double shift_t0 = 0.0;
	Planned shift_step{};
	Vec2 last_xi{};
	double last_margin = 0.0;
};

} // namespace godot
