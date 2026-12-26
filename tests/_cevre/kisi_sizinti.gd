extends Node3D
## Silinen kişi, hayvan, gemi, ateş, kalabalık bellekte bir şey bırakıyor mu. Kişi kurulur, oynatılır (konuşur, onaylar, iş yapar, eşya tutar), silinir; aynısı
## bir kez daha kurulur: ilk kişiden hâlâ yaşayan ve ikincinin tutmadığı her nesne sızıntıdır (ortak önbellek ikincide de vardır).
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kisi_sizinti.tscn
const Tara := preload("res://tests/_cevre/bellek_izle.gd")
const DURUM := {      # ad → [kişinin bilgisi, etkinlik, oynatma]
	"duran": [{"coat": Color("7a4a2a")}, "", ""],
	"konusan": [{"coat": Color("7a4a2a"), "mustache": true}, "", "konus"],
	"onaylayan": [{"coat": Color("3c5a34")}, "", "onay"],
	"oturan": [{"coat": Color("3c5a34"), "hat": "bork"}, "sit_ground", "konus"],
	"aletli": [{"coat": Color("7a4a2a")}, "hammer", "alet"],
	"silahli": [{"coat": Color("7a2a24"), "hat": "bork"}, "", "silah"],
	"asker konusan": [{"coat": Color("7a2a24"), "hat": "bork", "mustache": true}, "", "konus"],
	"bizansli": [{"coat": Color("5a3a6a"), "hat": "hood"}, "", "konus"],
	"kadin": [{"coat": Color("6a3a2a"), "female": true}, "", "onay"],
	"DENETIM": [{"coat": Color("7a4a2a")}, "", "dongu"],      # bilerek kurulan döngü: araç bunu bulamazsa sınama geçersizdir
	"modelli": [{"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d")}, "", "konus"],
}
## Kişi olmayanlar: boş düğüme bu betiğin adı yazılı işleviyle kurulur
const PARCA := {"hayvanlar": "_hayvanlar", "at": "_at", "donanma": "_donanma", "kalabalik": "_kalabalik", "ates": "_ates", "askerler": "_askerler",
	"kopan parca": "_kopan", "sehirli ikizi": "_ikiz", "bolunmus hub": "_hub"}
var _hata := 0
var _dongu: Array = []      # denetim döngüleri (WeakRef); sonunda koparılır


class Es:
	var es: Es


class Tutan extends Node:
	var tuttugu: Es


func _ready() -> void:
	seed(1453)
	var zemin := StaticBody3D.new()
	var bic := CollisionShape3D.new()
	bic.shape = WorldBoundaryShape3D.new()
	zemin.add_child(bic)
	add_child(zemin)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.6, 3.0)
	kam.current = true
	for ad: String in DURUM.keys() + PARCA.keys():
		var denetim: bool = DURUM.has(ad) and DURUM[ad][2] == "dongu"
		var ilk := await _tur(ad)
		var yetim := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		var iki := await _tur(ad)
		yetim = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - yetim      # ağaç dışında unutulan düğüm
		load("res://scripts/level/bellek.gd").supur()      # bölüm değişirken olduğu gibi: önbellekte bekleyen kullanılmayan kayıt sızıntı değildir
		var kalan := {}
		var kose := 0      # kalan ağların köşesi (köşe tamponu)
		for id: int in ilk:
			if is_instance_id_valid(id) and not iki.has(id):
				kalan[ilk[id]] = int(kalan.get(ilk[id], 0)) + 1
				var o := instance_from_id(id)
				for si in ((o as ArrayMesh).get_surface_count() if o is ArrayMesh else 0):
					kose += (o as ArrayMesh).surface_get_array_len(si)
		var kaldi := not kalan.is_empty() or yetim > 0.0
		if denetim != kaldi:      # denetimde kalan bulunmalı, öbürlerinde bulunmamalı
			_hata += 1
		print("KISISIZINTI %s %s: %d nesne tarandi, kalan %s kose=%d yetim=%+d" % ["temiz" if not kaldi else ("bulundu" if denetim else "KALDI"), ad, ilk.size(),
			kalan, kose, yetim])
	for w: WeakRef in _dongu:
		if w.get_ref() != null:
			(w.get_ref() as Es).es = null
	_geri_gelen()
	print("KISISIZINTI %s %d durum, %d hata" % ["PASS" if _hata == 0 else "FAIL", DURUM.size() + PARCA.size(), _hata])
	get_tree().quit(0 if _hata == 0 else 1)


## Kişiyi kurar, bir buçuk saniye oynatır, tuttuklarını yazar ve siler; dönen: nesne kimliği → nerede durduğu
func _tur(ad: String) -> Dictionary:
	var k: Node3D = Person.new((DURUM[ad][0] as Dictionary).duplicate()) if DURUM.has(ad) else Node3D.new()
	add_child(k)
	await get_tree().physics_frame
	if DURUM.has(ad):
		_oynat(k as Person, ad)
	else:
		call(PARCA[ad], k)
	var son := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame
	var t := Tara.new()
	t._tar_son = Time.get_ticks_msec() + 20000
	t._tara_dugum(k)
	var r: Dictionary = t._tar
	t.free()
	k.queue_free()
	for i in 5:
		await get_tree().process_frame
	return r


func _oynat(k: Person, ad: String) -> void:
	if DURUM[ad][1] != "":
		k.set_activity(DURUM[ad][1])
	match DURUM[ad][2]:
		"konus": k.talking = true
		"onay": k.rig.onay()
		"alet": k.give_tool("hammer")
		"silah": k.equip("kilij")
		"dongu":
			var t0 := Tutan.new()
			t0.tuttugu = Es.new()
			t0.tuttugu.es = Es.new()
			t0.tuttugu.es.es = t0.tuttugu
			_dongu.append(weakref(t0.tuttugu))
			k.add_child(t0)


func _hayvanlar(n: Node3D) -> void:
	n.add_child(Goat.new())
	for t: String in ["kedi", "kopek"]:
		if preload("res://scripts/npc/dort_ayak.gd").hazir(t):
			n.add_child(preload("res://scripts/npc/dort_ayak.gd").yeni(t, 0.5))


func _at(n: Node3D) -> void:
	Kit.horse(n, Vector3(1, 0, 0))
	Kit.horse(n, Vector3(-1, 0, 0), 0.4, "Walk")


func _donanma(n: Node3D) -> void:
	const DON := preload("res://scripts/level/donanma.gd")
	DON.kayik(n, Vector3(0, 0, -6))
	DON.gemiler(n, [Transform3D(Basis(), Vector3(0, 0, -40)), Transform3D(Basis(), Vector3(12, 0, -40))], "kadirga")


func _kalabalik(n: Node3D) -> void:
	const OY := preload("res://scripts/level/ova_yolu.gd")
	Crowd.place(n, [OY._kisi(Vector3(0, 0, -2), 0.9, Scenery._H_AZAP, "sit_ground"), OY._kisi(Vector3(1, 0, -2), 0.0, Scenery._H_KIRMIZI, ""),
		OY._kisi(Vector3(2, 0, -2), 0.5, Scenery._H_ISCI, "sohbet_el")], false, true)


func _ates(n: Node3D) -> void:
	Vfx.fire(n, Vector3(0, 0, -2))
	Vfx.smoke_wisp(n, Vector3(1, 0, -2))
	Vfx.dust_puff(n, Vector3(2, 0, -2))
	preload("res://scripts/level/flame.gd").blaze(n, 0.6, 1.2, Vector3(0, 0, -4))


func _askerler(n: Node3D) -> void:
	for i in 3:
		var a := Soldier.new(Color("7a2a24"), "stand", ["bork", "turban", "helmet"][i])
		a.position.x = i
		n.add_child(a)


func _kopan(n: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
	mi.mesh = am
	n.add_child(mi)
	var iki := preload("res://scripts/level/ag_kes.gd").sec(mi, func(p: Vector3) -> bool: return p.y > 0.0)
	n.set_meta("iki", iki)
	mi.position = Vector3(0, 3, -2)
	preload("res://scripts/level/savrulan.gd").at(mi, Vector3(1, 3, 0), {"zemin": func(_x: float, _z: float) -> float: return 0.0})


## Şehrin yürüyen kişisi: yakın gövde, uzaktaki donuk ikizi ve ikizin iki adım ağı
func _ikiz(n: Node3D) -> void:
	var g := IstHayatGovde.body("man", 1, false)
	n.add_child(g)
	IstHayatGovde.dress(g, "man", 1, false)
	var tw := IstHayatGovde.twin_mesh("man", 1, false)
	var agl := [tw]
	var is_ := IstHayatGovde.adim_baslat(tw)
	if not is_.is_empty():
		agl.append_array(IstHayatGovde.adim_bitir(tw, is_))
	for m: Mesh in agl:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		n.add_child(mi)


## Bölünmüş hub: iki öğeden yalnız biri kurulur, ikinci kez de kurulur (oyuncu uzaklaşıp dönünce); şehir silinince yarısı kalmamalı
func _hub(n: Node3D) -> void:
	var s := IstSehir.new()
	for i in 2:
		for kat in 3:      # her katmanda başka yarı alınır
			var t := Node3D.new()
			n.add_child(t)
			s._hub_parca_al(t, kat, "saray" if kat == 1 else "sur")
	for l: int in s._hub_parca:
		var kalan: Node = (s._hub_parca[l] as Dictionary).values()[0]
		var bayt := 0
		var gorulen := {}
		for mi: MeshInstance3D in kalan.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh and not gorulen.has(mi.mesh):
				gorulen[mi.mesh] = true
				for si in mi.mesh.get_surface_count():
					for d: Variant in mi.mesh.surface_get_arrays(si):
						bayt += var_to_bytes(d).size() if d != null else 0
		print("KISISIZINTI alinmayan yari: kat=%d %s dugum=%d ag=%d dizi=%.1f MB" % [l, (s._hub_parca[l] as Dictionary).keys()[0], kalan.find_children("*", "", true, false).size() + 1, gorulen.size(), bayt / 1048576.0])
	s.free()



## Önden istenen eşya kullanıldı, süpürge kaydını bıraktı, sonraki bölüm yeniden istedi: boş dönmemeli (eşya elde görünmüyordu)
func _geri_gelen() -> void:
	const EM := preload("res://scripts/player/esya_model.gd")
	var ad := "esya_telefon"
	EM._ps.erase(ad)
	var yol := EM.dosya(ad)
	if ResourceLoader.load_threaded_request(yol, "", true) == OK:
		EM._istek[ad] = true
		while ResourceLoader.load_threaded_get_status(yol) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			OS.delay_msec(5)      # sahte çizici iş parçacığına dayanıksız: bu sırada ana parçacık ağ kurmaz
	var geldi := 0
	for i in 2:
		geldi += 1 if EM._sahne(ad) != null else 0
		EM._ps.erase(ad)
	if geldi < 2:
		_hata += 1
	print("KISISIZINTI %s geri gelen esya: %d/2 (ayni istek ikinci kez alininca %s)" % ["temiz" if geldi == 2 else "KALDI", geldi, ResourceLoader.load_threaded_get(yol)])
