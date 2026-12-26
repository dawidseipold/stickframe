#include "gd.h"
#include <cstdlib>

namespace gd {
static GDExtensionClassLibraryPtr library;
#define FN(type, name) static type name
FN(GDExtensionInterfaceStringNameNewWithLatin1Chars, name_new);
FN(GDExtensionInterfaceStringNewWithLatin1Chars, string_new);
FN(GDExtensionInterfaceVariantNewNil, var_nil);
FN(GDExtensionInterfaceVariantDestroy, var_free);
FN(GDExtensionInterfacePackedByteArrayOperatorIndex, bytes_w);
FN(GDExtensionInterfacePackedByteArrayOperatorIndexConst, bytes_r);
FN(GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst, doubles_r);
FN(GDExtensionInterfacePackedVector3ArrayOperatorIndexConst, vec3s_r);
FN(GDExtensionInterfaceArrayOperatorIndexConst, list_r);
FN(GDExtensionInterfaceClassdbConstructObject2, construct);
FN(GDExtensionInterfaceObjectSetInstance, set_instance);
FN(GDExtensionInterfaceClassdbRegisterExtensionClass4, reg_class);
FN(GDExtensionInterfaceClassdbRegisterExtensionClassMethod, reg_method);
FN(GDExtensionInterfaceClassdbUnregisterExtensionClass, unreg_class);
FN(GDExtensionInterfaceObjectMethodBindPtrcall, ptrcall);
FN(GDExtensionInterfaceClassdbGetMethodBind, get_bind);
static GDExtensionVariantFromTypeConstructorFunc from_bytes, from_int, from_real;
static GDExtensionTypeFromVariantConstructorFunc to_bytes, to_doubles, to_vec3s, to_list, to_i, to_d, to_obj, to_pl;
static GDExtensionPtrConstructor new_bytes;
static GDExtensionPtrBuiltInMethod bytes_resize, list_size;
static GDExtensionPtrDestructor free_bytes, free_doubles, free_vec3s, free_list;
static GDExtensionMethodBindPtr rng_f, rng_range, rng_i, rng_bits, noise2, noise3;

static GDExtensionMethodBindPtr bind(const char *cls, const char *method, int64_t hash) {
	Name c, m;
	name_new(&c, cls, true);
	name_new(&m, method, true);
	return get_bind(&c, &m, hash);
}

bool init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib) {
	library = lib;
#define GET(var, type, name) var = (type)get(name); if (!var) return false
	GET(name_new, GDExtensionInterfaceStringNameNewWithLatin1Chars, "string_name_new_with_latin1_chars");
	GET(string_new, GDExtensionInterfaceStringNewWithLatin1Chars, "string_new_with_latin1_chars");
	GET(var_nil, GDExtensionInterfaceVariantNewNil, "variant_new_nil");
	GET(var_free, GDExtensionInterfaceVariantDestroy, "variant_destroy");
	GET(bytes_w, GDExtensionInterfacePackedByteArrayOperatorIndex, "packed_byte_array_operator_index");
	GET(bytes_r, GDExtensionInterfacePackedByteArrayOperatorIndexConst, "packed_byte_array_operator_index_const");
	GET(doubles_r, GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst, "packed_float64_array_operator_index_const");
	GET(vec3s_r, GDExtensionInterfacePackedVector3ArrayOperatorIndexConst, "packed_vector3_array_operator_index_const");
	GET(list_r, GDExtensionInterfaceArrayOperatorIndexConst, "array_operator_index_const");
	GET(construct, GDExtensionInterfaceClassdbConstructObject2, "classdb_construct_object2");
	GET(set_instance, GDExtensionInterfaceObjectSetInstance, "object_set_instance");
	GET(reg_class, GDExtensionInterfaceClassdbRegisterExtensionClass4, "classdb_register_extension_class4");
	GET(reg_method, GDExtensionInterfaceClassdbRegisterExtensionClassMethod, "classdb_register_extension_class_method");
	GET(unreg_class, GDExtensionInterfaceClassdbUnregisterExtensionClass, "classdb_unregister_extension_class");
	GET(ptrcall, GDExtensionInterfaceObjectMethodBindPtrcall, "object_method_bind_ptrcall");
	GET(get_bind, GDExtensionInterfaceClassdbGetMethodBind, "classdb_get_method_bind");
	GDExtensionInterfaceGetVariantFromTypeConstructor from;
	GDExtensionInterfaceGetVariantToTypeConstructor to;
	GDExtensionInterfaceVariantGetPtrDestructor kill;
	GET(from, GDExtensionInterfaceGetVariantFromTypeConstructor, "get_variant_from_type_constructor");
	GET(to, GDExtensionInterfaceGetVariantToTypeConstructor, "get_variant_to_type_constructor");
	GET(kill, GDExtensionInterfaceVariantGetPtrDestructor, "variant_get_ptr_destructor");
	from_bytes = from(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	from_int = from(GDEXTENSION_VARIANT_TYPE_INT);
	from_real = from(GDEXTENSION_VARIANT_TYPE_FLOAT);
	to_pl = to(GDEXTENSION_VARIANT_TYPE_PLANE);
	GDExtensionInterfaceVariantGetPtrConstructor make;
	GDExtensionInterfaceVariantGetPtrBuiltinMethod method;
	GET(make, GDExtensionInterfaceVariantGetPtrConstructor, "variant_get_ptr_constructor");
	GET(method, GDExtensionInterfaceVariantGetPtrBuiltinMethod, "variant_get_ptr_builtin_method");
	new_bytes = make(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, 0);
	Name name;
	name_new(&name, "resize", true);
	bytes_resize = method(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, &name, 848867239);
	name_new(&name, "size", true);
	list_size = method(GDEXTENSION_VARIANT_TYPE_ARRAY, &name, 3173160232);
	to_bytes = to(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	to_doubles = to(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY);
	to_vec3s = to(GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY);
	to_list = to(GDEXTENSION_VARIANT_TYPE_ARRAY);
	to_i = to(GDEXTENSION_VARIANT_TYPE_INT);
	to_d = to(GDEXTENSION_VARIANT_TYPE_FLOAT);
	to_obj = to(GDEXTENSION_VARIANT_TYPE_OBJECT);
	free_bytes = kill(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	free_doubles = kill(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY);
	free_vec3s = kill(GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY);
	free_list = kill(GDEXTENSION_VARIANT_TYPE_ARRAY);
	return true;
}

Bytes::Bytes(const void *var) { to_bytes(&a, (GDExtensionVariantPtr)var); }
Bytes::Bytes(int64_t size) {
	new_bytes(&a, nullptr);
	const void *args[1] = {&size};
	int64_t error;
	bytes_resize(&a, args, &error, 1);
}
Bytes::~Bytes() { free_bytes(&a); }
const uint8_t *Bytes::r() const { return bytes_r(&a, 0); }
uint8_t *Bytes::w() { return bytes_w(&a, 0); }
void Bytes::ret(void *var) { from_bytes(var, &a); }
Doubles::Doubles(const void *var) { to_doubles(&a, (GDExtensionVariantPtr)var); }
Doubles::~Doubles() { free_doubles(&a); }
const double *Doubles::r() const { return doubles_r(&a, 0); }
Vec3s::Vec3s(const void *var) { to_vec3s(&a, (GDExtensionVariantPtr)var); }
Vec3s::~Vec3s() { free_vec3s(&a); }
const float *Vec3s::r() const { return (const float *)vec3s_r(&a, 0); }
List::List(const void *var) { to_list(&a, (GDExtensionVariantPtr)var); }
List::~List() { free_list(&a); }
const void *List::at(int64_t i) const { return list_r(&a, i); }
int64_t List::size() const { int64_t n = 0; list_size((GDExtensionTypePtr)&a, nullptr, &n, 0); return n; }
void to_plane(const void *var, float *to) { to_pl(to, (GDExtensionVariantPtr)var); }
int64_t to_int(const void *var) { int64_t v = 0; to_i(&v, (GDExtensionVariantPtr)var); return v; }
double to_real(const void *var) { double v = 0; to_d(&v, (GDExtensionVariantPtr)var); return v; }
GDExtensionObjectPtr to_object(const void *var) { GDExtensionObjectPtr o = nullptr; to_obj(&o, (GDExtensionVariantPtr)var); return o; }
void ret_int(void *var, int64_t v) { from_int(var, &v); }
void ret_real(void *var, double v) { from_real(var, &v); }

double Rng::range(double lo, double hi) const { const void *a[2] = {&lo, &hi}; double r = 0; ptrcall(rng_range, o, a, &r); return r; }
double Rng::unit() const { double r = 0; ptrcall(rng_f, o, nullptr, &r); return r; }
int64_t Rng::range_i(int64_t lo, int64_t hi) const { const void *a[2] = {&lo, &hi}; int64_t r = 0; ptrcall(rng_i, o, a, &r); return r; }
uint32_t Rng::bits() const { int64_t r = 0; ptrcall(rng_bits, o, nullptr, &r); return (uint32_t)r; }
double Noise::at(double x, double y) const { const void *a[2] = {&x, &y}; double r = 0; ptrcall(noise2, o, a, &r); return r; }
double Noise::at(double x, double y, double z) const { const void *a[3] = {&x, &y, &z}; double r = 0; ptrcall(noise3, o, a, &r); return r; }

// --- The class ---------------------------------------------------------------------------------

static Name class_name, parent_name;

static GDExtensionObjectPtr create(void *, GDExtensionBool) {
	GDExtensionObjectPtr o = construct(&parent_name);
	set_instance(o, &class_name, (GDExtensionClassInstancePtr) new Self());
	return o;
}
/// After the library was reloaded (a new version while the editor is open): the grains start empty.
static GDExtensionClassInstancePtr recreate(void *, GDExtensionObjectPtr) { return (GDExtensionClassInstancePtr) new Self(); }
static void destroy(void *, GDExtensionClassInstancePtr p) { delete (Self *)p; }
static void call(void *data, GDExtensionClassInstancePtr self, const GDExtensionConstVariantPtr *args, GDExtensionInt n, GDExtensionVariantPtr ret, GDExtensionCallError *err) {
	const Entry *e = (const Entry *)data;
	if (n != e->args) {
		err->error = n < e->args ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
		err->expected = e->args;
		var_nil(ret);
		return;
	}
	err->error = GDEXTENSION_CALL_OK;
	var_nil(ret);
	e->call((Self *)self, (const void *const *)args, ret);
}
static void call_ptr(void *data, GDExtensionClassInstancePtr self, const GDExtensionConstTypePtr *args, GDExtensionTypePtr ret) {
	var_free(ret);
	var_nil(ret);
	((const Entry *)data)->call((Self *)self, (const void *const *)args, ret);
}

void register_class() {
	rng_f = bind("RandomNumberGenerator", "randf", 191475506);
	rng_range = bind("RandomNumberGenerator", "randf_range", 4269894367);
	rng_i = bind("RandomNumberGenerator", "randi_range", 50157827);
	rng_bits = bind("RandomNumberGenerator", "randi", 2455072627);
	noise2 = bind("Noise", "get_noise_2d", 2753205203);
	noise3 = bind("Noise", "get_noise_3d", 973811851);
	name_new(&class_name, "SFFastKernels", true);
	name_new(&parent_name, "RefCounted", true);
	GDExtensionClassCreationInfo4 info = {};
	info.is_exposed = true;
	info.create_instance_func = create;
	info.free_instance_func = destroy;
	info.recreate_instance_func = recreate;
	reg_class(library, &class_name, &parent_name, &info);
	Name none, empty;
	name_new(&none, "", true);
	string_new(&empty, "");
	for (int i = 0; i < METHOD_COUNT; i++) {
		Name name;
		name_new(&name, METHODS[i].name, true);
		GDExtensionPropertyInfo any = {GDEXTENSION_VARIANT_TYPE_NIL, &none, &none, 0, &empty, 6 | (1 << 17)};
		GDExtensionPropertyInfo args[16];
		GDExtensionClassMethodArgumentMetadata meta[16] = {};
		for (int k = 0; k < METHODS[i].args; k++) args[k] = any;
		GDExtensionClassMethodInfo m = {};
		m.name = &name;
		m.method_userdata = (void *)&METHODS[i];
		m.call_func = call;
		m.ptrcall_func = call_ptr;
		m.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT;
		m.has_return_value = true;
		m.return_value_info = &any;
		m.argument_count = METHODS[i].args;
		m.arguments_info = args;
		m.arguments_metadata = meta;
		reg_method(library, &class_name, &m);
	}
}
void unregister_class() { unreg_class(library, &class_name); }
}  // namespace gd

static void on_init(void *, GDExtensionInitializationLevel level) {
	if (level == GDEXTENSION_INITIALIZATION_SCENE) gd::register_class();
}
static void on_exit(void *, GDExtensionInitializationLevel level) {
	if (level == GDEXTENSION_INITIALIZATION_SCENE) gd::unregister_class();
}

#ifdef _WIN32
#define EXPORT extern "C" __declspec(dllexport)
#else
#define EXPORT extern "C" __attribute__((visibility("default")))
#endif
EXPORT GDExtensionBool stickframe_fast_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
	if (!gd::init(get, lib)) return false;
	init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	init->initialize = on_init;
	init->deinitialize = on_exit;
	return true;
}
