extends Node3D
## Sözler arası aranın gerçek ölçümü: Hud.say art arda; her sözde sesin durduğu ve sıradakinin başladığı an yazılır.
## bash C:/oyun/arac/bassiz.sh res://tests/_cevre/tempo_dene.tscn
const L := [["SPK_TOLGA", "D17E_T_POL"], ["SPK_VLAD", "D17E_V_POL"], ["SPK_TOLGA", "D17E_T_POL_2"], ["SPK_VLAD", "D17E_V_POL_2"],
	["SPK_TOLGA", "D17E_T_POL_3"], ["SPK_VLAD", "D17E_V_POL_3"], ["SPK_FATIH", "D12_F_KEY"], ["SPK_TOLGA", "D12_T_KEY_B_NOBOOK"], ["SPK_FATIH", "D12_F_KEY_B_NO"],
	["SPK_TOLGA", "D43O_T_03"], ["SPK_NIHAT", "D43O_N_05"]]
var hud: Hud
var durdu := -1
var kutu_kapali := 0
var once := false
var ara_acik := false


func _ready() -> void:
	GameState.autotest = false
	hud = Hud.new()
	add_child(hud)
	await get_tree().create_timer(0.5).timeout
	for l in L:
		await hud.say(l[0], l[1])
	print("TEMPO bitti PASS")
	get_tree().quit()


func _process(_d: float) -> void:
	if hud == null:
		return
	var c: bool = hud._voice.playing
	if once and not c:
		durdu = Time.get_ticks_msec()
		kutu_kapali = 0
		ara_acik = true
	if ara_acik and not hud._sub_box.visible:
		kutu_kapali += 1
	if c and not once and durdu > 0:
		print("TEMPO ara=%.2f kutu_kapali_kare=%d -> %s" % [(Time.get_ticks_msec() - durdu) / 1000.0, kutu_kapali, hud.simdiki.get("anahtar", "") if false else hud._voice.stream.resource_path.get_file()])
		ara_acik = false
	once = c
