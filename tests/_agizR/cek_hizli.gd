extends "res://tests/_agizO/cek.gd"
## agizR tur 3 ÇEKİM HIZI (yalnız çekim aracı; oyun/ağız kodu değişmez): tests/_agizO/cek.gd + satır başından (BAS) ÖNCEKİ
## karelerde 3B çizim çözünürlüğü düşük (Viewport.scaling_3d_scale = HIZLI_OLCEK; o kareler kesimde atılır, şeride/ölçüye
## girmez). --tam_kare=<n> karesinden ya da BAS (line_shown / ses baştan) anından itibaren tam çözünürlük (1,0). Yazılım
## çizicide (llvmpipe) kurulum kareleri çekim süresinin çoğunu alıyordu (tur 2: 1080 oyun çekimi 50–60 dk, üç OOM).
## Kullanım: tests/_agizR/cek.sh içinden SAHNE=res://tests/_agizR/cek_hizli.tscn, TAM_KARE=<n>.
## --uc_kapali (cek.sh UC_KAPALI=1): aynı karelerde 3B hiç çizilmez (Viewport.disable_3d; 26'da ¼ ölçekte bile kare başına
## ≈ 40 sn; llvmpipe iş parçacıkları Godot CPU'sunun ≈ 2/3'ü). Yüz sistemi ekranda olmayı frustum hesabıyla bulur (çizimden bağımsız).
const HIZLI_OLCEK := 0.25
var _tam_kare := -1
var _olcek_tam := false
var _uc_kapali := false


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tam_kare="):
			_tam_kare = int(a.get_slice("=", 1))
		elif a == "--uc_kapali":
			_uc_kapali = true
	if _tam_kare > 0 and not _olcek_tam:
		get_tree().root.scaling_3d_scale = HIZLI_OLCEK
		if _uc_kapali:
			get_tree().root.disable_3d = true


func _process(dt: float) -> void:
	if _tam_kare > 0 and not _olcek_tam and (Engine.get_frames_drawn() >= _tam_kare or _bas_basildi or _sbas >= 0):
		get_tree().root.scaling_3d_scale = 1.0
		get_tree().root.disable_3d = false
		_olcek_tam = true
		print("AGIZR TAM_OLCEK kare=%d" % Engine.get_frames_drawn())
	super._process(dt)
