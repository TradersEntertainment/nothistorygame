#include "hiz_yerel.hpp"

#include <godot_cpp/godot.hpp>

namespace hiz {

static bool kuruldu = false;

bool HizYerel::baslat() {
	if (kuruldu) return true;
	nesneden_variant = gdi::gdextension_interface_get_variant_from_type_constructor(GDEXTENSION_VARIANT_TYPE_OBJECT);
	static MB unref("RefCounted", "unreference", 2240911060);
	mb_unref = unref.bul();
	if (!duzen_sina()) {
		UtilityFunctions::push_warning("HIZ yerel: motorun iç düzeni beklenen değil, GDScript yolu kullanılacak");
		return false;
	}
	N sonda = betik_al("res://scripts/npc/hiz_sonda.gd");
	if (!sonda || !yerlesim_bul(sonda)) {
		UtilityFunctions::push_warning("HIZ yerel: betik örneğinin yerleşimi bulunamadı, GDScript yolu kullanılacak");
		return false;
	}
	kuruldu = uretilen_kur();
	return kuruldu;
}
Dictionary HizYerel::ozetler() const {
	Dictionary d;
	for (int i = 0; ozet[i][0]; i++) d[String(ozet[i][0])] = String(ozet[i][1]);
	return d;
}
void HizYerel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("baslat"), &HizYerel::baslat);
	ClassDB::bind_method(D_METHOD("ozetler"), &HizYerel::ozetler);
	ClassDB::bind_method(D_METHOD("hata_var"), &HizYerel::hata_var);
	ClassDB::bind_method(D_METHOD("sinama_kos"), &HizYerel::sinama_kos);
#ifdef HIZ_OLC
	ClassDB::bind_method(D_METHOD("olcu", "sifirla"), &HizYerel::olcu);
#endif
	uretilen_bagla();
}

static void ac(ModuleInitializationLevel l) {
	if (l == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(HizYerel);
}
static void kapat(ModuleInitializationLevel l) {
	if (l != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	if (kuruldu) uretilen_sil();
	kuruldu = false;
	betikleri_birak();
}
} // namespace hiz

extern "C" GDExtensionBool GDE_EXPORT hiz_ac(GDExtensionInterfaceGetProcAddress p, const GDExtensionClassLibraryPtr lib, GDExtensionInitialization *i) {
	godot::GDExtensionBinding::InitObject o(p, lib, i);
	o.register_initializer(hiz::ac);
	o.register_terminator(hiz::kapat);
	o.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return o.init();
}
