#include "sf_mujoco_balance.h"

#include <mujoco/mujoco.h>

#include <godot_cpp/core/class_db.hpp>

#include <algorithm>
#include <cmath>
#include <set>

namespace godot {

namespace {

constexpr double DEG = 3.14159265358979323846 / 180.0;
constexpr const char *SIDE[2] = { "l", "r" };

double smooth(double u) {
	u = std::min(1.0, std::max(0.0, u));
	return u * u * (3.0 - 2.0 * u);
}

double clampd(double v, double lo, double hi) {
	return std::min(hi, std::max(lo, v));
}

// MuJoCo (x, y, z) <-> Godot (x, z, -y), as in SFMujocoWorld.
Vector3 to_godot(const SFMujocoBalance::Vec3 &v) {
	return Vector3(real_t(v[0]), real_t(v[2]), real_t(-v[1]));
}

SFMujocoBalance::Vec3 from_godot(const Vector3 &v) {
	return { double(v.x), double(-v.z), double(v.y) };
}

using Vec2 = SFMujocoBalance::Vec2;

double cross(const Vec2 &o, const Vec2 &a, const Vec2 &b) {
	return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
}

// Convex hull, Andrew's monotone chain (same as the prototype).
std::vector<Vec2> hull(const std::vector<Vec2> &p_points) {
	std::set<Vec2> unique(p_points.begin(), p_points.end());
	std::vector<Vec2> P(unique.begin(), unique.end());
	if (P.size() < 3) {
		return P;
	}
	std::vector<Vec2> lo, up;
	for (const Vec2 &p : P) {
		while (lo.size() >= 2 && cross(lo[lo.size() - 2], lo.back(), p) <= 0) {
			lo.pop_back();
		}
		lo.push_back(p);
	}
	for (auto it = P.rbegin(); it != P.rend(); ++it) {
		while (up.size() >= 2 && cross(up[up.size() - 2], up.back(), *it) <= 0) {
			up.pop_back();
		}
		up.push_back(*it);
	}
	lo.pop_back();
	up.pop_back();
	lo.insert(lo.end(), up.begin(), up.end());
	return lo;
}

// Signed distance from c to the polygon edges, positive inside.
double margin(const std::vector<Vec2> &H, const Vec2 &c) {
	if (H.size() < 3) {
		return -1.0;
	}
	double best = 1e9;
	for (size_t i = 0; i < H.size(); ++i) {
		const Vec2 &a = H[i];
		const Vec2 &b = H[(i + 1) % H.size()];
		const double ex = b[0] - a[0], ey = b[1] - a[1];
		const double len = std::sqrt(ex * ex + ey * ey) + 1e-12;
		const double nx = -ey / len, ny = ex / len;
		best = std::min(best, (c[0] - a[0]) * nx + (c[1] - a[1]) * ny);
	}
	return best;
}

Vec2 mean(const std::vector<Vec2> &P) {
	Vec2 out{ 0.0, 0.0 };
	for (const Vec2 &p : P) {
		out[0] += p[0];
		out[1] += p[1];
	}
	out[0] /= double(P.size());
	out[1] /= double(P.size());
	return out;
}

} // namespace

SFMujocoBalance::~SFMujocoBalance() {
	if (scratch) {
		mj_deleteData(scratch);
	}
}

double SFMujocoBalance::param(const char *p_key, double p_default) const {
	return double(params.get(p_key, p_default));
}

int SFMujocoBalance::joint_id(const std::string &p_name) const {
	return joint_ids.at(p_name);
}

int SFMujocoBalance::qadr(const std::string &p_name) const {
	return m->jnt_qposadr[joint_id(p_name)];
}

int SFMujocoBalance::dadr(const std::string &p_name) const {
	return m->jnt_dofadr[joint_id(p_name)];
}

int SFMujocoBalance::act(const std::string &p_name) const {
	return act_ids.at(p_name);
}

Error SFMujocoBalance::setup(const Ref<SFMujocoWorld> &p_world, const Dictionary &p_params) {
	ERR_FAIL_COND_V(p_world.is_null() || !p_world->is_loaded(), ERR_UNCONFIGURED);
	world = p_world;
	params = p_params;
	m = world->native_model();
	d = world->native_data();
	if (scratch) {
		mj_deleteData(scratch);
	}
	scratch = mj_makeData(m);

	joints.clear();
	act_ids.clear();
	joint_ids.clear();
	for (int i = 0; i < m->nu; ++i) {
		const int j = m->actuator_trnid[2 * i];
		const std::string name = mj_id2name(m, mjOBJ_JOINT, j);
		joints.push_back(name);
		act_ids[name] = i;
		joint_ids[name] = j;
	}
	for (int s = 0; s < 2; ++s) {
		const std::string sd = SIDE[s];
		leg_dofs[s] = { "hip_y_" + sd, "hip_x_" + sd, "hip_z_" + sd, "knee_" + sd, "an_y_" + sd, "an_x_" + sd };
		for (const std::string &n : leg_dofs[s]) {
			ERR_FAIL_COND_V_MSG(!joint_ids.count(n), ERR_INVALID_DATA, String("SFMujocoBalance: missing joint ") + n.c_str());
		}
		foot_body[s] = mj_name2id(m, mjOBJ_BODY, ("foot_" + sd).c_str());
		foot_geom[s] = mj_name2id(m, mjOBJ_GEOM, ("foot_" + sd).c_str());
	}
	floor_geom = mj_name2id(m, mjOBJ_GEOM, "floor");
	pelvis = mj_name2id(m, mjOBJ_BODY, "pelvis");
	ERR_FAIL_COND_V(floor_geom < 0 || pelvis < 0 || foot_geom[0] < 0 || foot_geom[1] < 0, ERR_INVALID_DATA);
	gravity = -m->opt.gravity[2];
	control_every = std::max(1, int(param("control_every", 5)));
	set_wrist_damping();
	set_stance(0.12, 0.22, 0.05, Dictionary());
	return OK;
}

// ---------- Fighter ----------

double SFMujocoBalance::sword_inertia() {
	mj_forward(m, d);
	const int b = mj_name2id(m, mjOBJ_BODY, "sword");
	const int h = mj_name2id(m, mjOBJ_BODY, "hand_r");
	if (b < 0 || h < 0) {
		return 0.0;
	}
	const mjtNum *ax = d->xaxis + 3 * joint_id("wr_y_r");
	mjtNum r[3];
	mju_sub3(r, d->xipos + 3 * b, d->xpos + 3 * h);
	const mjtNum along = mju_dot3(r, ax);
	mjtNum rp[3] = { r[0] - ax[0] * along, r[1] - ax[1] * along, r[2] - ax[2] * along };
	// Ic = R diag(I) R^T, projected on the axis: sum_k I_k (R^T ax)_k^2
	const mjtNum *R = d->ximat + 9 * b;
	mjtNum local[3];
	mju_mulMatTVec3(local, R, ax);
	const mjtNum *I = m->body_inertia + 3 * b;
	const mjtNum ic = I[0] * local[0] * local[0] + I[1] * local[1] * local[1] + I[2] * local[2] * local[2];
	return ic + m->body_mass[b] * mju_dot3(rp, rp);
}

void SFMujocoBalance::set_wrist_damping() {
	const double I = sword_inertia();
	if (I <= 0.0) {
		return;
	}
	const double ratio = param("wobble_damping_ratio", 0.13);
	for (const char *n : { "wr_y_r", "wr_z_r" }) {
		const int a = act(n);
		const double kp = m->actuator_gainprm[a * mjNGAIN];
		m->actuator_biasprm[a * mjNBIAS + 2] = -2.0 * ratio * std::sqrt(kp * I);
	}
}

SFMujocoBalance::Vec3 SFMujocoBalance::site_pos(const char *p_name) const {
	const int s = mj_name2id(m, mjOBJ_SITE, p_name);
	return { d->site_xpos[3 * s], d->site_xpos[3 * s + 1], d->site_xpos[3 * s + 2] };
}

void SFMujocoBalance::set_pose(const Pose &p_q) {
	mj_resetData(m, d);
	for (const auto &[n, v] : p_q) {
		d->qpos[qadr(n)] = v * DEG;
	}
	mj_kinematics(m, d);
	const double lowest = std::min(site_pos("sole_l")[2], site_pos("sole_r")[2]);
	d->qpos[2] -= lowest;
	mj_forward(m, d);
}

SFMujocoBalance::Vec3 SFMujocoBalance::com() const {
	const mjtNum *c = d->subtree_com + 3 * pelvis;
	return { c[0], c[1], c[2] };
}

SFMujocoBalance::Vec3 SFMujocoBalance::com_vel() {
	mj_subtreeVel(m, d);
	const mjtNum *v = d->subtree_linvel + 3 * pelvis;
	return { v[0], v[1], v[2] };
}

std::array<SFMujocoBalance::Vec3, 4> SFMujocoBalance::foot_corners(int p_side) const {
	const int g = foot_geom[p_side];
	const mjtNum *c = d->geom_xpos + 3 * g;
	const mjtNum *R = d->geom_xmat + 9 * g;
	const mjtNum *size = m->geom_size + 3 * g;
	static const int signs[4][2] = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } };
	std::array<Vec3, 4> out;
	for (int k = 0; k < 4; ++k) {
		const mjtNum local[3] = { signs[k][0] * size[0], signs[k][1] * size[1], -size[2] };
		mjtNum world_offset[3];
		mju_mulMatVec3(world_offset, R, local);
		out[k] = { c[0] + world_offset[0], c[1] + world_offset[1], c[2] + world_offset[2] };
	}
	return out;
}

bool SFMujocoBalance::foot_contact(int p_side) const {
	for (int i = 0; i < d->ncon; ++i) {
		const mjContact &c = d->contact[i];
		if ((c.geom[0] == foot_geom[p_side] && c.geom[1] == floor_geom) || (c.geom[1] == foot_geom[p_side] && c.geom[0] == floor_geom)) {
			return true;
		}
	}
	return false;
}

void SFMujocoBalance::apply(const Pose &p_q, const std::vector<std::string> &p_ff_joints, const Pose &p_tau,
		const std::vector<std::string> &p_no_vff) {
	// Gravity torques only (no velocity terms: those would pump energy into the wobble).
	mju_copy(scratch->qpos, d->qpos, m->nq);
	mju_zero(scratch->qvel, m->nv);
	mj_kinematics(m, scratch);
	mj_comPos(m, scratch);
	mj_comVel(m, scratch);
	std::vector<mjtNum> grav(m->nv);
	mj_rne(m, scratch, 0, grav.data());
	const double dt = has_prev ? d->time - t_prev : 0.0;
	static const char *ff_groups[] = { "nk", "sp", "sh", "el", "wr" };
	for (const std::string &n : joints) {
		const int a = act(n);
		const double kp = m->actuator_gainprm[a * mjNGAIN];
		double tgt = p_q.at(n) * DEG;
		const double raw = tgt;
		const bool vff = std::find(p_no_vff.begin(), p_no_vff.end(), n) == p_no_vff.end();
		if (vff && has_prev && dt > 1e-9) {
			// Velocity feed-forward: the motor does not lag a moving target.
			const double qd = (tgt - prev_targets[n]) / dt;
			tgt = tgt + m->actuator_biasprm[a * mjNBIAS + 2] * -1.0 * qd / kp;
		}
		const std::string prefix = n.substr(0, n.find('_'));
		bool ff = std::find(p_ff_joints.begin(), p_ff_joints.end(), n) != p_ff_joints.end();
		for (const char *g : ff_groups) {
			ff = ff || prefix == g;
		}
		if (ff) {
			tgt += grav[dadr(n)] / kp;
		}
		auto it = p_tau.find(n);
		if (it != p_tau.end()) {
			tgt += it->second / kp;
		}
		d->ctrl[a] = tgt;
		prev_targets[n] = raw;
	}
	has_prev = true;
	t_prev = d->time;
}

SFMujocoBalance::Pose SFMujocoBalance::leg_ik(int p_side, const Vec3 &p_pelvis_pos, const double p_pelvis_quat[4],
		const Vec3 &p_ankle_target, double p_foot_yaw, int p_iters) {
	mju_copy(scratch->qpos, d->qpos, m->nq);
	for (int i = 0; i < 3; ++i) {
		scratch->qpos[i] = p_pelvis_pos[i];
	}
	for (int i = 0; i < 4; ++i) {
		scratch->qpos[3 + i] = p_pelvis_quat[i];
	}
	const std::string sd = SIDE[p_side];
	const int site = mj_name2id(m, mjOBJ_SITE, ("ankle_" + sd).c_str());
	const int body = foot_body[p_side];
	const std::vector<std::string> &names = leg_dofs[p_side];
	mjtNum qt[4];
	const mjtNum zaxis[3] = { 0, 0, 1 };
	mju_axisAngle2Quat(qt, zaxis, p_foot_yaw);
	std::vector<mjtNum> jp(3 * m->nv), jr(3 * m->nv);
	const int knee = qadr("knee_" + sd);
	scratch->qpos[knee] = std::max(scratch->qpos[knee], 15.0 * DEG); // never start from a straight knee
	for (int it = 0; it < p_iters; ++it) {
		mj_kinematics(m, scratch);
		mj_comPos(m, scratch);
		mjtNum ep[3];
		mju_sub3(ep, p_ankle_target.data(), scratch->site_xpos + 3 * site);
		mjtNum er[3];
		mju_subQuat(er, qt, scratch->xquat + 4 * body);
		if (mju_norm3(ep) < 1e-4 && mju_norm3(er) < 1e-3) {
			break;
		}
		mj_jacBody(m, scratch, jp.data(), jr.data(), body);
		mj_jacSite(m, scratch, jp.data(), nullptr, site);
		// J (6 x 6): rows position then rotation, columns the leg dofs.
		mjtNum J[36];
		for (int k = 0; k < 6; ++k) {
			const int dof = dadr(names[k]);
			for (int r = 0; r < 3; ++r) {
				J[r * 6 + k] = jp[size_t(r) * m->nv + dof];
				J[(r + 3) * 6 + k] = jr[size_t(r) * m->nv + dof];
			}
		}
		const mjtNum e[6] = { ep[0], ep[1], ep[2], 0.5 * er[0], 0.5 * er[1], 0.5 * er[2] };
		mjtNum A[36];
		for (int i = 0; i < 6; ++i) {
			for (int j = 0; j < 6; ++j) {
				mjtNum sum = 0;
				for (int k = 0; k < 6; ++k) {
					sum += J[i * 6 + k] * J[j * 6 + k];
				}
				A[i * 6 + j] = sum + (i == j ? 1e-4 : 0.0);
			}
		}
		mjtNum x[6];
		mju_cholFactor(A, 6, 0);
		mju_cholSolve(x, A, e, 6);
		for (int k = 0; k < 6; ++k) {
			mjtNum dq = 0;
			for (int i = 0; i < 6; ++i) {
				dq += J[i * 6 + k] * x[i];
			}
			const int j = joint_id(names[k]);
			const int a = m->jnt_qposadr[j];
			scratch->qpos[a] = clampd(scratch->qpos[a] + dq, m->jnt_range[2 * j], m->jnt_range[2 * j + 1]);
		}
	}
	Pose out;
	for (const std::string &n : names) {
		out[n] = scratch->qpos[qadr(n)] / DEG;
	}
	return out;
}

// ---------- Balance ----------

double SFMujocoBalance::height(const Vec2 &p_pxy) const {
	const double reach = 0.96 * (param("thigh", 0.44) + param("shin", 0.43));
	const double hw = param("hip_width", 0.18);
	double h = stand_height;
	for (int s = 0; s < 2; ++s) {
		if (!stance[s]) {
			continue;
		}
		const double hx = p_pxy[0], hy = p_pxy[1] + (s == 0 ? 1.0 : -1.0) * hw / 2.0;
		const double dx = plant[s][0] - hx, dy = plant[s][1] - hy;
		const double r = std::sqrt(dx * dx + dy * dy);
		if (r < reach) {
			h = std::min(h, plant[s][2] + std::sqrt(reach * reach - r * r) + 0.02);
		}
	}
	return h;
}

std::vector<Vec2> SFMujocoBalance::support() const {
	std::vector<Vec2> P;
	for (int s = 0; s < 2; ++s) {
		if (stance[s]) {
			for (const Vec3 &c : foot_corners(s)) {
				P.push_back({ c[0], c[1] });
			}
		}
	}
	return P;
}

double SFMujocoBalance::g_over_h(const Vec3 &p_c) const {
	return gravity / std::max(0.3, p_c[2]);
}

Vec2 SFMujocoBalance::capture_point() {
	const Vec3 c = com();
	const Vec3 v = com_vel();
	const double w = std::sqrt(g_over_h(c));
	const double look = param("capture_lookahead", 1.0);
	return { c[0] + look * v[0] / w, c[1] + look * v[1] / w };
}

Vec2 SFMujocoBalance::predict_xi(const Vec2 &p_xi, int p_stance, double p_t_left) const {
	// Linear inverted pendulum: in single support the capture point runs away from the stance foot.
	std::vector<Vec2> corners;
	for (const Vec3 &c : foot_corners(p_stance)) {
		corners.push_back({ c[0], c[1] });
	}
	const Vec2 cop = mean(corners);
	const double w = std::sqrt(g_over_h(com()));
	const double k = std::exp(w * std::max(0.0, p_t_left));
	return { cop[0] + (p_xi[0] - cop[0]) * k, cop[1] + (p_xi[1] - cop[1]) * k };
}

SFMujocoBalance::Vec3 SFMujocoBalance::step_target(int p_swing, const Vec2 &p_xi, const Vec2 &p_cen, double p_t_left) {
	const int st = 1 - p_swing;
	const Vec2 xi = predict_xi(p_xi, st, p_t_left);
	const double dx = xi[0] - p_cen[0], dy = xi[1] - p_cen[1];
	const double n = std::sqrt(dx * dx + dy * dy);
	const double ux = n > 1e-6 ? dx / n : 0.0, uy = n > 1e-6 ? dy / n : 0.0;
	const double overshoot = param("step_overshoot", 0.06);
	Vec2 target{ xi[0] + overshoot * ux, xi[1] + overshoot * uy };
	// Keep a minimum stance width on the swing foot's side (no crossing over).
	const double side = p_swing == 0 ? 1.0 : -1.0;
	const double min_w = param("step_min_width", 0.16), max_w = param("step_max_width", 9.0);
	if (side * (target[1] - plant[st][1]) < min_w) {
		target[1] = plant[st][1] + side * min_w;
	}
	if (side * (target[1] - plant[st][1]) > max_w) {
		target[1] = plant[st][1] + side * max_w;
	}
	const double sx = target[0] - plant[p_swing][0], sy = target[1] - plant[p_swing][1];
	const double L = std::sqrt(sx * sx + sy * sy);
	const double max_len = param("step_max_length", 0.55);
	if (L > max_len) {
		target = { plant[p_swing][0] + sx / L * max_len, plant[p_swing][1] + sy / L * max_len };
	}
	return { target[0], target[1], plant[p_swing][2] };
}

void SFMujocoBalance::plan_step(double p_t, const Vec2 &p_xi, const std::vector<Vec2> &p_support) {
	const Vec2 cen = mean(p_support);
	const double dx = p_xi[0] - cen[0], dy = p_xi[1] - cen[1];
	const double n = std::sqrt(dx * dx + dy * dy);
	if (n < 1e-6) {
		return;
	}
	const double ux = dx / n, uy = dy / n;
	// Lateral fall: the foot on that side steps out; forward/back: the trailing foot steps through.
	int sw;
	if (std::abs(uy) > std::abs(ux)) {
		sw = uy > 0 ? 0 : 1;
	} else {
		const double a0 = plant[0][0] * ux + plant[0][1] * uy;
		const double a1 = plant[1][0] * ux + plant[1][1] * uy;
		sw = a1 < a0 ? 1 : 0;
	}
	swing.active = true;
	swing.side = sw;
	swing.planned = false;
	swing.t0 = p_t;
	swing.p0 = plant[sw];
	swing.pT = step_target(sw, p_xi, cen, param("step_duration", 0.18));
	stance[sw] = false;
	steps.push_back({ p_t, sw, swing.p0, swing.pT });
}

void SFMujocoBalance::control(double p_t) {
	Pose q;
	for (const std::string &n : joints) {
		q[n] = 0.0;
	}
	for (const auto &[n, v] : upper) {
		if (q.count(n)) {
			q[n] = v;
		}
	}
	// The forearm helps the weak wrist: when the blade lags its key, the elbow turns to carry it back.
	if (q.count("wr_y_r") && q.count("el_r")) {
		const double e = q["wr_y_r"] - d->qpos[qadr("wr_y_r")] / DEG;
		const double cap = param("arm_assist_max", 70.0);
		q["el_r"] += clampd(param("arm_assist", 0.6) * e, -cap, cap);
	}
	const Vec3 c = com();
	const Vec2 xi = capture_point();
	std::vector<Vec2> P = support();
	std::vector<Vec2> H = P.size() >= 3 ? hull(P) : std::vector<Vec2>();
	Vec2 cen = P.empty() ? Vec2{ c[0], c[1] } : mean(P);
	const double mg = H.empty() ? -1.0 : margin(H, xi);
	last_xi = xi;
	last_margin = mg;
	const bool active = p_t >= param("reaction_delay", 0.12);
	// Planned steps first (the animator's or the anticipation's), then the reflex. A planned step
	// is voluntary: like a person, the body first moves its weight over the stance foot (shift),
	// only then lifts the other foot, and the stance leg keeps balancing during the swing.
	if (!swing.active && !shifting && !planned_steps.empty() && p_t >= planned_steps.front().start) {
		shift_step = planned_steps.front();
		planned_steps.erase(planned_steps.begin());
		shifting = true;
		shift_t0 = p_t;
	}
	if (shifting && p_t - shift_t0 >= param("plan_shift_time", 0.25)) {
		shifting = false;
		const Planned ps = shift_step;
		swing.active = true;
		swing.planned = true;
		swing.side = ps.side;
		swing.t0 = p_t;
		swing.p0 = plant[ps.side];
		swing.pT = { plant[ps.side][0] + ps.forward, plant[ps.side][1], plant[ps.side][2] };
		stance[ps.side] = false;
		steps.push_back({ p_t, ps.side, swing.p0, swing.pT, true });
		P = support();
		cen = mean(P);
	}
	if (shifting) {
		// Weight over the stance foot: its centre becomes the balance target.
		std::vector<Vec2> foot;
		for (const Vec3 &corner : foot_corners(1 - shift_step.side)) {
			foot.push_back({ corner[0], corner[1] });
		}
		const Vec2 fc = mean(foot);
		const double u = param("plan_shift_share", 0.6) * smooth(std::min(1.0, (p_t - shift_t0) / param("plan_shift_time", 0.25)));
		cen = { cen[0] + (fc[0] - cen[0]) * u, cen[1] + (fc[1] - cen[1]) * u };
	}
	if (active && !swing.active && p_t - last_touch > param("step_cooldown", 0.08) && mg < param("comfort_margin", 0.0)) {
		shifting = false; // a real loss of balance wins over the planned step
		plan_step(p_t, xi, P);
		P = support();
		cen = mean(P);
	}
	Vec2 err = active ? Vec2{ xi[0] - cen[0], xi[1] - cen[1] } : Vec2{ 0.0, 0.0 };
	if (swing.active) {
		// While a reflex step runs the stance leg does not fight the fall; during a planned step it may.
		const double k = swing.planned ? param("plan_swing_feedback", 1.0) : param("step_stance_feedback", 0.0);
		err = { err[0] * k, err[1] * k };
	}
	// Pelvis target: pushed a little towards the support centre (hip strategy), capped; during a step
	// the stance leg only holds height and posture.
	Vec2 goal = swing.active && !(swing.planned && param("plan_swing_hip", 1.0) > 0.5) ? Vec2{ d->qpos[0], d->qpos[1] } : Vec2{ cen[0] + (d->qpos[0] - c[0]), cen[1] + (d->qpos[1] - c[1]) };
	Vec2 off{ goal[0] - d->qpos[0], goal[1] - d->qpos[1] };
	const double nrm = std::sqrt(off[0] * off[0] + off[1] * off[1]);
	const double cap = param("pelvis_reach", 0.1);
	if (nrm > cap) {
		off = { off[0] * cap / nrm, off[1] * cap / nrm };
	}
	const Vec3 ppos{ d->qpos[0] + off[0], d->qpos[1] + off[1], height({ d->qpos[0] + off[0], d->qpos[1] + off[1] }) };
	// Keep the current yaw, remove tilt.
	const double w = d->qpos[3], x = d->qpos[4], y = d->qpos[5], z = d->qpos[6];
	const double yaw = std::atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z));
	mjtNum pq[4];
	const mjtNum zaxis[3] = { 0, 0, 1 };
	mju_axisAngle2Quat(pq, zaxis, yaw);
	const double duration = param("step_duration", 0.18);
	for (int s = 0; s < 2; ++s) {
		Pose legs;
		if (!stance[s]) {
			const double u = (p_t - swing.t0) / duration;
			if (!swing.planned && u < param("step_retarget_until", 0.6)) {
				swing.pT = step_target(s, xi, cen, (1 - u) * duration);
				steps.back().to = swing.pT;
			}
			Vec3 p;
			for (int i = 0; i < 3; ++i) {
				p[i] = swing.p0[i] + (swing.pT[i] - swing.p0[i]) * smooth(u);
			}
			p[2] += param("step_lift", 0.1) * std::sin(3.14159265358979323846 * std::min(1.0, u));
			if (u >= 1) {
				p[2] -= 0.02; // press down until contact
			}
			// The swing foot goes to a world point, so solve from where the pelvis really is.
			legs = leg_ik(s, { d->qpos[0], d->qpos[1], d->qpos[2] }, d->qpos + 3, p, yaw);
		} else {
			const double upright[4] = { pq[0], pq[1], pq[2], pq[3] };
			legs = leg_ik(s, ppos, upright, plant[s], 0.0);
		}
		for (const auto &[n, v] : legs) {
			q[n] = v;
		}
	}
	// Ankle strategy, sagittal and lateral.
	for (int s = 0; s < 2; ++s) {
		if (stance[s]) {
			const std::string sd = SIDE[s];
			q["an_y_" + sd] -= param("ankle_gain", 45.0) * err[0];
			q["an_x_" + sd] += param("ankle_gain_lat", -45.0) * err[1] * (s == 0 ? 1.0 : -1.0);
		}
	}
	// Virtual force on the pelvis through the stance legs: push the centre of mass back over the support.
	std::vector<int> standing;
	for (int s = 0; s < 2; ++s) {
		if (stance[s]) {
			standing.push_back(s);
		}
	}
	Pose tau;
	if (active && !standing.empty()) {
		double M = 0.0;
		for (int b = 0; b < m->nbody; ++b) {
			M += m->body_mass[b];
		}
		const double w2 = g_over_h(c);
		const double fg = param("force_gain", 1.0);
		const double F[3] = { -M * w2 * fg * err[0], -M * w2 * fg * err[1], 0.0 };
		std::vector<mjtNum> jp(3 * m->nv);
		for (int s : standing) {
			const int site = mj_name2id(m, mjOBJ_SITE, (std::string("ankle_") + SIDE[s]).c_str());
			mj_jacSite(m, d, jp.data(), nullptr, site);
			for (int k = 0; k < 4; ++k) {
				const std::string &n = leg_dofs[s][k];
				const int dof = dadr(n);
				double dot = 0.0;
				for (int r = 0; r < 3; ++r) {
					dot += jp[size_t(r) * m->nv + dof] * F[r] / double(standing.size());
				}
				tau[n] = -dot;
			}
		}
	}
	const double trunk_gain = param("trunk_gain", 0.0);
	q["sp_y"] += trunk_gain * err[0];
	q["sp_x"] += trunk_gain * err[1];
	// Touchdown.
	if (swing.active) {
		const int s = swing.side;
		const double u = (p_t - swing.t0) / duration;
		if (u >= 1 && (foot_contact(s) || u > 1.6)) {
			stance[s] = true;
			plant[s] = site_pos(s == 0 ? "ankle_l" : "ankle_r");
			plant[s][2] = swing.p0[2];
			swing.active = false;
			last_touch = p_t;
		}
	}
	// Keep the pelvis upright: a torque on it made by the stance hips (SIMBICON-style).
	if (!standing.empty()) {
		mjtNum qd[3];
		mju_subQuat(qd, pq, d->qpos + 3);
		const mjtNum *R = d->xmat + 9 * pelvis;
		mjtNum err_w[3], omega[3];
		mju_mulMatVec3(err_w, R, qd);
		mju_mulMatVec3(omega, R, d->qvel + 3);
		const double kp = param("posture_kp", 200.0), kd = param("posture_kd", 350.0);
		mjtNum Tq[3];
		for (int i = 0; i < 3; ++i) {
			Tq[i] = kp * err_w[i] - kd * omega[i];
		}
		Tq[2] *= 0.3;
		for (int s : standing) {
			for (int k = 0; k < 3; ++k) {
				const std::string &n = leg_dofs[s][k];
				const mjtNum *ax = d->xaxis + 3 * joint_id(n);
				tau[n] = (tau.count(n) ? tau[n] : 0.0) - mju_dot3(ax, Tq) / double(standing.size());
			}
		}
	}
	std::vector<std::string> stance_joints;
	for (int s = 0; s < 2; ++s) {
		if (stance[s]) {
			stance_joints.insert(stance_joints.end(), leg_dofs[s].begin(), leg_dofs[s].end());
		}
	}
	std::vector<std::string> ff_joints;
	if (swing.active) {
		ff_joints = leg_dofs[swing.side];
	}
	apply(q, ff_joints, tau, stance_joints);
}

// ---------- API ----------

void SFMujocoBalance::set_stance(double p_front, double p_width, double p_drop, const Dictionary &p_upper) {
	ERR_FAIL_NULL(m);
	set_pose({});
	const double z0 = d->qpos[2];
	const Vec3 ppos{ 0.0, 0.0, z0 - p_drop };
	const double identity[4] = { 1, 0, 0, 0 };
	Pose q;
	for (int s = 0; s < 2; ++s) {
		Vec3 a = site_pos(s == 0 ? "ankle_l" : "ankle_r");
		a[0] = s == 0 ? p_front : -p_front;
		a[1] = s == 0 ? p_width / 2 : -p_width / 2;
		for (const auto &[n, v] : leg_ik(s, ppos, identity, a, 0.0)) {
			q[n] = v;
		}
	}
	upper.clear();
	const Array keys = p_upper.keys();
	for (int i = 0; i < keys.size(); ++i) {
		const std::string n = String(keys[i]).utf8().get_data();
		upper[n] = double(p_upper[keys[i]]);
		q[n] = upper[n];
	}
	set_pose(q);
	Pose full;
	for (const std::string &n : joints) {
		full[n] = q.count(n) ? q[n] : 0.0;
	}
	has_prev = false;
	apply(full, {}, {}, {});
	// Balance state.
	mj_forward(m, d);
	for (int s = 0; s < 2; ++s) {
		plant[s] = site_pos(s == 0 ? "ankle_l" : "ankle_r");
		stance[s] = true;
	}
	swing = Swing();
	last_touch = -1.0;
	stand_height = d->qpos[2] - param("height_drop", 0.0);
	steps.clear();
	pushes.clear();
	planned_steps.clear();
	shifting = false;
	substep_counter = 0;
}

void SFMujocoBalance::set_upper(const Dictionary &p_upper) {
	upper.clear();
	const Array keys = p_upper.keys();
	for (int i = 0; i < keys.size(); ++i) {
		upper[String(keys[i]).utf8().get_data()] = double(p_upper[keys[i]]);
	}
}

void SFMujocoBalance::push(const String &p_body, const Vector3 &p_force, double p_start, double p_duration) {
	ERR_FAIL_NULL(m);
	Push p;
	p.body = mj_name2id(m, mjOBJ_BODY, p_body.utf8().get_data());
	ERR_FAIL_COND_MSG(p.body < 0, "SFMujocoBalance.push: no body " + p_body);
	p.force = from_godot(p_force);
	p.start = p_start;
	p.duration = p_duration;
	pushes.push_back(p);
}

void SFMujocoBalance::plan_step_forward(const String &p_side, double p_forward, double p_start) {
	ERR_FAIL_COND_MSG(p_side != "l" && p_side != "r", "SFMujocoBalance.plan_step_forward: side is \"l\" or \"r\"");
	planned_steps.push_back({ p_side == "l" ? 0 : 1, p_forward, p_start });
	std::stable_sort(planned_steps.begin(), planned_steps.end(), [](const Planned &a, const Planned &b) { return a.start < b.start; });
}

void SFMujocoBalance::step_frame() {
	ERR_FAIL_NULL(m);
	for (int k = 0; k < world->get_substeps(); ++k) {
		const double t = d->time;
		for (const Push &p : pushes) {
			const bool on = p.start <= t && t < p.start + p.duration;
			for (int i = 0; i < 3; ++i) {
				d->xfrc_applied[6 * p.body + i] = 0.0;
			}
			if (on) {
				for (int i = 0; i < 3; ++i) {
					d->xfrc_applied[6 * p.body + i] = p.force[i];
				}
			}
		}
		if (substep_counter % control_every == 0) {
			control(t);
		}
		++substep_counter;
		mj_step(m, d);
	}
}

Array SFMujocoBalance::get_steps() const {
	Array out;
	for (const Step &s : steps) {
		Dictionary e;
		e["time"] = s.t;
		e["side"] = SIDE[s.side];
		e["from"] = to_godot(s.from);
		e["to"] = to_godot(s.to);
		e["planned"] = s.planned;
		out.push_back(e);
	}
	return out;
}

Vector3 SFMujocoBalance::get_capture_point() const {
	return to_godot({ last_xi[0], last_xi[1], 0.0 });
}

double SFMujocoBalance::get_support_margin() const {
	return last_margin;
}

bool SFMujocoBalance::is_foot_planted(const String &p_side) const {
	return p_side == "l" ? stance[0] : stance[1];
}

void SFMujocoBalance::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "world", "params"), &SFMujocoBalance::setup);
	ClassDB::bind_method(D_METHOD("set_stance", "front", "width", "drop", "upper"), &SFMujocoBalance::set_stance);
	ClassDB::bind_method(D_METHOD("set_upper", "upper"), &SFMujocoBalance::set_upper);
	ClassDB::bind_method(D_METHOD("push", "body", "force", "start", "duration"), &SFMujocoBalance::push);
	ClassDB::bind_method(D_METHOD("plan_step_forward", "side", "forward", "start"), &SFMujocoBalance::plan_step_forward);
	ClassDB::bind_method(D_METHOD("step_frame"), &SFMujocoBalance::step_frame);
	ClassDB::bind_method(D_METHOD("get_steps"), &SFMujocoBalance::get_steps);
	ClassDB::bind_method(D_METHOD("get_capture_point"), &SFMujocoBalance::get_capture_point);
	ClassDB::bind_method(D_METHOD("get_support_margin"), &SFMujocoBalance::get_support_margin);
	ClassDB::bind_method(D_METHOD("is_foot_planted", "side"), &SFMujocoBalance::is_foot_planted);
}

} // namespace godot
