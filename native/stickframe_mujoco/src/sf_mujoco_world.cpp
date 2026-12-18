#include "sf_mujoco_world.h"

#include <mujoco/mujoco.h>

#include <godot_cpp/core/class_db.hpp>

#include <cstdint>
#include <cstring>
#include <vector>

namespace godot {

namespace {

// MuJoCo: x forward, y left, z up. Godot: y up, -z forward by convention, but
// Stickframe keeps x as the character's facing axis, so: (x, y, z) -> (x, z, -y).
Vector3 to_godot(const mjtNum *v) {
	return Vector3(real_t(v[0]), real_t(v[2]), real_t(-v[1]));
}

void fnv1a(uint64_t &h, const void *bytes, size_t size) {
	const uint8_t *p = static_cast<const uint8_t *>(bytes);
	for (size_t i = 0; i < size; ++i) {
		h ^= p[i];
		h *= 1099511628211ULL;
	}
}

} // namespace

SFMujocoWorld::~SFMujocoWorld() {
	_free();
}

void SFMujocoWorld::_free() {
	if (scratch) {
		mj_deleteData(scratch);
		scratch = nullptr;
	}
	if (data) {
		mj_deleteData(data);
		data = nullptr;
	}
	if (model) {
		mj_deleteModel(model);
		model = nullptr;
	}
}

String SFMujocoWorld::get_mujoco_version() {
	return String(mj_versionString());
}

Error SFMujocoWorld::load_xml(const String &p_xml) {
	_free();
	last_error = String();
	char error[1024] = { 0 };
	CharString utf8 = p_xml.utf8();
	mjSpec *spec = mj_parseXMLString(utf8.get_data(), nullptr, error, sizeof(error));
	if (!spec) {
		last_error = String::utf8(error);
		return FAILED;
	}
	model = mj_compile(spec, nullptr);
	if (!model) {
		last_error = String::utf8(mjs_getError(spec));
		mj_deleteSpec(spec);
		return FAILED;
	}
	mj_deleteSpec(spec);
	data = mj_makeData(model);
	scratch = mj_makeData(model);
	_apply_timestep();
	mj_forward(model, data);
	return OK;
}

bool SFMujocoWorld::is_loaded() const {
	return model != nullptr;
}

String SFMujocoWorld::get_last_error() const {
	return last_error;
}

void SFMujocoWorld::set_frame_rate(int p_frame_rate) {
	ERR_FAIL_COND(p_frame_rate < 1);
	frame_rate = p_frame_rate;
	_apply_timestep();
}

int SFMujocoWorld::get_frame_rate() const {
	return frame_rate;
}

void SFMujocoWorld::set_substeps(int p_substeps) {
	ERR_FAIL_COND(p_substeps < 1);
	substeps = p_substeps;
	_apply_timestep();
}

int SFMujocoWorld::get_substeps() const {
	return substeps;
}

double SFMujocoWorld::get_timestep() const {
	return 1.0 / double(frame_rate * substeps);
}

void SFMujocoWorld::_apply_timestep() {
	if (model) {
		model->opt.timestep = get_timestep();
	}
}

void SFMujocoWorld::reset() {
	ERR_FAIL_NULL(model);
	mj_resetData(model, data);
	mj_forward(model, data);
}

void SFMujocoWorld::step_frame() {
	ERR_FAIL_NULL(model);
	for (int i = 0; i < substeps; ++i) {
		mj_step(model, data);
	}
}

double SFMujocoWorld::get_time() const {
	return data ? data->time : 0.0;
}

int SFMujocoWorld::get_body_count() const {
	return model ? int(model->nbody) : 0;
}

String SFMujocoWorld::get_body_name(int p_body) const {
	ERR_FAIL_INDEX_V(p_body, get_body_count(), String());
	const char *name = mj_id2name(model, mjOBJ_BODY, p_body);
	return name ? String::utf8(name) : String();
}

int SFMujocoWorld::get_body_parent(int p_body) const {
	ERR_FAIL_INDEX_V(p_body, get_body_count(), -1);
	return p_body == 0 ? -1 : int(model->body_parentid[p_body]);
}

Transform3D SFMujocoWorld::get_body_transform(int p_body) const {
	ERR_FAIL_INDEX_V(p_body, get_body_count(), Transform3D());
	const mjtNum *m = data->xmat + 9 * p_body; // row-major, columns are the body axes
	const mjtNum col_x[3] = { m[0], m[3], m[6] };
	const mjtNum col_y[3] = { m[1], m[4], m[7] };
	const mjtNum col_z[3] = { m[2], m[5], m[8] };
	// Change of basis C * B * C^T with C: (x, y, z) -> (x, z, -y). Godot's x, y, z axes are
	// MuJoCo's x, z, -y, so the columns are the converted MuJoCo columns x, z and -y.
	const Basis b(to_godot(col_x), to_godot(col_z), -to_godot(col_y));
	return Transform3D(b, to_godot(data->xpos + 3 * p_body));
}

Vector3 SFMujocoWorld::get_center_of_mass() const {
	ERR_FAIL_NULL_V(model, Vector3());
	return to_godot(data->subtree_com); // body 0 = whole model
}

double SFMujocoWorld::get_total_mass() const {
	ERR_FAIL_NULL_V(model, 0.0);
	return mj_getTotalmass(model);
}

PackedStringArray SFMujocoWorld::get_site_names() const {
	PackedStringArray out;
	ERR_FAIL_NULL_V(model, out);
	for (int i = 0; i < model->nsite; ++i) {
		const char *name = mj_id2name(model, mjOBJ_SITE, i);
		out.push_back(name ? String::utf8(name) : String());
	}
	return out;
}

PackedVector3Array SFMujocoWorld::get_site_positions() const {
	PackedVector3Array out;
	ERR_FAIL_NULL_V(model, out);
	out.resize(model->nsite);
	for (int i = 0; i < model->nsite; ++i) {
		out.set(i, to_godot(data->site_xpos + 3 * i));
	}
	return out;
}

PackedStringArray SFMujocoWorld::get_actuator_names() const {
	PackedStringArray out;
	ERR_FAIL_NULL_V(model, out);
	for (int i = 0; i < model->nu; ++i) {
		const char *name = mj_id2name(model, mjOBJ_ACTUATOR, i);
		out.push_back(name ? String::utf8(name) : String());
	}
	return out;
}

void SFMujocoWorld::set_controls(const PackedFloat64Array &p_ctrl) {
	ERR_FAIL_NULL(model);
	ERR_FAIL_COND(p_ctrl.size() != model->nu);
	std::memcpy(data->ctrl, p_ctrl.ptr(), sizeof(double) * model->nu);
}

PackedFloat64Array SFMujocoWorld::get_controls() const {
	PackedFloat64Array out;
	ERR_FAIL_NULL_V(model, out);
	out.resize(model->nu);
	std::memcpy(out.ptrw(), data->ctrl, sizeof(double) * model->nu);
	return out;
}

PackedFloat64Array SFMujocoWorld::get_actuator_efforts() const {
	PackedFloat64Array out;
	ERR_FAIL_NULL_V(model, out);
	out.resize(model->nu);
	for (int i = 0; i < model->nu; ++i) {
		// Effort on the side the motor pushes: the wrist's limits are asymmetric (ulnar > radial).
		const double force = data->actuator_force[i];
		const double limit = force >= 0.0 ? model->actuator_forcerange[2 * i + 1] : -model->actuator_forcerange[2 * i];
		out.set(i, limit > 0.0 ? force / limit : 0.0);
	}
	return out;
}

PackedInt32Array SFMujocoWorld::get_actuator_qpos_addresses() const {
	PackedInt32Array out;
	ERR_FAIL_NULL_V(model, out);
	for (int i = 0; i < model->nu; ++i) {
		const int joint = model->actuator_trnid[2 * i];
		out.push_back(joint >= 0 ? int(model->jnt_qposadr[joint]) : -1);
	}
	return out;
}

PackedFloat64Array SFMujocoWorld::get_actuator_force_limits() const {
	PackedFloat64Array out;
	ERR_FAIL_NULL_V(model, out);
	out.resize(model->nu);
	for (int i = 0; i < model->nu; ++i) {
		out.set(i, model->actuator_forcerange[2 * i + 1]);
	}
	return out;
}

PackedInt32Array SFMujocoWorld::get_actuator_dof_addresses() const {
	PackedInt32Array out;
	ERR_FAIL_NULL_V(model, out);
	for (int i = 0; i < model->nu; ++i) {
		const int joint = model->actuator_trnid[2 * i];
		out.push_back(joint >= 0 ? int(model->jnt_dofadr[joint]) : -1);
	}
	return out;
}

int SFMujocoWorld::find_body(const String &p_name) const {
	ERR_FAIL_NULL_V(model, -1);
	return mj_name2id(model, mjOBJ_BODY, p_name.utf8().get_data());
}

double SFMujocoWorld::get_body_mass(int p_body) const {
	ERR_FAIL_INDEX_V(p_body, get_body_count(), 0.0);
	return model->body_mass[p_body];
}

Vector3 SFMujocoWorld::get_body_center_of_mass(int p_body) const {
	ERR_FAIL_INDEX_V(p_body, get_body_count(), Vector3());
	return to_godot(data->xipos + 3 * p_body);
}

PackedFloat64Array SFMujocoWorld::differentiate_qpos(const PackedFloat64Array &p_qpos_a, const PackedFloat64Array &p_qpos_b, double p_dt) const {
	PackedFloat64Array out;
	ERR_FAIL_NULL_V(model, out);
	ERR_FAIL_COND_V(p_qpos_a.size() != model->nq || p_qpos_b.size() != model->nq || p_dt <= 0.0, out);
	out.resize(model->nv);
	mj_differentiatePos(model, out.ptrw(), p_dt, p_qpos_a.ptr(), p_qpos_b.ptr());
	return out;
}

void SFMujocoWorld::set_state(const PackedFloat64Array &p_qpos, const PackedFloat64Array &p_qvel) {
	ERR_FAIL_NULL(model);
	ERR_FAIL_COND(p_qpos.size() != model->nq || p_qvel.size() != model->nv);
	std::memcpy(data->qpos, p_qpos.ptr(), sizeof(mjtNum) * model->nq);
	std::memcpy(data->qvel, p_qvel.ptr(), sizeof(mjtNum) * model->nv);
	mj_forward(model, data);
}

PackedFloat64Array SFMujocoWorld::compute_loads(const PackedFloat64Array &p_qpos, const PackedFloat64Array &p_qvel,
		const PackedFloat64Array &p_qacc, const PackedInt32Array &p_stance_bodies) {
	PackedFloat64Array out;
	ERR_FAIL_NULL_V(model, out);
	const int nv = model->nv;
	ERR_FAIL_COND_V(p_qpos.size() != model->nq || p_qvel.size() != nv || p_qacc.size() != nv, out);
	std::memcpy(scratch->qpos, p_qpos.ptr(), sizeof(mjtNum) * model->nq);
	std::memcpy(scratch->qvel, p_qvel.ptr(), sizeof(mjtNum) * nv);
	std::memcpy(scratch->qacc, p_qacc.ptr(), sizeof(mjtNum) * nv);

	const int saved_flags = model->opt.disableflags;
	model->opt.disableflags |= mjDSBL_CONSTRAINT | mjDSBL_SPRING | mjDSBL_DAMPER;
	mj_inverse(model, scratch);
	model->opt.disableflags = saved_flags;

	std::vector<mjtNum> tau(scratch->qfrc_inverse, scratch->qfrc_inverse + nv);
	const bool free_root = model->njnt > 0 && model->jnt_type[0] == mjJNT_FREE;
	const int k = int(p_stance_bodies.size());
	if (free_root && k > 0) {
		// A (6 x 6k): generalized force on the 6 root dofs from a unit wrench (force, torque) at each
		// stance body's origin. Minimum-norm wrenches w = A^T (A A^T)^-1 tau_root.
		std::vector<mjtNum> jacp(3 * nv), jacr(3 * nv);
		std::vector<mjtNum> full(size_t(6 * k) * nv); // rows: wrench components, cols: dofs
		for (int b = 0; b < k; ++b) {
			const int body = p_stance_bodies[b];
			ERR_FAIL_INDEX_V(body, model->nbody, out);
			mj_jacBody(model, scratch, jacp.data(), jacr.data(), body);
			for (int c = 0; c < 3; ++c) {
				for (int v = 0; v < nv; ++v) {
					full[size_t(6 * b + c) * nv + v] = jacp[size_t(c) * nv + v];
					full[size_t(6 * b + 3 + c) * nv + v] = jacr[size_t(c) * nv + v];
				}
			}
		}
		mjtNum aat[36] = { 0 };
		for (int i = 0; i < 6; ++i) {
			for (int j = 0; j < 6; ++j) {
				mjtNum sum = 0;
				for (int r = 0; r < 6 * k; ++r) {
					sum += full[size_t(r) * nv + i] * full[size_t(r) * nv + j];
				}
				aat[6 * i + j] = sum;
			}
		}
		mjtNum y[6];
		if (mju_cholFactor(aat, 6, 1e-12) == 6) {
			mju_cholSolve(y, aat, tau.data(), 6);
			for (int r = 0; r < 6 * k; ++r) {
				mjtNum w = 0;
				for (int i = 0; i < 6; ++i) {
					w += full[size_t(r) * nv + i] * y[i];
				}
				for (int v = 0; v < nv; ++v) {
					tau[v] -= full[size_t(r) * nv + v] * w;
				}
			}
		} else {
			ERR_PRINT("compute_loads: stance bodies cannot carry the root (singular).");
		}
	}
	out.resize(nv);
	std::memcpy(out.ptrw(), tau.data(), sizeof(mjtNum) * nv);
	return out;
}

PackedFloat64Array SFMujocoWorld::get_qpos() const {
	PackedFloat64Array out;
	ERR_FAIL_NULL_V(model, out);
	out.resize(model->nq);
	std::memcpy(out.ptrw(), data->qpos, sizeof(double) * model->nq);
	return out;
}

PackedFloat64Array SFMujocoWorld::get_qvel() const {
	PackedFloat64Array out;
	ERR_FAIL_NULL_V(model, out);
	out.resize(model->nv);
	std::memcpy(out.ptrw(), data->qvel, sizeof(double) * model->nv);
	return out;
}

String SFMujocoWorld::get_state_hash() const {
	ERR_FAIL_NULL_V(model, String());
	uint64_t h = 14695981039346656037ULL;
	fnv1a(h, &data->time, sizeof(mjtNum));
	fnv1a(h, data->qpos, sizeof(mjtNum) * model->nq);
	fnv1a(h, data->qvel, sizeof(mjtNum) * model->nv);
	fnv1a(h, data->act, sizeof(mjtNum) * model->na);
	fnv1a(h, data->ctrl, sizeof(mjtNum) * model->nu);
	char buf[17];
	static const char *digits = "0123456789abcdef";
	for (int i = 15; i >= 0; --i) {
		buf[i] = digits[h & 0xF];
		h >>= 4;
	}
	buf[16] = 0;
	return String(buf);
}

void SFMujocoWorld::_bind_methods() {
	ClassDB::bind_static_method("SFMujocoWorld", D_METHOD("get_mujoco_version"), &SFMujocoWorld::get_mujoco_version);
	ClassDB::bind_method(D_METHOD("load_xml", "xml"), &SFMujocoWorld::load_xml);
	ClassDB::bind_method(D_METHOD("is_loaded"), &SFMujocoWorld::is_loaded);
	ClassDB::bind_method(D_METHOD("get_last_error"), &SFMujocoWorld::get_last_error);
	ClassDB::bind_method(D_METHOD("set_frame_rate", "frame_rate"), &SFMujocoWorld::set_frame_rate);
	ClassDB::bind_method(D_METHOD("get_frame_rate"), &SFMujocoWorld::get_frame_rate);
	ClassDB::bind_method(D_METHOD("set_substeps", "substeps"), &SFMujocoWorld::set_substeps);
	ClassDB::bind_method(D_METHOD("get_substeps"), &SFMujocoWorld::get_substeps);
	ClassDB::bind_method(D_METHOD("get_timestep"), &SFMujocoWorld::get_timestep);
	ClassDB::bind_method(D_METHOD("reset"), &SFMujocoWorld::reset);
	ClassDB::bind_method(D_METHOD("step_frame"), &SFMujocoWorld::step_frame);
	ClassDB::bind_method(D_METHOD("get_time"), &SFMujocoWorld::get_time);
	ClassDB::bind_method(D_METHOD("get_body_count"), &SFMujocoWorld::get_body_count);
	ClassDB::bind_method(D_METHOD("get_body_name", "body"), &SFMujocoWorld::get_body_name);
	ClassDB::bind_method(D_METHOD("get_body_parent", "body"), &SFMujocoWorld::get_body_parent);
	ClassDB::bind_method(D_METHOD("get_body_transform", "body"), &SFMujocoWorld::get_body_transform);
	ClassDB::bind_method(D_METHOD("get_center_of_mass"), &SFMujocoWorld::get_center_of_mass);
	ClassDB::bind_method(D_METHOD("get_total_mass"), &SFMujocoWorld::get_total_mass);
	ClassDB::bind_method(D_METHOD("get_site_names"), &SFMujocoWorld::get_site_names);
	ClassDB::bind_method(D_METHOD("get_site_positions"), &SFMujocoWorld::get_site_positions);
	ClassDB::bind_method(D_METHOD("get_actuator_names"), &SFMujocoWorld::get_actuator_names);
	ClassDB::bind_method(D_METHOD("set_controls", "controls"), &SFMujocoWorld::set_controls);
	ClassDB::bind_method(D_METHOD("get_controls"), &SFMujocoWorld::get_controls);
	ClassDB::bind_method(D_METHOD("get_actuator_efforts"), &SFMujocoWorld::get_actuator_efforts);
	ClassDB::bind_method(D_METHOD("get_actuator_qpos_addresses"), &SFMujocoWorld::get_actuator_qpos_addresses);
	ClassDB::bind_method(D_METHOD("get_actuator_force_limits"), &SFMujocoWorld::get_actuator_force_limits);
	ClassDB::bind_method(D_METHOD("get_actuator_dof_addresses"), &SFMujocoWorld::get_actuator_dof_addresses);
	ClassDB::bind_method(D_METHOD("find_body", "name"), &SFMujocoWorld::find_body);
	ClassDB::bind_method(D_METHOD("get_body_mass", "body"), &SFMujocoWorld::get_body_mass);
	ClassDB::bind_method(D_METHOD("get_body_center_of_mass", "body"), &SFMujocoWorld::get_body_center_of_mass);
	ClassDB::bind_method(D_METHOD("differentiate_qpos", "qpos_a", "qpos_b", "dt"), &SFMujocoWorld::differentiate_qpos);
	ClassDB::bind_method(D_METHOD("set_state", "qpos", "qvel"), &SFMujocoWorld::set_state);
	ClassDB::bind_method(D_METHOD("compute_loads", "qpos", "qvel", "qacc", "stance_bodies"), &SFMujocoWorld::compute_loads);
	ClassDB::bind_method(D_METHOD("get_qpos"), &SFMujocoWorld::get_qpos);
	ClassDB::bind_method(D_METHOD("get_qvel"), &SFMujocoWorld::get_qvel);
	ClassDB::bind_method(D_METHOD("get_state_hash"), &SFMujocoWorld::get_state_hash);

	ADD_PROPERTY(PropertyInfo(Variant::INT, "frame_rate"), "set_frame_rate", "get_frame_rate");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "substeps"), "set_substeps", "get_substeps");
}

} // namespace godot
