#include "register_types.h"
#include "core/extension/gdextension.h"
#include "core/extension/gdextension_loader.h"
#include "core/extension/gdextension_manager.h"
extern "C" GDExtensionBool hiz_ac(GDExtensionInterfaceGetProcAddress p, const GDExtensionClassLibraryPtr lib, GDExtensionInitialization *i);
// Kitaplık dosyası yerine motora bağlı giriş işlevi
class HizLoader : public GDExtensionLoader {
	bool acik = false;

public:
	virtual Error open_library(const String &p_path) override {
		acik = true;
		return OK;
	}
	virtual Error initialize(GDExtensionInterfaceGetProcAddress p_get, const Ref<GDExtension> &p_ext, GDExtensionInitialization *r_init) override { return hiz_ac(p_get, p_ext.ptr(), r_init) ? OK : FAILED; }
	virtual void close_library() override { acik = false; }
	virtual bool is_library_open() const override { return acik; }
	virtual bool has_library_changed() const override { return false; }
	virtual bool library_exists() const override { return true; }
};
void initialize_hiz_module(ModuleInitializationLevel p_level) {
	if (p_level != MODULE_INITIALIZATION_LEVEL_SERVERS) return;
	Ref<HizLoader> l;
	l.instantiate();
	GDExtensionManager::get_singleton()->load_extension_with_loader("builtin://hiz", l);
}
void uninitialize_hiz_module(ModuleInitializationLevel p_level) {}
