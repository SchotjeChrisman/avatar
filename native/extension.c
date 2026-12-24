// Registers the class DesktopWindow with Godot, with the functions of window.h
// and sound.h as static methods.
#include <stdbool.h>
#include <stddef.h>
#include "gdextension_interface.h"
#include "sound.h"
#include "window.h"

#define EXPORT __attribute__((visibility("default")))
#define MAX_ARGUMENTS 3
// Godot's own sizes for these types on 64-bit systems.
typedef struct { void *opaque; } Name;
typedef struct { void *opaque[2]; } PackedNumbers;
// From extension_api.json: PackedInt32Array.size().
#define PACKED_SIZE_HASH 3173160232
#define PROPERTY_USAGE_DEFAULT 6

static GDExtensionInterfaceGetProcAddress get_function;
static GDExtensionClassLibraryPtr library;
static GDExtensionPtrBuiltInMethod packed_size;
static GDExtensionInterfacePackedInt32ArrayOperatorIndexConst packed_at;
static GDExtensionTypeFromVariantConstructorFunc int_from_variant, packed_from_variant;
static GDExtensionVariantFromTypeConstructorFunc variant_from_int;
static GDExtensionPtrDestructor destroy_packed;

static Name name_of(const char *text) {
	Name name;
	((GDExtensionInterfaceStringNameNewWithLatin1Chars)get_function("string_name_new_with_latin1_chars"))(&name, text, 1);
	return name;
}

static void set_click_area_from_types(void *data, GDExtensionClassInstancePtr instance, const GDExtensionConstTypePtr *arguments, GDExtensionTypePtr result) {
	int64_t number_count = 0;
	packed_size((GDExtensionTypePtr)arguments[2], NULL, &number_count, 0);
	const int32_t *numbers = number_count ? packed_at(arguments[2], 0) : NULL;
	set_click_area((void *)*(const int64_t *)arguments[0], (void *)*(const int64_t *)arguments[1], numbers, number_count / 4);
}

// A function that takes and returns only whole numbers.
typedef struct {
	const char *name;
	int64_t (*call)(const int64_t *arguments);
	uint32_t argument_count;
	const char *argument_names[MAX_ARGUMENTS];
} NumberMethod;

static int64_t call_stay_above_everything(const int64_t *arguments) {
	stay_above_everything((void *)arguments[0]);
	return 0;
}

static int64_t call_is_left_alone(const int64_t *arguments) {
	return is_left_alone((void *)arguments[0], arguments[1]);
}

static int64_t call_is_fullscreen_app_in_front(const int64_t *arguments) {
	return is_fullscreen_app_in_front();
}

static int64_t call_hide_key_presses(const int64_t *arguments) {
	return hide_key_presses();
}

static int64_t call_start_listening(const int64_t *arguments) {
	return start_listening();
}

static int64_t call_stop_listening(const int64_t *arguments) {
	stop_listening();
	return 0;
}

static int64_t call_next_moment(const int64_t *arguments) {
	return next_moment();
}

static int64_t call_find_players(const int64_t *arguments) {
	return find_players();
}

static int64_t call_player_fact(const int64_t *arguments) {
	return player_fact(arguments[0], arguments[1]);
}

static const NumberMethod number_methods[] = {
	{"stay_above_everything", call_stay_above_everything, 1, {"window"}},
	{"is_fullscreen_app_in_front", call_is_fullscreen_app_in_front, 0, {}},
	{"hide_key_presses", call_hide_key_presses, 0, {}},
	{"is_left_alone", call_is_left_alone, 2, {"display", "seconds"}},
	{"start_listening", call_start_listening, 0, {}},
	{"stop_listening", call_stop_listening, 0, {}},
	{"next_moment", call_next_moment, 0, {}},
	{"find_players", call_find_players, 0, {}},
	{"player_fact", call_player_fact, 2, {"player", "fact"}},
};

static void call_number_method_from_types(void *data, GDExtensionClassInstancePtr instance, const GDExtensionConstTypePtr *arguments, GDExtensionTypePtr result) {
	const NumberMethod *method = data;
	int64_t numbers[MAX_ARGUMENTS];
	for (uint32_t index = 0; index < method->argument_count; index++)
		numbers[index] = *(const int64_t *)arguments[index];
	*(int64_t *)result = method->call(numbers);
}

static GDExtensionBool has_argument_count(GDExtensionInt count, GDExtensionInt expected, GDExtensionCallError *error) {
	if (count == expected)
		return 1;
	error->error = count < expected ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
	error->expected = (int32_t)expected;
	return 0;
}

static void set_click_area_from_variants(void *data, GDExtensionClassInstancePtr instance, const GDExtensionConstVariantPtr *arguments, GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
	if (!has_argument_count(count, 3, error))
		return;
	int64_t display, surface;
	PackedNumbers numbers;
	int_from_variant(&display, (GDExtensionVariantPtr)arguments[0]);
	int_from_variant(&surface, (GDExtensionVariantPtr)arguments[1]);
	packed_from_variant(&numbers, (GDExtensionVariantPtr)arguments[2]);
	const GDExtensionConstTypePtr typed[] = {&display, &surface, &numbers};
	set_click_area_from_types(data, instance, typed, NULL);
	destroy_packed(&numbers);
}

static void call_number_method_from_variants(void *data, GDExtensionClassInstancePtr instance, const GDExtensionConstVariantPtr *arguments, GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
	const NumberMethod *method = data;
	if (!has_argument_count(count, method->argument_count, error))
		return;
	int64_t numbers[MAX_ARGUMENTS];
	for (uint32_t index = 0; index < method->argument_count; index++)
		int_from_variant(&numbers[index], (GDExtensionVariantPtr)arguments[index]);
	int64_t returned = method->call(numbers);
	variant_from_int(result, &returned);
}

static void register_method(Name *class_name, const char *name, void *data, bool returns_number, GDExtensionClassMethodCall from_variants, GDExtensionClassMethodPtrCall from_types, uint32_t argument_count, const char *const *argument_names, const GDExtensionVariantType *argument_types) {
	Name method_name = name_of(name), no_class = name_of(""), names[MAX_ARGUMENTS];
	Name no_hint;
	((GDExtensionInterfaceStringNewWithLatin1Chars)get_function("string_new_with_latin1_chars"))(&no_hint, "");
	GDExtensionPropertyInfo arguments[MAX_ARGUMENTS];
	GDExtensionClassMethodArgumentMetadata metadata[MAX_ARGUMENTS];
	for (uint32_t index = 0; index < argument_count; index++) {
		names[index] = name_of(argument_names[index]);
		arguments[index] = (GDExtensionPropertyInfo){argument_types[index], &names[index], &no_class, 0, &no_hint, PROPERTY_USAGE_DEFAULT};
		metadata[index] = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;
	}
	GDExtensionPropertyInfo number = {GDEXTENSION_VARIANT_TYPE_INT, &no_class, &no_class, 0, &no_hint, PROPERTY_USAGE_DEFAULT};
	GDExtensionClassMethodInfo method = {
		.method_userdata = data,
		.has_return_value = returns_number,
		.return_value_info = returns_number ? &number : NULL,
		.return_value_metadata = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE,
		.name = &method_name,
		.call_func = from_variants,
		.ptrcall_func = from_types,
		.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT | GDEXTENSION_METHOD_FLAG_STATIC,
		.argument_count = argument_count,
		.arguments_info = arguments,
		.arguments_metadata = metadata,
	};
	((GDExtensionInterfaceClassdbRegisterExtensionClassMethod)get_function("classdb_register_extension_class_method"))(library, class_name, &method);
}

static void initialize(void *data, GDExtensionInitializationLevel level) {
	if (level != GDEXTENSION_INITIALIZATION_SCENE)
		return;
	Name size = name_of("size");
	packed_size = ((GDExtensionInterfaceVariantGetPtrBuiltinMethod)get_function("variant_get_ptr_builtin_method"))(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY, &size, PACKED_SIZE_HASH);
	packed_at = (GDExtensionInterfacePackedInt32ArrayOperatorIndexConst)get_function("packed_int32_array_operator_index_const");
	GDExtensionInterfaceGetVariantToTypeConstructor converter = (GDExtensionInterfaceGetVariantToTypeConstructor)get_function("get_variant_to_type_constructor");
	variant_from_int = ((GDExtensionInterfaceGetVariantFromTypeConstructor)get_function("get_variant_from_type_constructor"))(GDEXTENSION_VARIANT_TYPE_INT);
	int_from_variant = converter(GDEXTENSION_VARIANT_TYPE_INT);
	packed_from_variant = converter(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);
	destroy_packed = ((GDExtensionInterfaceVariantGetPtrDestructor)get_function("variant_get_ptr_destructor"))(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);

	Name class_name = name_of("DesktopWindow"), parent_name = name_of("Object");
	GDExtensionClassCreationInfo4 class_info = {.is_abstract = 1, .is_exposed = 1};
	((GDExtensionInterfaceClassdbRegisterExtensionClass4)get_function("classdb_register_extension_class4"))(library, &class_name, &parent_name, &class_info);

	register_method(&class_name, "set_click_area", NULL, false, set_click_area_from_variants, set_click_area_from_types, 3,
			(const char *const[]){"display", "surface", "rectangles"},
			(const GDExtensionVariantType[]){GDEXTENSION_VARIANT_TYPE_INT, GDEXTENSION_VARIANT_TYPE_INT, GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY});
	const GDExtensionVariantType only_numbers[MAX_ARGUMENTS] = {GDEXTENSION_VARIANT_TYPE_INT, GDEXTENSION_VARIANT_TYPE_INT, GDEXTENSION_VARIANT_TYPE_INT};
	for (size_t index = 0; index < sizeof(number_methods) / sizeof(number_methods[0]); index++) {
		const NumberMethod *method = &number_methods[index];
		register_method(&class_name, method->name, (void *)method, true, call_number_method_from_variants, call_number_method_from_types,
				method->argument_count, method->argument_names, only_numbers);
	}
}

static void deinitialize(void *data, GDExtensionInitializationLevel level) {
	if (level != GDEXTENSION_INITIALIZATION_SCENE)
		return;
	Name class_name = name_of("DesktopWindow");
	((GDExtensionInterfaceClassdbUnregisterExtensionClass)get_function("classdb_unregister_extension_class"))(library, &class_name);
}

EXPORT GDExtensionBool desktop_window_init(GDExtensionInterfaceGetProcAddress get_proc_address, GDExtensionClassLibraryPtr class_library, GDExtensionInitialization *initialization) {
	get_function = get_proc_address;
	library = class_library;
	initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	initialization->initialize = initialize;
	initialization->deinitialize = deinitialize;
	return 1;
}
