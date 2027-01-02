extends Node3D
## Paradoks Tarayıcısı (Nihat'ın eli; 3, 7, 11): modelin kendi camında çalışan ekran, yakınlık göstergesi ve bip, G ile
## yayılan dalga. Sahibi (26 Aralık): "o çakma ekran ne ya dışarı taşmış", "elimizde ama ne işe yarıyor anlamadım".
##
## Ekran: modelin cam üçgenleri ayrı yüzeye alınır (cam_ayir), üstüne küçük bir SubViewport'un resmi biner; eğimi, çerçevesi
## ve kenarı modelindir, taşamaz. Çizilenler: dönen iz çizgisi, dalga, yeşilden kırmızıya gösterge, tek satır yazı.
## İşlev: set_yakin(0..1) her kare; tara_* taranan ize göre; dalga() yakındaki izleri parlatır. İşi olmayan yerde ceptedir.

const EN := 256
const BOY := 212
const DALGA_HIZ := 24.0
const DALGA_ARA := 1.6

## Oyuncu (Player); ekran tek başına da çalışır (stüdyo karesi)
var sahip: Node3D
var yakin := 0.0                 # 0 (iz yok) .. 1 (izin dibinde)
var izler := Callable()          # () -> Array[Node3D]: dalganın parlatacağı izler (bölüm verir)
var dalga_oldu := 0              # oyuncu kaç kez dalga yaydı (ilk deneme biter)
var menzil := 30.0               # dalganın izleri parlattığı en uzak yer (m)
var isi := false                 # bu bölümde/evrede işi var mı (bölüm açar: Player.tarayici_ac); yoksa cepte
var cepte := true
var el_yeri := Vector3.ZERO      # Player._animate_hands elin yerine ve dönüşüne ekler
var el_donus := Vector3.ZERO
var _cikis := 0.0                # 0 cepte .. 1 elde
var _kalk := 0.0                 # 0 yanda .. 1 göz hizasına kalkmış (tararken)
var _yk := 0.0
var _durum := ""                 # "" yakınlık · "tara" · "bulundu"
var _tara_k := 0.0
var _ad := ""
var _alt := ""
var _bulundu_t := 0.0
var _yon := INF                  # son dalgada en yakın izin yönü (radyan, oyuncunun önüne göre) ve uzaklığı
var _uzak := INF
var _yon_t := 0.0
var _dalga_t := 0.0
var _bekle := 0.0
var _bip := 0.0
var _ciz_t := 0.0
var _vp: SubViewport
var _ek: Control
var _cam: MeshInstance3D
var _mat: ShaderMaterial


# ---------------------------------------------------------------- cam

static var _ag_govde: ArrayMesh
static var _ag_cam: ArrayMesh


## Modelin camı: çerçevenin içinde, çerçeveden 4 mm aşağıda duran üçgenler. Köşeler pişmiş ağda (EsyaModel._yerlestir:
## eşyanın yönünde, modelin ölçüsünde) aranır; camın dört köşesi aşağıda, modelin ön görünüşünden ölçüldü.
const C_SU := Vector3(-0.1473, 0.026, -0.0964)      # sol üst, sağ üst, sol alt, sağ alt
const C_GU := Vector3(0.0691, 0.048, -0.0964)
const C_SA := Vector3(-0.1536, 0.097, 0.0964)
const C_GA := Vector3(0.0618, 0.120, 0.0964)


static func cam_ayir(govde: Node3D) -> MeshInstance3D:
	var inst := govde.get_node_or_null("GModel")
	if inst == null:
		return null
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if _ag_cam == null:
			_ayir(mi.mesh)
		if _ag_cam == null or _ag_govde == null:
			return null
		var m := mi.get_active_material(0)
		mi.mesh = _ag_govde
		mi.set_surface_override_material(0, m)
		var c := MeshInstance3D.new()
		c.name = "Cam"
		c.mesh = _ag_cam
		c.transform = mi.transform
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.get_parent().add_child(c)
		return c
	return null


static func _ayir(src: Mesh) -> void:
	if src == null or src.get_surface_count() == 0:
		return
	var a := src.surface_get_arrays(0)
	if a.size() <= Mesh.ARRAY_INDEX or not (a[Mesh.ARRAY_INDEX] is PackedInt32Array):
		return
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ex := (C_GU - C_SU + C_GA - C_SA) * 0.5
	var ez := (C_SA - C_SU + C_GA - C_GU) * 0.5
	var dik := ez.cross(ex).normalized()
	var orta := (C_SU + C_GU + C_SA + C_GA) * 0.25
	var ic := PackedByteArray()
	ic.resize(v.size())
	for i in v.size():
		var p := v[i]
		var h := (p - orta).dot(dik)
		ic[i] = int(p.x > -0.1685 and p.x < 0.0845 and p.z > -0.1035 and p.z < 0.0975 and h > -0.012 and h < 0.0225)
	var govde := PackedInt32Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var say := 0
	for t in range(0, ix.size(), 3):
		var i0 := ix[t]
		var i1 := ix[t + 1]
		var i2 := ix[t + 2]
		var cam := ic[i0] + ic[i1] + ic[i2] == 3
		if cam:
			var n := (v[i2] - v[i0]).cross(v[i1] - v[i0]).normalized()      # Godot'ta ön yüz saat yönünde
			cam = n.dot(dik) > 0.75
		if not cam:
			govde.append(i0)
			govde.append(i1)
			govde.append(i2)
			continue
		say += 1
		for i in [i0, i1, i2]:
			var p := v[i]
			var k := clampf((p.z - C_SU.z) / (C_SA.z - C_SU.z), -0.1, 1.1)
			var sol := lerpf(C_SU.x, C_SA.x, k)
			var sag := lerpf(C_GU.x, C_GA.x, k)
			var uv := Vector2((p.x - sol) / (sag - sol), k)
			st.set_uv(uv)
			# Yansıma için tek parça bombe (modelin camı sekiz düz üçgen: yansıma köşeli kırılıyordu)
			st.set_normal((dik + ex.normalized() * (uv.x - 0.5) * 0.5 + ez.normalized() * (uv.y - 0.5) * 0.5).normalized())
			st.add_vertex(p)
	if say < 8:
		push_warning("tarayici: cam ucgenleri bulunamadi (%d)" % say)
		return
	_ag_cam = st.commit()
	var b := a.duplicate()
	b[Mesh.ARRAY_INDEX] = govde
	b[Mesh.ARRAY_TANGENT] = null
	_ag_govde = ArrayMesh.new()
	_ag_govde.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)


## Prosedürel gövdenin düz camı (model kapalıyken)
static func duz_cam(ust: Node3D, boy: Vector2, yer: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "Cam"
	var q := PlaneMesh.new()
	q.size = boy
	m.mesh = q
	m.position = yer
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(m)
	return m


const CAM_KOD := """
shader_type spatial;
render_mode cull_back, shadows_disabled, specular_schlick_ggx;
uniform sampler2D ekran : source_color, filter_linear, repeat_disable;
uniform float guc = 1.35;
varying vec3 yer;
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 c = UV - 0.5;
	vec2 u = 0.5 + c * (1.0 + 0.16 * dot(c, c));      // tüpün bombesi
	u.y *= 1.13;      // cam çerçevenin içinde: ön dudağı alt şeridi hep örtüyor, görüntü üstte kalan kısma sığar (alt yazı kesiliyordu)
	float t = TIME;
	float ani = step(0.982, fract(sin(floor(t * 8.0)) * 43758.5453));
	u.x += sin(u.y * 70.0 + t * 31.0) * 0.0010 + ani * 0.014 * sin(u.y * 31.0 + t * 90.0);
	u.y += ani * 0.006;
	float kenar = smoothstep(0.0, 0.035, min(min(u.x, 1.0 - u.x), min(u.y, 1.0 - u.y)));
	vec3 e = texture(ekran, clamp(u, 0.0, 1.0)).rgb;
	vec2 p = vec2(1.6 / 256.0, 1.6 / 212.0);          // fosforun yayılması
	e = e * 0.72 + 0.10 * (texture(ekran, u + vec2(p.x, 0.0)).rgb + texture(ekran, u - vec2(p.x, 0.0)).rgb
		+ texture(ekran, u + vec2(0.0, p.y)).rgb + texture(ekran, u - vec2(0.0, p.y)).rgb);
	float sik = clamp(1.4 - fwidth(u.y) * 106.0 * 2.2, 0.0, 1.0);      // uzaktan satırlar harelenmesin
	e *= 1.0 - 0.22 * sik * (0.5 + 0.5 * sin(u.y * 106.0 * 6.28318));
	e *= 0.95 + 0.05 * sin(t * 47.0);
	e *= 1.0 + 0.16 * smoothstep(0.10, 0.0, abs(fract(u.y * 0.5 - t * 0.11) - 0.5));      // yavaşça inen parlak şerit
	e *= 1.0 - 0.75 * smoothstep(0.10, 0.62, dot(c, c) * 1.35);
	// Cam: ortamı yansıtan koyu yüzey, üstünde bakışla kayan yumuşak pencere parıltısı
	vec3 n = normalize(NORMAL);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-normalize(VIEW), n), 0.0)).xyz;
	float az = atan(r.x, r.z);
	float pen = smoothstep(0.30, 0.16, abs(fract(az * 0.4775 + 0.31) - 0.5)) * smoothstep(0.25, 0.5, r.y) * smoothstep(0.93, 0.72, r.y);
	pen *= 1.0 - 0.7 * smoothstep(0.03, 0.0, abs(fract(az * 0.4775 + 0.31) - 0.5));
	float fr = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.012, 0.03, 0.024);
	METALLIC = 0.0;
	ROUGHNESS = 0.30;      // tek lambanın beyaz noktası yazının üstüne düşüyordu
	SPECULAR = 0.28;
	EMISSION = min(e * kenar * guc, vec3(0.86)) + vec3(0.62, 0.78, 0.74) * (pen * 0.055 + fr * 0.05);
}
"""


## Ekranı kurar: cam ağı verilmezse (model kapalı, prosedürel gövde) küçük bir düz levha
func kur(cam: MeshInstance3D) -> void:
	_cam = cam
	_vp = SubViewport.new()
	_vp.size = Vector2i(EN, BOY)
	_vp.disable_3d = true
	_vp.gui_disable_input = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_ek = Control.new()
	_ek.size = Vector2(EN, BOY)
	_ek.draw.connect(_ciz)
	_vp.add_child(_ek)
	var g := Shader.new()
	g.code = CAM_KOD
	_mat = ShaderMaterial.new()
	_mat.shader = g
	_mat.set_shader_parameter("ekran", _vp.get_texture())
	_cam.material_override = _mat


# ---------------------------------------------------------------- hâl

static func renk(v: float) -> Color:
	if v < 0.5:
		return Color("35f0a0").lerp(Color("ffc23a"), v * 2.0)
	return Color("ffc23a").lerp(Color("ff4f3e"), v * 2.0 - 1.0)


## Üstteki yakınlık çubuğu tarayıcının ekranıyla aynı renkte (yeşil → sarı → kırmızı)
static func gosterge(hud: Node, v: float) -> void:
	hud.set_chase(hud.tr("UI_SCANNER"), v, true, false)
	hud._chase_bar.color = renk(v)


static func tus() -> String:
	return "RT" if GameState.pad else GameState.key_name("use_item")


## E ile yakından tarama: alet göz hizasına kalkar, iz ışır, çevresinde küçük halkalar yayılır
var _tara_n: Node3D

func tara_basla(n: Node3D = null) -> void:
	_durum = "tara"
	_tara_k = 0.0
	_tara_n = n
	if n != null:
		_parla(n, 0.0, false)


func tara_ilerle(k: float) -> void:
	_tara_k = clampf(k, 0.0, 1.0)
	if is_instance_valid(_tara_n) and _tara_n.is_inside_tree():
		_halka(_tara_n.global_position, 1.5, 3.4, renk(_tara_k))


## Taranan şeyin adı ve bir satır sonuç ekranda birkaç saniye kalır
func tara_bitti(ad: String, alt := "", sure := 6.0) -> void:
	_durum = "bulundu"
	_ad = ad
	_alt = alt if alt != "" else tr("UI_TARA_KAYIT")
	_bulundu_t = sure
	_kart_kapat()


func tara_sil() -> void:
	_durum = ""


func _elde() -> bool:
	return _cam != null and _cam.is_visible_in_tree()


## Konuşurken ve seçim yaparken cebe girer (elinde aletle muhatabının yüzüne tutuyordu); tarama sürerken elde kalır
## Söz başladıysa oyuncu serbest kalana dek sürer: iki söz arasında (form uzatılırken, çaya otururken) bir çıkıp bir giriyordu
var _konustu := false

func _konusuyor() -> bool:
	if sahip == null or not sahip.frozen:
		_konustu = false
		return false
	var h := get_tree().get_first_node_in_group("hud") as Hud
	_konustu = _konustu or (h != null and (h.line_open or h.is_choosing() or h.chain_busy()))
	return _konustu


const CEP_YER := Vector3(0.05, -0.55, 0.04)
const CEP_DON := Vector3(16, 0, 0)      # ön kol da aşağıda kalır: ters yatınca dirsek kameraya giriyor, el uzanırken kol ekranı kapatıyordu
const KALK_YER := Vector3(-0.045, 0.060, 0.085)      # taranan iz ekranın ortasında, aletin solunda görünür kalır
const KALK_DON := Vector3(20, 7, 0)      # ekran göze döner

## Cebe girme/çıkma: el kadrajın altına iner, alet orada saklanır, el boş (açık) kalkabilir durumda bekler
## Elde gösterilen bir şey (form, çay) varken cepte bekler: konuşma biter bitmez çıkıp formun önüne geliyor, kollar çapraz duruyordu
func _gosteriyor() -> bool:
	var e = sahip._prop_item
	return is_instance_valid(e) and not e.is_queued_for_deletion() and e.visible


## Hologram oynarken göz hizasından iner: cihaz, anlatılan hologramın tam üstünü örtüyordu (bölüm 7)
var indir := false

func _el(delta: float) -> void:
	if sahip == null:
		return
	if not isi and _kart != null:
		_kart_kapat()
	if _kart != null and is_instance_valid(_kart):
		_kart.visible = not _konusuyor()      # yüz yüze konuşurken kart çekilir, konuşma bitince geri gelir
	var ister: bool = isi and (_durum != "" or _dalga_t > 0.0 or not _konusuyor()) and not (cepte and _gosteriyor()) and not sahip.seated
	_cikis = move_toward(_cikis, 1.0 if ister else 0.0, delta * 3.2)
	var kalkik := ister and not indir and (_durum == "tara" or _dalga_t > 0.0 or _yon_t > 0.6 or (_durum == "bulundu" and _bulundu_t > 2.6))
	_kalk = move_toward(_kalk, 1.0 if kalkik else 0.0, delta * 3.6)
	var c := 1.0 - smoothstep(0.0, 1.0, _cikis)
	var k := smoothstep(0.0, 1.0, _kalk) * (1.0 - c)
	el_yeri = CEP_YER * c + KALK_YER * k
	el_donus = CEP_DON * c + KALK_DON * k
	var cep := _cikis <= 0.02
	if cep != cepte:
		cepte = cep
		sahip.tarayici_gorun()
	# Tutuş: başka bir iş (iki el, kart uzatma) eli kullanırken dokunulmaz, bitince doğru duruşa döner
	var rig: Node3D = sahip.rig
	if rig != null and rig.palm != null and sahip._both_r == Vector3.INF and sahip._ver_poz == "":
		var g := "open" if cepte else "scanner"
		if rig.grip != g and rig.grip in ["open", "scanner"]:
			rig.pose(g)


func _unhandled_input(event: InputEvent) -> void:
	if not isi or cepte or sahip == null or sahip.frozen or sahip.is_down or GameState.autotest:
		return
	if GameState.yeni_basis(event, "use_item"):
		dalga()
		get_viewport().set_input_as_handled()


## İlk ele alışta: adı, ne işe yaradığı ve tuşu (sağ üstte, bildirim sütununda); sonraki bölümlerde yalnız adı ve tuşu
func tanit(hud: Node) -> void:
	if GameState.autotest:
		return
	var bilir: bool = GameState.flags.get("tarayici_bilir", false)
	GameState.flags["tarayici_bilir"] = true
	var p: PanelContainer = hud._panel()
	var k := VBoxContainer.new()
	k.add_theme_constant_override("separation", 6)
	p.add_child(k)
	k.add_child(hud._label(tr("UI_TARA_AD"), 23, Color("7dffc4")))
	for a: Array in [["UI_TARA_NE", Color("f2e6c9")], ["UI_TARA_TUS", Color("ffd98a")]].slice(1 if bilir else 0):
		var t := tr(a[0])
		var l: Label = hud._label(t % tus() if "%s" in t else t, 19, a[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380
		k.add_child(l)
	_kart_kapat()
	_kart = p
	_ne = null if bilir else k.get_child(1)
	_ne_t = NE_SN
	hud.kose_koy(p, 3600.0)      # süreyle değil, oyuncu yapınca kapanır: ilk dalga ya da ilk biten tarama


## Tanıtım kartı: işi görüldü (dalga yayıldı, iz tarandı) ya da tarayıcının işi bitti
var _kart: Control
## Ne işe yaradığını anlatan üç satır okunacak süre durur, sonra adı ve tuşu kalır: kart ilk taramaya dek (kimi oyuncuda
## dakikalarca) ekranın sağ üstünü, Tercüman çadırının adını örtüyordu
const NE_SN := 14.0
var _ne: Control
var _ne_t := 0.0

func _ne_say(delta: float) -> void:
	if _ne == null or not is_instance_valid(_ne) or not is_instance_valid(_kart) or not _kart.visible:
		return
	_ne_t -= delta
	_ne.modulate.a = clampf(_ne_t, 0.0, 1.0)
	if _ne_t <= 0.0:
		_ne.visible = false
		_ne = null
		_kart.reset_size()


func _kart_kapat() -> void:
	var p := _kart
	_kart = null
	if p == null or not is_instance_valid(p) or p.is_queued_for_deletion():
		return
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func _exit_tree() -> void:
	if _kart != null and is_instance_valid(_kart):
		_kart.queue_free()


func _process(delta: float) -> void:
	_el(delta)
	_ne_say(delta)
	_yk = lerpf(_yk, yakin, clampf(delta * 5.0, 0.0, 1.0))
	_bekle = maxf(0.0, _bekle - delta)
	_yon_t = maxf(0.0, _yon_t - delta)
	_dalga_t = maxf(0.0, _dalga_t - delta)
	if _durum == "bulundu":
		_bulundu_t -= delta
		if _bulundu_t <= 0.0:
			_durum = ""
	if not _elde():
		return
	_ciz_t -= delta
	if _ciz_t <= 0.0:
		_ciz_t = 0.045
		_ek.queue_redraw()
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Bip: iz menzildeyken yaklaştıkça sıklaşır ve incelir
	if _durum == "" and yakin > 0.02 and not GameState.autotest:
		_bip -= delta
		if _bip <= 0.0:
			var h := get_tree().get_first_node_in_group("hud") as Hud
			var soz := h != null and h.line_open      # söz sürerken seyrek ve kısık
			_bip = lerpf(1.9, 0.24, yakin) * (2.0 if soz else 1.0)
			Audio.sfx("radio_beep", -25.0 + yakin * 9.0 - (9.0 if soz else 0.0), 1.45 + yakin * 0.75)


# ---------------------------------------------------------------- dalga (G)

## Tarayıcı kalkar, yerden bir ışık halkası yayılır; menzildeki izler halka değince parlar. En yakınının yönü ve uzaklığı
## ekranda kalır. Döner: yayıldı mı
func dalga() -> bool:
	if _bekle > 0.0 or sahip == null or not sahip.is_inside_tree():
		return false
	_bekle = DALGA_ARA
	_dalga_t = 1.4
	dalga_oldu += 1
	_kart_kapat()
	if _durum == "bulundu":
		_durum = ""
	Audio.sfx("radio_beep", -9.0, 0.72)
	Audio.sfx("esinti", -12.0, 1.18)
	var o := sahip.global_position
	_halka(o + Vector3(0, 0.6, 0), menzil, DALGA_HIZ, renk(yakin))
	_yon = INF
	_uzak = INF
	var l: Array = izler.call() if izler.is_valid() else []
	for n in l:
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
			continue
		var f := (n as Node3D).global_position - o
		var d := f.length()
		if d < _uzak:
			_uzak = d
			var y := sahip.global_basis.inverse() * f
			_yon = atan2(y.x, -y.z) if d <= menzil else INF
		if d <= menzil:
			_parla(n, d / DALGA_HIZ)
	_yon_t = 3.2 if _uzak < INF else 0.0
	return true


## Bütün yüzeylerin üstünden geçen halka: derinlikten dünya yeri bulunur, engebede ve merdivende de yere oturur
const DALGA_KOD := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 orta;
uniform vec3 renk : source_color = vec3(0.21, 0.94, 0.63);
uniform float cap = 0.0;
uniform float en_cok = 30.0;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	float d = texture(derinlik, SCREEN_UV).r;
	vec4 g = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
	g.xyz /= g.w;
	vec3 w = (INV_VIEW_MATRIX * vec4(g.xyz, 1.0)).xyz;
	float r = distance(w, orta);
	float f = r - cap;
	float kalin = 0.05 + cap * 0.008;
	float bas = smoothstep(kalin, 0.0, abs(f));
	float iz = f < 0.0 ? exp(f * 0.75) : 0.0;
	vec2 q = abs(fract(w.xz * 1.0) - 0.5);
	float ag = smoothstep(0.47, 0.5, max(q.x, q.y)) * smoothstep(14.0, 4.0, r);
	float son = 1.0 - smoothstep(en_cok * 0.55, en_cok, cap);
	float el = smoothstep(0.75, 1.1, -g.z);           // kendi eline boya sürmesin
	float a = (bas * 0.85 + iz * 0.10 + iz * ag * 0.30) * son * el * step(d, 0.99999);
	ALBEDO = renk * a;
	ALPHA = 1.0;
}
"""
static var _dalga_g: Shader


func _halka(o: Vector3, en: float, hiz: float, rk: Color) -> void:
	if GameState.autotest and not GameState.pace:
		return
	if _dalga_g == null:
		_dalga_g = Shader.new()
		_dalga_g.code = DALGA_KOD
	var m := ShaderMaterial.new()
	m.shader = _dalga_g
	m.render_priority = 60
	m.set_shader_parameter("orta", o)
	m.set_shader_parameter("en_cok", en)
	m.set_shader_parameter("renk", rk)
	var mi := MeshInstance3D.new()
	mi.name = "TarayiciDalga"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mi.mesh = q
	mi.material_override = m
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.set_meta("transient", true)
	var kok: Node = get_tree().current_scene
	if kok == null:
		kok = sahip.get_parent()
	kok.add_child(mi)
	mi.global_position = o
	var tw := mi.create_tween()
	tw.tween_method(func(c: float): m.set_shader_parameter("cap", c), minf(0.4, en * 0.1), en, en / hiz)
	tw.tween_callback(mi.queue_free)


const PARLA_KOD := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(0.21, 0.94, 0.63);
uniform float guc = 0.0;
void fragment() {
	float k = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = renk * guc * (0.28 + 0.75 * k);
	ALPHA = 1.0;
}
"""
const SUTUN_KOD := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(0.21, 0.94, 0.63);
uniform float guc = 0.0;
void fragment() {
	float k = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float c = 0.8 + 0.2 * sin(UV.y * 90.0 + TIME * 14.0);
	ALBEDO = renk * guc * k * c * pow(1.0 - UV.y, 0.0) * smoothstep(0.0, 0.85, UV.y) * 0.5;
	ALPHA = 1.0;
}
"""
static var _parla_g: Shader
static var _sutun_g: Shader


## İz parlar: kendi yüzeyi ışır, üstünde kısa bir ışık sütunu yükselir (uzaktan yeri seçilsin)
func _parla(n: Node3D, gec: float, sutun := true) -> void:
	if GameState.autotest and not GameState.pace:
		return
	if _parla_g == null:
		_parla_g = Shader.new()
		_parla_g.code = PARLA_KOD
		_sutun_g = Shader.new()
		_sutun_g.code = SUTUN_KOD
	var rk := renk(yakin)
	var m := ShaderMaterial.new()
	m.shader = _parla_g
	m.set_shader_parameter("renk", rk)
	var ortulen: Array = []
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var gi := g as MeshInstance3D
		if gi.is_visible_in_tree() and gi.material_overlay == null and gi.name != "Marker" and not gi.has_meta("no_glow"):
			gi.material_overlay = m
			ortulen.append(weakref(gi))
	var sm := ShaderMaterial.new()
	sm.shader = _sutun_g
	sm.set_shader_parameter("renk", rk)
	var s := MeshInstance3D.new()
	s.name = "TarayiciIsik"
	var c := CylinderMesh.new()
	c.top_radius = 0.2
	c.bottom_radius = 0.26
	c.height = 1.7
	c.radial_segments = 20
	c.cap_top = false
	c.cap_bottom = false
	s.mesh = c
	s.material_override = sm
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.set_meta("no_walk", true)
	s.set_meta("transient", true)
	n.get_parent().add_child(s)
	s.global_position = n.global_position + Vector3(0, 0.85, 0)
	s.visible = sutun
	var tw := s.create_tween()
	tw.tween_interval(gec)
	if sutun:
		tw.tween_callback(func(): Audio.sfx("radio_beep", -15.0, 2.0))
	tw.tween_method(func(k: float):
		m.set_shader_parameter("guc", k)
		sm.set_shader_parameter("guc", k), 0.0, 1.0, 0.16)
	tw.tween_interval(1.1)
	tw.tween_method(func(k: float):
		m.set_shader_parameter("guc", k)
		sm.set_shader_parameter("guc", k), 1.0, 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		for w in ortulen:
			var gi = (w as WeakRef).get_ref()
			if gi is MeshInstance3D and gi.material_overlay == m:
				gi.material_overlay = null
		s.queue_free())


# ---------------------------------------------------------------- ekranın çizimi

func _yaz(p: Vector2, s: String, boy: int, c: Color, en := -1.0, hiza := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := _ek.get_theme_default_font()
	if en > 0.0:
		while boy > 12 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > en:
			boy -= 1
	_ek.draw_string(f, p, s, hiza, en, boy, c)


func _ciz() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var v := _yk
	var r := renk(v)
	if _durum == "tara":
		r = renk(_tara_k)
	elif _durum == "bulundu":
		r = Color("9dffd6")
	var koyu := Color(r.r * 0.16, r.g * 0.16, r.b * 0.16)
	_ek.draw_rect(Rect2(0, 0, EN, BOY), Color(0.004, 0.02, 0.016))
	_ek.draw_rect(Rect2(0, 0, EN, BOY), Color(koyu, 0.35))
	for i in range(1, 8):
		_ek.draw_line(Vector2(i * 32, 0), Vector2(i * 32, BOY), Color(r, 0.07), 1.0)
	for i in range(1, 7):
		_ek.draw_line(Vector2(0, i * 32 - 8), Vector2(EN, i * 32 - 8), Color(r, 0.07), 1.0)
	if _durum == "bulundu":
		_ciz_bulundu(t, r)
		return
	_ciz_radar(t, v, r)
	_ciz_gosterge(v if _durum == "" else _tara_k)
	# Altta dalga izi: iz yaklaştıkça büyür
	var gen := 3.0 + v * 15.0 + (14.0 if _dalga_t > 0.0 or _durum == "tara" else 0.0)
	var nk := PackedVector2Array()
	for i in 53:
		var x := 14.0 + i * 4.4
		var z := sin(i * 0.55 - t * 9.0) * 0.6 + sin(i * 1.37 + t * 13.0) * 0.4
		nk.append(Vector2(x, 148.0 + z * gen * (0.35 + 0.65 * sin(i / 52.0 * PI))))
	_ek.draw_polyline(nk, Color(r, 0.35), 5.0)
	_ek.draw_polyline(nk, r, 2.0, true)
	var s := ""
	if _durum == "tara":
		s = tr("UI_SCANNING")
	elif _yon_t > 0.0 and _uzak < INF:
		s = "%d m" % int(round(_uzak))
	elif v < 0.02:
		s = tr("UI_TARA_YOK")
	elif v < 0.45:
		s = tr("UI_TARA_UZAK")
	elif v < 0.86:
		s = tr("UI_TARA_YAKIN")
	else:
		s = tr("UI_TARA_DIP")
	_yaz(Vector2(14, 198), s, 32, r, 228.0, HORIZONTAL_ALIGNMENT_CENTER)


func _ciz_radar(t: float, v: float, r: Color) -> void:
	var o := Vector2(100, 68)
	for k in 3:
		_ek.draw_arc(o, 18.0 + k * 18.0, 0, TAU, 40, Color(r, 0.28), 1.5, true)
	_ek.draw_line(o - Vector2(56, 0), o + Vector2(56, 0), Color(r, 0.2), 1.0)
	_ek.draw_line(o - Vector2(0, 56), o + Vector2(0, 56), Color(r, 0.2), 1.0)
	# Dönen iz çizgisi ve sönen kuyruğu
	var a := fmod(t * (2.2 + v * 3.0), TAU)
	for k in 12:
		var a0 := a - k * 0.085
		_ek.draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(a0) * 55.0, o + Vector2.from_angle(a0 - 0.095) * 55.0]),
				Color(r, 0.34 * (1.0 - k / 12.0)))
	_ek.draw_line(o, o + Vector2.from_angle(a) * 55.0, r, 2.5, true)
	# İzin halkası: yaklaştıkça ortaya daralır (yön yalnız dalgadan sonra görünür)
	if v > 0.02:
		var h := lerpf(52.0, 7.0, v)
		var nb := 0.55 + 0.45 * sin(t * (4.0 + v * 14.0))
		_ek.draw_arc(o, h, 0, TAU, 36, Color(r, 0.35 + 0.5 * nb), 2.0 + v * 3.0, true)
	if _yon_t > 0.0 and _yon != INF:
		var d := o + Vector2(sin(_yon), -cos(_yon)) * lerpf(14.0, 50.0, clampf(_uzak / menzil, 0.0, 1.0))
		_ek.draw_circle(d, 9.0, Color(r, 0.35))
		_ek.draw_circle(d, 5.0, Color(1, 1, 1, 0.95))
	if _dalga_t > 0.0:
		_ek.draw_arc(o, 56.0 * (1.0 - fmod(_dalga_t, 0.7) / 0.7), 0, TAU, 36, Color(1, 1, 1, 0.7), 2.5, true)


## Sağda dik yakınlık göstergesi: alttan yeşil, ortada sarı, tepede kırmızı
func _ciz_gosterge(v: float) -> void:
	for i in 9:
		var k := i / 8.0
		var dolu := v > 0.02 and v >= k * 0.92
		_ek.draw_rect(Rect2(196, 112 - i * 12.4, 42, 9), Color(renk(k), 1.0 if dolu else 0.16))


func _ciz_bulundu(t: float, r: Color) -> void:
	var yn := 0.75 + 0.25 * sin(t * 7.0)
	_ek.draw_rect(Rect2(10, 12, EN - 20, 92), Color(r, 0.10))
	_ek.draw_rect(Rect2(10, 12, EN - 20, 92), Color(r, 0.8 * yn), false, 2.5)
	# Adı uzunsa iki satır
	var f := _ek.get_theme_default_font()
	var ad := _ad.to_upper() if TranslationServer.get_locale().begins_with("en") else _ad.replace("i", "İ").to_upper()
	if f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x > 216.0 and " " in ad:
		var i := ad.rfind(" ")
		_yaz(Vector2(18, 50), ad.substr(0, i), 30, r, 220.0, HORIZONTAL_ALIGNMENT_CENTER)
		_yaz(Vector2(18, 88), ad.substr(i + 1), 30, r, 220.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_yaz(Vector2(18, 70), ad, 34, r, 220.0, HORIZONTAL_ALIGNMENT_CENTER)
	var nk := PackedVector2Array()
	for i in 53:
		nk.append(Vector2(14.0 + i * 4.4, 134.0 + sin(i * 0.8 - t * 6.0) * 8.0 * sin(i / 52.0 * PI)))
	_ek.draw_polyline(nk, r, 2.0, true)
	_yaz(Vector2(14, 194), _alt, 28, r, 228.0, HORIZONTAL_ALIGNMENT_CENTER)
