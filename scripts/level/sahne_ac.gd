extends RefCounted
## Model açar. Dosya yoksa, bozuksa ya da bellek yetmeyip yüklenemezse oyun o satırda durmaz: adı bir kez günlüğe yazılır,
## boş bir düğüm döner (o eşya görünmez, sahnenin gerisi kurulur). `load(yol).instantiate()` yerine hep bu kullanılır.
##   const SahneAc := preload("res://scripts/level/sahne_ac.gd")
##   var n := SahneAc.ornek("res://assets/models/….glb")
## Ayarı yok. Yüklenip yüklenmediğini bilmek isteyen SahneAc.acilir(yol) sorar.

const Bekle := preload("res://scripts/veri/bekle.gd")      # önden istenmiş, hâlâ okunan dosya ana işte güvenli alınır

static var _yazildi := {}


static func ornek(yol: String) -> Node3D:
	LoadingScreen.nabiz("dosya " + yol.get_file())      # art arda model okunurken yükleme perdesi donmasın
	return dugum(Bekle.yukle(yol) as PackedScene if ResourceLoader.exists(yol) else null, yol)


static func acilir(yol: String) -> bool:
	return ResourceLoader.exists(yol) and Bekle.yukle(yol) is PackedScene


## Sahnesi zaten yüklenmiş olan (kendi önbelleği olan parçalar: EsyaModel) bununla örnekler
static func dugum(ps: PackedScene, ad: String) -> Node3D:
	var n := ps.instantiate() if ps != null and ps.can_instantiate() else null
	if n is Node3D:
		return n
	if n != null:
		n.free()
	if not _yazildi.has(ad):
		_yazildi[ad] = true
		push_warning("MODEL ACILMADI: " + ad)
	var bos := Node3D.new()
	bos.set_meta("model_yok", ad)
	return bos
