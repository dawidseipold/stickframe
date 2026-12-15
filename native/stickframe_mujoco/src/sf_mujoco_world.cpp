#include "sf_mujoco_world.h"

#include <mujoco/mujoco.h>

#include <godot_cpp/core/class_db.hpp>

#include <cstdint>
#include <cstring>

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
		const double limit = model->actuator_forcerange[2 * i + 1];
		out.set(i, limit > 0.0 ? data->actuator_force[i] / limit : 0.0);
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
	ClassDB::bind_method(D_METHOD("get_qpos"), &SFMujocoWorld::get_qpos);
	ClassDB::bind_method(D_METHOD("get_qvel"), &SFMujocoWorld::get_qvel);
	ClassDB::bind_method(D_METHOD("get_state_hash"), &SFMujocoWorld::get_state_hash);

	ADD_PROPERTY(PropertyInfo(Variant::INT, "frame_rate"), "set_frame_rate", "get_frame_rate");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "substeps"), "set_substeps", "get_substeps");
}

} // namespace godot
