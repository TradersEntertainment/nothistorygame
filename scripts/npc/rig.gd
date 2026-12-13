class_name Rig
extends RefCounted
## Yordamsal karakter animasyonu (Person, Hikmet, Soldier ortak).
## Yürüme hızı konumun kareler arası değişiminden ölçülür: tween'le taşınan (uçan, yürütülen) karakterler
## de kendiliğinden yürür. Boşta nefes, bakınma, göz kırpma; konuşurken baş sallama ve kol jestleri.
## emote() tepki animasyonlarını oynatır; o sırada ve lock > 0 iken uzuvlara dokunulmaz.

var owner: Node3D
var body: Node3D
var head: Node3D
var arm_l: Node3D
var halay_offset := 0.0      # halayda/alkışta ritim kayması (herkes aynı vuruşta ama kıpır kıpır)
var halay_bpm := 104.0
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var knee_l: Node3D        # isteğe bağlı eklemler (CharKit): diz ve dirsek
var knee_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var eyes: Node3D          # isteğe bağlı: göz kırpma
var brows: Node3D         # isteğe bağlı: kaş
var arm_rest_z := 0.1     # kolların gövdeden açıklığı (dinlenme)
var lock := 0
## Sokak gözü (scripts/street_eye.gd): bu kadar saniye oyuncuya bakar (uzaktan da; baş omuz üstünden döner, gövde dönmez)
var stare_t := 0.0
var speed := 0.0
## Sürekli iş hareketi: "" (yok), "sit" (tabureye), "sit_ground" (yere bağdaş), "stir" (kazan karıştırır),
## "hammer" (çekiç), "chop" (doğrar), "write" (yere oturmuş yazar), "paint" (fırça), "carry" (önünde yük; yürürken de),
## "dig" (bel/kürekle kazar), "sweep" (süpürür), "saw" (testere) — aleti Person/Soldier.give_tool verir (yayma P0),
## "whittle" (taburede oturur, sol elde sopa, sağ elde bıçak: sopayı kendinden dışarı doğru yontar; Person araçları verir).
## Konuşurken el işleri durur (oturuşlar sürer), konuşma bitince devam eder.
var activity := ""
## Kalkan başın üstünde (ok yağmuru): 0 yok, 1 sol kol (sağ el serbest: kova), 2 iki kol. Yürürken de sürer.
var shield_up := 0
## Kürek evresi (0..1, 0 = pala suya girer), "row" işi için; -1 ise kendi temposuyla çeker, ROW_REST ise kürek
## başında dinlenir (kayık durgun). Kürek tutan kürekçinin kollarını ve küreği OarGrip yönetir.
var row_phase := -1.0
const ROW_REST := -2.0
## El feneri tutan sağ kol (Person.equip("flashlight")): kol öne uzanmış, fener ileri ve biraz aşağı yanar; yürürken,
## dururken ve konuşurken kol yerinde kalır (yalnız sol kol sallanır ve jest yapar).
var beam_arm := false

var _t := 0.0
var _last_pos := Vector3.INF
var _walk_phase := 0.0
var _blink_t := 2.0
var _eyes_shut := 0.0
var _look_t := 1.0
var _look_yaw := 0.0
var _look_pitch := 0.0
var _gesture_t := 0.0
var _gesture := Vector4.ZERO      # sağ kol x, sağ kol z, sol kol x, sol kol z
var _gesture_el := Vector2.ZERO   # model jestinde dirsekler (sağ, sol)
## 0.99.138 (sahibi: "kollar açık, A-pozunda"): kişiye GDeri modeli giydirildi. Bebeğin konuşma jestleri iri, yuvarlak
## gövdesi için kolları yana açıyordu (0,6 rad); ince modelde aynı açı kolları T/A pozuna kaldırıyordu. Modelde jestler
## elleri gövdenin önüne getirir: kol az açılır, dirsek bükülür (JEST_MODEL).
var model_kol := false
## Koltuğun altında eşya (Person.tuck): sol kol gövdeye yakın, hafif açık (eşyanın kalınlığı kadar), ön kol biraz önde;
## yürürken az sallanır, konuşurken jest yalnız sağ kolla
var tuck_l := false
const TUCK_Z := 0.16
const TUCK_EL := -0.55
## Model jestleri: [sağ kol x, sağ açılma, sol kol x, sol açılma, sağ dirsek, sol dirsek, sağ burulma, sol burulma,
## sağ avuç, sol avuç]. Açılma dinlenme açıklığının (arm_rest_z) üstüne, dışa +: GDeri dinlenme açıklığını geri aldığından
## modelde kolun gövdeden açılması budur (her sınıfta aynı). Burulma üst kolun kendi ekseninde (dışa +: ön kol dışa açılır),
## avuç ön kol ekseninde (+: avuç yukarı); ikisini GDeri uygular (bebekte karşılıkları yok).
## 0.99.144 (17 Nihat, "penguen": dirsekler gövdeye yapışık, ön kollar bel hizasında ileri, bilek geriye bükük, el kalçada):
## eski z mutlaktı; dinlenme açıklığı geri alınınca kol gövdeye dönüyor, _kol_sark kalanı da içe çekiyordu (Nihat'ta üst kol
## 9-22° içe, dirsek göğsün önünde gövdeye yapışık); 1,1 rad bükük dirsek ön kolu bel hizasında ileri uzatıyordu. Şimdi üst
## kol 13-20° açık ve biraz önde, bilek düz, avuç yukarıya dönük; jest yapmayan kol gevşek sarkar. Jest yapan ön kol dışa
## 25-50° açılır (burulma): öne açılınca (dışa ≤ 25°) sağ kol 3/4 kameraya doğru uzanıyor, el ön kolsuz kalçada görünüyordu
## (17 ve 10a 1on34 karelerinin "tabanca eli"; Nihat'ta sağ ön kolun 3/4'ten görünen boyu 0,12-0,21 → 0,47-0,54).
## inceleme13 (43o Fatih yandan, iki ajan 4/5: "iki kol uyurgezer gibi kaskatı ve paralel öne uzanmış"): iki elli jestler
## (1 ve 4) ayna gibi simetrikti; şimdi sağ kol önde ve daha bükük, sol daha yanda ve alçak.
## inceleme14 (43o Fatih konuşurken, iki ajan 5–6/10 ve sahibi: "eli çok açık"; "A-pozu, kollar açık ve kaskatı"): üst kol
## 13–16° açık, ön kol 20° dışa burulmuş, avuç 50° yukarıydı: ön kol yatay dışarı uzanıyor, el omuz genişliğinin dışında avuç
## yukarı "tepsi sunar" gibi duruyordu (ölçü: avucun yukarı bileşeni 0,58–0,84). Şimdi üst kol 7° açık ve önde, dirsek 70°,
## ön kol gövdenin önünde, avuç içe-yukarı çapraz (Fatih'te yukarı bileşen 0,1–0,25). Soldaki dirsek değeri sağdakinden
## 0,2 rad büyük: aynı bebek bükümünde modelin bu dirseği 15–25° az bükülüyor (aktarımda; Fatih 71°/96°, Nihat 83°/96°).
## k22 (43o Fatih konuşurken, uzak kol 3/4'ten yine "açık"): ön kollar dümdüz öne uzanıyordu; el, omuz yarı genişliğinin
## 1,35–1,85 katı dışarıdaydı (sarkan elinki 1,6–1,7: kaftanın kalçası), 3/4 açıdan uzak el gövdenin dışında kalıyordu.
## Şimdi ön kol üst kol ekseninde 23–40° içe dönük (burulma eksi), dirsek biraz daha bükük ve kol daha az önde: jest yapan
## el gövdenin önünde, omuz çizgisinin içinde (0,5–1,0), omuzdan 0,33–0,41 m önde, göğüs-bel hizasında; avuçlar
## birbirine bakar. Öne-yana gösterme (eski 3) kaldırıldı: konuşmada rastgele seçilince eli gövdeden uzağa atıyordu.
## inceleme15 (43o Fatih konuşurken, iki ajan ve sahibi: "eli çok açık", eller "uyurgezer gibi önde"): üst kol öndeydi (x
## eksi) ve eller omuzdan 0,32–0,41 m önde, göğüs-yaka hizasındaydı. Şimdi üst kol gövdenin yanında (x artı), dirsek bükük:
## ön kol öne ve içe, el göğsün altında-bel önünde (omuzdan 0,20–0,31 m önde, 0,27–0,41 m aşağıda). Avuç dönüşü modele göre
## ayrıca (GDeri.JEST_AVUC: Fatih'in avucu dinlenmede öbür modellerden ~25° ters yuvarlanmış).
const JEST_MODEL := [
	[0.05, 0.08, -0.06, 0.04, -1.45, -0.35, -0.85, 0.0, 0.42, 0.1],     # sağ el göğsün altında açıklar, sol kol gevşek
	[0.08, 0.08, 0.13, 0.12, -1.4, -1.6, -0.75, -0.65, 0.42, 0.32],     # iki el bel önünde (asimetrik)
	[-0.06, 0.04, 0.1, 0.1, -0.35, -1.65, 0.0, -0.7, 0.1, 0.42],       # sol el göğsün altında açıklar
	[0.0, 0.08, -0.06, 0.04, -1.55, -0.35, -0.7, 0.0, 0.28, 0.1],       # sağ el biraz yüksekte vurgular
	[0.1, 0.1, 0.14, 0.14, -1.3, -1.45, -0.75, -0.55, 0.32, 0.26],      # küçük, eller bel önünde (asimetrik)
]
## Jest seçim ağırlıkları ve jesti yapan el (iki elli jestler azınlıkta: çoğu konuşmacı tek eliyle anlatır, öbür el
## dinlenir). Yeni jest %70 olasılıkla önceki jestin eliyle yapılır (el her 1–2 sn'de değişmesin).
const JEST_SECIM := [0.30, 0.12, 0.22, 0.24, 0.12]
const JEST_EL := ["r", "iki", "l", "r", "iki"]
var _jest_gi := -1
## Model jestinin ağırlığı (GDeri okur): konuşurken JEST_SON'da 1'e çıkar, jest bitince (konuşma, yürüme, iş) JEST_SONUS'ta
## söner; _t ile ölçülür (kol dalı çalışmasa da söner). Ağırlık kadar bilek düzleşir, burulma/avuç uygulanır, _kol_sark gevşer.
const JEST_SON := 0.4
## Sönüş daha yavaş: konuşma bitince bebeğin kolu dinlenmeye ~1 sn'de iner (kf = k·0,35); ağırlık 0,4 sn'de sönünce ön
## kolun içe burulması kol hâlâ bükükken kalkıyor, ön kol dışa savruluyordu (43o Fatih, k22: söz bitiminde el kalçanın
## 35 cm yanında, kol yana açık)
const JEST_SONUS := 0.9
var _jest_w := 0.0                # _jest_son anındaki ağırlık
var _jest_son := -1e9
var _gesture_ek := Vector4.ZERO   # model jestinde: sağ burulma, sol burulma, sağ avuç, sol avuç
var jest_ek := Vector4.ZERO       # _gesture_ek'e yumuşakça gider (GDeri okur)


## Model jestinin ağırlığı (0-1); yan verilince o kol jest yapmıyorsa (fener kolu, koltuk altı) 0. Kalkanda jest yok.
func jest_agirlik(yan := "") -> float:
	if not model_kol or shield_up > 0 or (yan == "r" and (beam_arm or _held != null)) or (yan == "l" and tuck_l):
		return 0.0
	return clampf(_jest_w - (_t - _jest_son) / JEST_SONUS, 0.0, 1.0)


## Sağ elde gösterilen eşya varken konuşma (hold_item, okuma değil): yalnız sol kol anlatır, arada dinlenir; sağ kol ve
## baş eşyada kalır (kilit sürer)
var _tj_dinlen := false

func _tutarken_jest(delta: float) -> void:
	_gesture_t -= delta
	if _gesture_t <= 0.0:
		_gesture_t = randf_range(1.2, 2.4)
		_tj_dinlen = randf() < 0.35
		var gi := _jest_sec(true)
		_jest_gi = gi
		var j: Array = JEST_MODEL[gi]
		_gesture = Vector4(j[0], arm_rest_z + j[1], j[2], -arm_rest_z - j[3])
		_gesture_el = Vector2(j[4], j[5])
		_gesture_ek = Vector4(0.0, j[7], 0.0, j[9])
	var g := clampf(delta * 5.0, 0.0, 1.0)
	if _tj_dinlen:
		# Dinlenen sol kol sarkar; jest ağırlığı JEST_SONUS'ta söner
		_set_xz(arm_l, lerpf(arm_l.rotation.x, 0.0, g * 0.5), lerpf(arm_l.rotation.z, -arm_rest_z, g * 0.5))
		_elbow(elbow_l, -0.14, g * 0.5)
		return
	var bob := sin(_t * 6.0) * 0.035
	_set_xz(arm_l, lerpf(arm_l.rotation.x, _gesture.z - bob, g), lerpf(arm_l.rotation.z, _gesture.w, g))
	_elbow(elbow_l, _gesture_el.y - bob, g)
	jest_ek = jest_ek.lerp(_gesture_ek, g)
	var jw := clampf(_jest_w - (_t - delta - _jest_son) / JEST_SONUS, 0.0, 1.0)
	_jest_w = minf(1.0, jw + delta / JEST_SON)
	_jest_son = _t


## Ağırlıklı jest seçimi; tek elli jestte el %70 olasılıkla korunur. sol: yalnız sol elli jestler (sağ elde eşya)
func _jest_sec(sol := false) -> int:
	var onceki: String = JEST_EL[_jest_gi] if _jest_gi >= 0 else ""
	var koru := onceki in ["r", "l"] and randf() < 0.7
	var top := 0.0
	var aday: Array = []
	for i in JEST_SECIM.size():
		if sol and JEST_EL[i] != "l":
			continue
		if not sol and koru and JEST_EL[i] != onceki:
			continue
		aday.append(i)
		top += float(JEST_SECIM[i])
	var r := randf() * top
	for i: int in aday:
		r -= float(JEST_SECIM[i])
		if r <= 0.0:
			return i
	return aday[-1]


## Kolun jest burulması ve avuç dönüşü (rad): Vector2(burulma, avuç)
func jest_kol(yan: String) -> Vector2:
	return Vector2(jest_ek.x, jest_ek.z) if yan == "r" else Vector2(jest_ek.y, jest_ek.w)


var _brow_y0 := 0.0
## Yüz ifadesi (konuşulan repliğe göre, bkz. mood_of): "", "happy", "angry", "surprised", "sad", "worried", "skeptic".
var mood := ""
var mouth_x := 1.0        # ağız genişliği çarpanı (gülümseme geniş, üzgün/şaşkın dar); Person/Hikmet/Soldier okur
var _m_brow := 0.0
var _m_roll := 0.0
var _m_eye := 1.0
const MOODS := {
	# [kaş yüksekliği, kaş eğimi (bir kaş kalkık), göz açıklığı, ağız genişliği]
	"": [0.0, 0.0, 1.0, 1.0],
	"happy": [0.012, 0.0, 0.72, 1.4],
	"angry": [-0.024, 0.0, 0.7, 1.1],
	"surprised": [0.038, 0.0, 1.3, 0.75],
	"sad": [0.018, 0.0, 0.8, 0.75],
	"worried": [0.026, 0.0, 1.12, 0.85],
	"skeptic": [0.008, 0.2, 0.85, 0.9],
}
## Sabit pozlar: [gövde eğimi, sol bacak, sağ bacak, sol diz, sağ diz, sol kol, sağ kol, sol dirsek, sağ dirsek, kol açıklığı]
## (bacak/kol x: eksi öne; diz artı bükük; dirsek eksi bükük)
const STATIC_POSES := {
	"run_a": [0.3, -0.8, 0.55, 0.45, 1.15, 0.65, -0.95, -0.4, -1.3, 0.05],
	"run_b": [0.3, 0.55, -0.8, 1.15, 0.45, -0.95, 0.65, -1.3, -0.4, 0.05],
	# Adımlar arası geçiş (ayaklar yan yana, arkadaki diz bükük): koşu run_a → run_m → run_b → run_m
	"run_m": [0.28, -0.2, 0.05, 0.95, 0.4, -0.15, -0.2, -0.85, -0.85, 0.05],
	# Meşaleyle koşu: sağ kol meşaleyi başın üstünde tutar, sol kol sallanır
	"run_ta": [0.26, -0.8, 0.55, 0.45, 1.15, 0.65, -2.3, -0.4, -0.45, 0.05],
	"run_tb": [0.26, 0.55, -0.8, 1.15, 0.45, -0.95, -2.3, -1.3, -0.45, 0.05],
	"run_tm": [0.24, -0.2, 0.05, 0.95, 0.4, -0.15, -2.3, -0.85, -0.45, 0.05],
	"leap": [0.38, -1.15, 0.85, 0.35, 1.0, -1.7, -1.3, -0.3, -0.6, 0.35],
	"climb_a": [0.1, -1.0, -0.15, 1.5, 0.35, -2.75, -1.9, -0.35, -1.3, 0.1],
	"climb_b": [0.1, -0.15, -1.0, 0.35, 1.5, -1.9, -2.75, -1.3, -0.35, 0.1],
	"aim": [0.0, -0.12, 0.18, 0.1, 0.15, -1.45, -1.5, 0.0, -2.2, 0.05],
	"fall": [-0.5, -0.9, -0.3, 0.8, 0.3, -2.6, -2.2, -0.5, -0.7, 0.6],
	# Surdaki mızraklı: siperden aşağı bakar, mızrakla dürter (a: geri çekilmiş, b: uzanmış), taş atar
	"lean_down": [0.42, 0.1, -0.12, 0.15, 0.2, -1.0, -1.1, -0.6, -0.5, 0.1],
	"thrust_a": [0.4, 0.15, -0.25, 0.2, 0.3, -0.9, -0.45, -0.8, -1.5, 0.1],
	"thrust_b": [0.62, 0.15, -0.25, 0.2, 0.3, -1.3, -1.75, -0.4, -0.1, 0.1],
	"throw_up": [-0.12, 0.05, -0.05, 0.1, 0.1, -2.9, -2.9, -0.35, -0.35, 0.2],
	"throw_down": [0.5, 0.05, -0.05, 0.1, 0.1, -1.4, -1.4, -0.1, -0.1, 0.2],
	# Yerde yatan (ölü/yaralı): gövde düz, bacaklar uzanmış, kollar iki yana açık (kök düğüm yere yatırılır)
	"dead": [0.0, -0.08, 0.12, 0.15, 0.05, -0.2, -0.5, -0.25, -0.15, 1.1],
	# Siper: çömelmiş, gövde öne eğik, baş aşağıda (kalkan varsa başın üstünde tutulur)
	"crouch": [0.2, -1.5, -1.35, 2.3, 2.1, -0.9, -0.9, -1.2, -1.2, 0.15],
	# Deri germe (22o): iki kol yukarıda kenarı tutar / geriye yaslanıp kenarı çeker / çömelip alt kenarı aşağı çeker
	"stretch_up": [-0.08, -0.25, 0.2, 0.25, 0.1, -2.6, -2.6, -0.3, -0.3, 0.25],
	"stretch_pull": [-0.2, -0.5, 0.35, 0.35, 0.2, -1.5, -1.45, -0.2, -0.2, 0.1],
	"stretch_low": [0.3, -1.4, -1.25, 2.2, 2.0, -1.2, -1.2, -0.3, -0.3, 0.15],
}
const _STERN := ["SPK_FATIH", "SPK_URBAN", "SPK_KADRI", "SPK_AGA", "SPK_SOLDIER", "SPK_MUFIDE", "SPK_CANDARLI", "SPK_MANAGER"]


func _init(p_owner: Node3D, parts: Dictionary) -> void:
	owner = p_owner
	body = parts.get("body")
	head = parts.get("head")
	arm_l = parts.get("arm_l")
	arm_r = parts.get("arm_r")
	leg_l = parts.get("leg_l")
	leg_r = parts.get("leg_r")
	knee_l = parts.get("knee_l")
	knee_r = parts.get("knee_r")
	elbow_l = parts.get("elbow_l")
	elbow_r = parts.get("elbow_r")
	eyes = parts.get("eyes")
	brows = parts.get("brows")
	arm_rest_z = parts.get("arm_rest_z", 0.1)
	if brows:
		_brow_y0 = brows.position.y
	_t = randf() * 10.0
	_blink_t = randf_range(0.5, 4.0)
	Ayak.ayarla()
	Kumas.ayarla()


## Replikten yüz ifadesi: önce sahne notu ("(Gülerek)", "(Sinirle)"...), sonra noktalama ve kim konuştuğu.
## Tolga'nın varsayılanı gergin/endişeli (sesi öyle), sert karakterler ünlemde kızgın görünür.
static func mood_of(speaker_key: String, text: String) -> String:
	var notes := ""
	for m in RegEx.create_from_string("\\(([^)]*)\\)").search_all(text):
		notes += m.get_string(1).to_lower() + " "
	var body := RegEx.create_from_string("\\([^)]*\\)|\\[[^\\]]*\\]").sub(text, "", true).strip_edges()
	var low := body.to_lower()
	for pair in [["happy", ["gül", "sırıt", "keyif", "sevin", "neşe", "laugh", "grin", "smil", "chuckl"]],
			["angry", ["kız", "sinir", "öfke", "bağır", "hiddet", "haykır", "angr", "furious", "shout", "yell", "snap"]],
			["surprised", ["şaşır", "şaşkın", "irkil", "dehşet", "panik", "korku", "shock", "surpris", "panic", "startl", "horrif"]],
			["sad", ["üzgün", "iç çek", "gözleri dol", "hüzün", "boynu", "sad", "sigh", "tear", "gloom"]],
			["skeptic", ["şüphe", "kaşını", "süz", "suspic", "eyebrow", "doubt", "squint"]]]:
		for w in pair[1]:
			var at := notes.find(w)
			if at < 0:
				continue
			# Olumsuz fiil sayılmaz: "(gülümsemez)", "(kızmadan)"
			var end := notes.find(" ", at)
			var word := notes.substr(at, (end if end >= 0 else notes.length()) - at).rstrip(",.;")
			if word.ends_with("mez") or word.ends_with("maz") or word.ends_with("meden") or word.ends_with("madan") or " not " in notes:
				continue
			return pair[0]
	for w in ["harika", "mükemmel", "süper", "bravo", "haha", "ahaha", "yaşasın", "great", "wonderful", "perfect", "hooray"]:
		if w in low:
			return "happy"
	var stern := speaker_key in _STERN
	if "?!" in body or "!?" in body:
		return "angry" if stern else "surprised"
	if "!" in body:
		if stern:
			return "angry"
		return "surprised" if body.length() < 45 else "happy"
	if "…" in body or "..." in body:
		return "skeptic" if stern else "worried"
	if "?" in body:
		return "skeptic" if stern or speaker_key == "SPK_NIHAT" else "worried"
	if speaker_key == "SPK_TOLGA":
		return "worried"
	return ""


## ext=false: el/ayak bilekleri bu karede sürülmez (CityLife uzaktakiler için; bilekler son açılarında kalır)
func update(delta: float, talking: bool, busy: bool, ext := true) -> void:
	if ayak:
		ayak.geri_al()
	if Ayak.olc_acik:
		Ayak.olc_tick()
	if Yigilma.olc_acik:
		Yigilma.olc_tick()
	if Kumas.olc_acik:
		Kumas.olc_tick()
	yuruyor = false
	_update_core(delta, talking, busy)
	if _held != null and not _held_read and is_instance_valid(_held) and body != null:
		# Gösterilen eşya gövdeye göre dik ve öne dönük (ön kolun açısını izlemez): kol -0,9'a inince kâğıt göğüs önünde
		# tepsi gibi yatıyor, karşıdaki yalnız kenarını görüyordu; termos, bardak da yan yatıyordu (0.99.141 kareleri).
		# Kolu kullanan tepki (yeme, işaret; hold_item'ın kendi kilidinin üstünde bir kilit) sürerken eşya yumuşakça ön
		# kolun uzantısına döner: Kadri tadarken kaşık dik kalıp elden 17 cm uzaklaşıyordu (10z)
		var par := _held.get_parent() as Node3D
		if par != null:
			_held_dik = move_toward(_held_dik, 1.0 if lock - emote_govde <= 1 and not _held_on_kol else 0.0, delta * 5.0)
			var qd := (par.global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()).get_rotation_quaternion()
			_held.basis = Basis(Quaternion.IDENTITY.slerp(qd, _held_dik)).scaled(_held.basis.get_scale())
	if ext:
		if not busy and owner != null and owner.is_inside_tree() and Ayak.etkin:
			if ayak == null:
				ayak = Ayak.new(self)
			# Stage.grip_hold tutuşu (iskelet kilitli: çekiç, balta, halat): ayaklar izdüşüm kipinde yere basar; tutuşun öne
			# eğilmesi IK'dan önce (tween onu sonra yeniden yazar: aynı değer). Fizik-3: 26 =hold öne basan ayağın burnu
			# 11–13 cm gömüktü (IK kilitli kişide her karede kapanıyordu)
			var tutus := lock > 0 and owner.has_meta("grip_lean")
			if tutus and float(owner.get_meta("grip_lean")) != 0.0:
				body.rotation.x = float(owner.get_meta("grip_lean"))
			ayak.uygula(delta, yuruyor, tutus)
		if GameState.autotest and owner != null and owner.is_inside_tree():
			AyakDenet.tick(owner)
		extremities()
		if lock == 0 and DurusKit.var_mi(activity):
			DurusKit.bilekler(self)
		kumas_tick(delta)
	_egim_denet(delta)


## GİYSİ KUMAŞI (scripts/npc/kumas.gd): kaftan/etek/pelerin/yen sallanır. Kumaşı olmayan kişide bir kez bakılır, sonra
## hiçbir şey yapmaz. Rig.update'in sonunda; Rig.update'siz iş pozlarında (Soldier: halat, kürek) sahibinin _process'inden.
const Kumas := preload("res://scripts/npc/kumas.gd")
var kumas: Kumas
var _kumas_bakti := false

func kumas_tick(delta: float) -> void:
	if kumas == null:
		if _kumas_bakti or not Kumas.etkin:
			return
		_kumas_bakti = true
		var k := Kumas.new(self)
		if not k._ok:
			return
		kumas = k
	kumas.uygula(delta)


## AYAK YERLEŞTİRME (scripts/npc/ayak.gd): kameraya yakın kişilerde her ayak kendi zeminine basar (iki kemikli IK),
## kalça alçak ayağa göre iner, taban zemin eğimine döner; basan ayak yürürken kilitli. ayak: kişi başı durum (ilk
## yakın karede kurulur). yuruyor: bu karede yürüyüş salınımı kuruldu. faz_hiz: yürüyüş evresinin hızı (rad/sn).
const Ayak := preload("res://scripts/npc/ayak.gd")
const AyakDenet := preload("res://scripts/npc/ayak_denet.gd")
const Yigilma := preload("res://scripts/npc/yigilma.gd")
var ayak: Ayak
var yuruyor := false
var faz_hiz := 0.0


## Yürüyüş kadansı (rad/sn, iki adım bir tur): basan ayak kaymasın diye adım boyu hızdan (bacak 0,66 m: yürürken
## ~0,45 m, koşarken ~1,2 m). Eski formül (3 + 1,6·hız) ayağı yürüyüşün yarı hızında geri götürüyordu (ayak kayıyordu).
static func kadans(v: float) -> float:
	if not Ayak.etkin:
		return 3.0 + v * 1.6
	var adim := clampf(0.2 + 0.2 * v, 0.28, 1.2)
	return PI * v / adim


## DURUŞ takımı (scripts/npc/durus_kit.gd): eklem açılarıyla kurulan oturma/yatma/iş duruşları (bağdaş, diz üstü,
## çömelme, yan/sırtüstü uzanma, kütüğe oturma, kazan karıştırma…; adlar DurusKit.ADLAR). Kişinin kökü YATIRILMAZ;
## gövde kalçadan bükülür, bacak ve kollar IK ile zemine/hedefe uzanır. Eski işlerin (sit_ground, doze, stir…)
## davranışı aynı kalır. _durus: takımın kişi başına durumu (geçiş zamanı, eşyalar, denetim).
const DurusKit := preload("res://scripts/npc/durus_kit.gd")
## Kalabalık pişirme önbelleği (Crowd._cache_path) rig.gd'nin içeriğini tuzlar ama durus_kit.gd'yi saymaz: duruş
## takımında pişmiş görünümü değiştiren her değişiklikte bu sayı artırılır (yoksa diskte eski duruş kalır).
const DURUS_SURUM := 3
var _durus := {}
## Eğim denetimi (POSEAUDIT tilt, susturulamaz): kişinin kökü dünya dikeyinden 20°'den çok sapmışsa bir kez yazar.
## Bilinçli düşme/taşınma/uyuma/uçma işleri hariç (açık liste).
const EGIM_SERBEST := ["fly", "hover", "swim", "fall", "dead", "lie", "sleep"]
## Etkinlik adı vermeden kökü bilerek yatıran düşme/taşınma sahneleri (açık liste): [kişinin üst düğümünün betiği,
## kişinin face_id'si ("" = hepsi)].
##   wall_fight.gd: ateş alan asker koşar, sonra yüzüstü düşer (_burn, ~1,45 rad)
##   chapter26.gd giustiniani: vurulur, sırtüstü moloza düşer, sedyeyle poternaya taşınır (_carry_pose, ~90°)
const EGIM_SERBEST_SAHNE := [["res://scripts/level/wall_fight.gd", ""], ["res://scripts/chapter26.gd", "giustiniani"]]
var _egim_t := 0.0
var _egim_bildi := false


func _egim_denet(delta: float) -> void:
	_egim_t -= delta
	if _egim_t > 0.0 or _egim_bildi or owner == null or not owner.is_inside_tree():
		return
	_egim_t = 0.5
	var up := owner.global_basis.y.normalized()
	var deg := rad_to_deg(acos(clampf(up.dot(Vector3.UP), -1.0, 1.0)))
	if deg > 20.0 and not activity in EGIM_SERBEST:
		var par := owner.get_parent()
		var ps: String = (par.get_script() as Script).resource_path if par and par.get_script() else ""
		for e: Array in EGIM_SERBEST_SAHNE:
			if ps == e[0] and (e[1] == "" or str(owner.get("face_id")) == e[1]):
				return
		_egim_bildi = true
		print("POSEAUDIT tilt %s %.0f %s (%s/%s)" % [owner.name, deg, activity, par.get_parent().name if par and par.get_parent() else "", par.name if par else ""])


## El ve ayak bilekleri (CharKit'in üçüncü eklemleri): ayak tabanı karakterin zeminine paralel kalır (baldır ne açıda
## olursa olsun; yürürken basan ayak düz, otururken taban yerde); el önkolun salınımını hafif gecikmeyle izler, elde
## eşya varken düz durur. Yatan (ölü, uyuyan) bedende ikisi de nötr. LimbAnim de her karenin sonunda çağırır.
## Ucuz tutulur (şehirde onlarca kişi): düğümler bir kez bulunur, açılar yerel dönüşlerin toplamından, eldeki eşya
## denetimi seyrek.
var _ext_ready := false
var _ankles: Array = [null, null]
var _wrists: Array = [null, null]
var _holding: Array = [false, false]
var _hold_check := 0
## Son yazılan açılar (düğüme yalnız değişince yazılır: her yazış alt ağacın dönüşümünü kirletir)
var _ank_v := PackedFloat32Array([0.0, 0.0])
var _wr_v := PackedFloat32Array([0.0, 0.0])


## Yalnız ayak bilekleri (taban zemine paralel; ayak IK'nın taban eğimiyle). Stage.grip_hold tutuş duruşunda IK'dan sonra
## çağırır (el bilekleri iki kez yumuşatılmasın).
func ayak_bilekleri() -> void:
	if not _ext_ready:
		return
	var bx := body.rotation.x if body else 0.0
	_ayak_bilek(bx, absf(bx) > 0.9 or (body != null and absf(body.rotation.z) > 0.9))


func _ayak_bilek(bx: float, lying: bool) -> void:
	for side in 2:
		var an: Node3D = _ankles[side]
		if an:
			var leg := leg_l if side == 0 else leg_r
			var kn := knee_l if side == 0 else knee_r
			var pitch := bx + (leg.rotation.x if leg else 0.0) + kn.rotation.x
			var av := 0.0 if lying else clampf(-pitch + (ayak.ank_ek[side] if ayak and ayak.mod > 0 else 0.0), -0.75, 0.9)
			if absf(av - _ank_v[side]) > 0.004:
				_ank_v[side] = av
				an.rotation.x = av


func extremities() -> void:
	if ayak:
		ayak.bayatsa_birak()     # bu karede IK çalışmadıysa (Rig.update'siz iş pozu) eski yazdıkları kalmasın
	if not _ext_ready:
		_ext_ready = true
		for side in 2:
			var kn := knee_l if side == 0 else knee_r
			if kn:
				_ankles[side] = kn.get_node_or_null("Ankle")
			var el := elbow_l if side == 0 else elbow_r
			if el:
				_wrists[side] = el.get_node_or_null("Wrist")
	var bx := body.rotation.x if body else 0.0
	var lying := absf(bx) > 0.9 or (body != null and absf(body.rotation.z) > 0.9)
	_hold_check -= 1
	var recheck := _hold_check <= 0
	if recheck:
		_hold_check = 12
	_ayak_bilek(bx, lying)
	for side in 2:
		var wr: Node3D = _wrists[side]
		if wr:
			var el := elbow_l if side == 0 else elbow_r
			if recheck:
				var h := false
				for c in el.get_children():
					if c != wr and c is Node3D and String(c.name) != "Baked" and (c as Node3D).visible and not c.has_meta("not_held"):
						h = true
						break
				_holding[side] = h
			var arm := arm_l if side == 0 else arm_r
			var target := 0.0
			if not _holding[side] and not lying and arm:
				target = clampf(-(arm.rotation.x + el.rotation.x) * 0.16, -0.3, 0.3) + 0.06
			var wv := lerpf(_wr_v[side], target, 0.2)
			if absf(wv - _wr_v[side]) > 0.003:
				_wr_v[side] = wv
				wr.rotation.x = wv
	if arm_shield != null:
		_fit_arm_shield()


## Önkola takılı kalkan (düellocu, düello ikizi, kalkanlı asker): bağlama düğümü her karede önkolun dış yüzüne oturur;
## yüzü karakterin önüne (rakibe) bakar, gövdeden dışarı doğru hafif yatar. Önkol ve el kalkanın arkasında kalır.
## Önkolun kendi ekseni çevresindeki burulması animasyonda tanımsız: sabit bağlamada kimi pozda (siper) kalkan kolun
## göğüs tarafına düşüyor, el ve yen kalkanın önünden görünüyordu; yalnız "gövdeden dışarı" alınınca da yana açılan kolda
## kalkan tepsi gibi yatıyordu. Kalkana dokunan sarsıntılar (darbe savrulması) bağlamanın çocuğunu döndürür.
var arm_shield: Node3D
## Gövdeden dışarı eğilim (önün yanında): düellocu 0,35; sırada duran kalkanlı asker biraz daha yana açık
var arm_shield_out := 0.35
var _shield_out := Vector3.ZERO
## Önkol ekseninden kalkan merkezine uzaklık: kol (0,056), yen (0,068) ve başparmak (0,077) kalkanın arka yüzünün gerisinde
const ARM_SHIELD_GAP := 0.105


func _fit_arm_shield() -> void:
	if not is_instance_valid(arm_shield) or elbow_l == null or arm_shield.get_parent() != elbow_l:
		arm_shield = null
		return
	var inv := elbow_l.global_transform.affine_inverse()
	var ot := (owner as Node3D).global_transform
	# Önkol ekseni yerel Y: yönler bu eksene dik düzleme izdüşürülür (ön, kol öne uzanınca kendiliğinden söner)
	var fwd := (inv.basis * ot.basis.z).normalized()
	var out := (Vector3(0, -0.15, 0) - inv * (ot * Vector3(0, 1.1, 0))).normalized()
	fwd.y = 0.0
	out.y = 0.0
	var o := fwd + out * arm_shield_out
	if o.length_squared() < 0.0025:
		o = Vector3(0, 0, 1)
	o = o.normalized()
	if _shield_out != Vector3.ZERO and _shield_out.dot(o) > -0.3:
		o = _shield_out.lerp(o, 0.35).normalized()
	_shield_out = o
	arm_shield.transform = Transform3D(Basis(Vector3.UP.cross(o), Vector3.UP, o), Vector3(0, -0.17, 0) + o * ARM_SHIELD_GAP)


func _update_core(delta: float, talking: bool, busy: bool) -> void:
	_t += delta
	var k := clampf(delta * 8.0, 0.0, 1.0)
	# Taşıyıcısına göre (yerel) konum: gemide, kayıkta, arabada duranlar taşıyıcı ilerlerken yürümez
	var gp := owner.position
	if _last_pos != Vector3.INF and delta > 0.0:
		var dist := Vector2(gp.x - _last_pos.x, gp.z - _last_pos.z).length()
		if dist < 2.0:   # daha büyük sıçrama ışınlanmadır, yürüme sayılmaz
			speed = lerpf(speed, minf(dist / delta, 8.0), clampf(delta * 6.0, 0.0, 1.0))
	_last_pos = gp
	# Göz kırpma
	if eyes and _eyes_shut > 0.0:
		_eyes_shut -= delta
		eyes.scale.y = 0.06
	elif eyes:
		_blink_t -= delta
		if _blink_t <= 0.0:
			_blink_t = randf_range(2.2, 5.5)
			eyes.scale.y = 0.12
		elif eyes.scale.y < _m_eye:
			eyes.scale.y = minf(_m_eye, eyes.scale.y + delta * 9.0)
		else:
			eyes.scale.y = lerpf(eyes.scale.y, _m_eye, clampf(delta * 6.0, 0.0, 1.0))
	# İfade: hedefe yumuşakça geçer; replik bitince (mood "") nötre döner
	var mt: Array = MOODS.get(mood, MOODS[""])
	var km := clampf(delta * 5.0, 0.0, 1.0)
	_m_brow = lerpf(_m_brow, mt[0], km)
	_m_roll = lerpf(_m_roll, mt[1], km)
	_m_eye = lerpf(_m_eye, mt[2], km)
	mouth_x = lerpf(mouth_x, mt[3], km)
	if brows and lock == 0:
		var by := 0.012 * absf(sin(_t * 2.3)) if talking else 0.0
		brows.position.y = lerpf(brows.position.y, _brow_y0 + by + _m_brow, k)
		brows.rotation.z = _m_roll
	if lock == 1 and not busy and talking and model_kol and _held != null and not _held_read and not tuck_l and arm_l != null \
			and activity == "" and not OS.has_environment("RIG_TUTJEST0"):
		# inceleme15 (12, Nihat formu gösterirken konuşuyor: "kollar kaskatı, jest yok"): sağ elde gösterilen eşya varken
		# (hold_item, okuma değil) sol el anlatır; sağ kol ve baş eşyada kalır
		_tutarken_jest(delta)
		return
	if lock > 0 or busy:
		return
	if DurusKit.var_mi(activity):
		DurusKit.uygula(self, delta, talking)
		return
	elif not _durus.is_empty():
		DurusKit.birak(self, delta)
	# Oturan ya da suda olan (kayıkta taşınan kürekçi, yüzen) yürümez: taşınmak adım sayılmaz
	if speed > 0.35 and not activity in ["sit", "sit_ground", "write", "row", "swim", "ride", "halay", "halay_lead", "fly", "hover", "whittle", "read_ground", "doze", "write_desk", "sit_astride"]:
		faz_hiz = kadans(speed)
		_walk_phase += delta * faz_hiz
		yuruyor = true
		var amp := clampf(speed / 3.0, 0.35, 1.0)
		var run := clampf((speed - 3.2) / 2.0, 0.0, 1.0)
		var sw := sin(_walk_phase)
		# Her eksen ayrı yazılınca alt ağaç iki kez dolaşılır: x ve z tek yazışta
		if leg_l:
			_set_xz(leg_l, sw * (0.55 + run * 0.2) * amp, lerpf(leg_l.rotation.z, 0.0, k))
		if leg_r:
			_set_xz(leg_r, -sw * (0.55 + run * 0.2) * amp, lerpf(leg_r.rotation.z, 0.0, k))
		# Diz: bacak öne salınırken bükülür, basarken düzleşir (koşuda daha çok)
		_knee(knee_l, (0.12 + maxf(0.0, sin(_walk_phase - 1.3)) * (0.75 + run * 0.7)) * amp)
		_knee(knee_r, (0.12 + maxf(0.0, sin(_walk_phase - 1.3 + PI)) * (0.75 + run * 0.7)) * amp)
		var carrying := activity == "carry" and arm_l != null and arm_r != null     # yük taşıyan kol sallamaz (yük ellerde kalır)
		# Elinde mızrak/kazma/kılıç olan kolunu az sallar ve dirseğini az bükür: uzun eşya dirsekle birlikte döner, tam
		# sallanınca (koşuda dirsek 1,2 rad) sap gövdeyi ve başı deliyordu
		var held := 0.3 if owner != null and owner.has_meta("armed") else 1.0
		if arm_l and not carrying and tuck_l:
			_set_xz(arm_l, -sw * 0.08 * amp, lerpf(arm_l.rotation.z, -arm_rest_z - TUCK_Z, k))
		elif arm_l and not carrying:
			_set_xz(arm_l, -sw * (0.45 + run * 0.25) * amp * held, lerpf(arm_l.rotation.z, -arm_rest_z - 0.02, k))
		if arm_r and not beam_arm and not carrying:
			_set_xz(arm_r, sw * (0.45 + run * 0.25) * amp * held, lerpf(arm_r.rotation.z, arm_rest_z + 0.02, k))
		# Dirsek: yürürken hafif, koşarken belirgin bükük; öne salınan kol biraz daha bükülür
		if not carrying and tuck_l:
			_elbow(elbow_l, TUCK_EL, k)
		elif not carrying:
			_elbow(elbow_l, -(0.25 + run * 1.0 + maxf(0.0, -sw) * 0.25) * amp * held, k)
			if not beam_arm:
				_elbow(elbow_r, -(0.25 + run * 1.0 + maxf(0.0, sw) * 0.25) * amp * held, k)
		# Adımda iki kez inip kalkma, kalça yalpası, koşuda öne eğilme; baş sarsıntıyı dengeler
		body.position.y = (absf(sw) * 0.035 - 0.012 * run) * amp
		_set_xz(body, lerpf(body.rotation.x, (0.06 + run * 0.14) * amp, k), lerpf(body.rotation.z, sw * 0.035 * amp, k))
		if head:
			var wg := _player_glance() if stare_t > 0.0 else Vector3.INF      # sokak gözü: yürürken de başını çevirir
			head.rotation = head.rotation.lerp(wg if wg != Vector3.INF else Vector3(-0.04 * run - absf(sw) * 0.03, 0, -sw * 0.03), k)
		if activity == "carry" and arm_l and arm_r:
			_carry_arms(k)
		elif activity == "push" and arm_l and arm_r:
			_push_arms(k)
		_shield_arms(k)
		_beam_arm(k)
		return
	if activity != "" and _activity(delta, talking, k):
		return
	# Durunca bacaklar toplanır, beden dikleşir; nefes (oturanlarda oturuş korunur)
	if not activity in ["sit", "sit_ground", "write", "row", "ride", "whittle", "read_ground", "doze", "write_desk", "sit_astride"]:
		# Ağırlık aktarma: yavaşça bir bacağa yüklenir, öbür diz hafif bükülür
		var shift := sin(_t * 0.45) + 0.35 * sin(_t * 0.17 + 1.3)      # iki ritim: aynı salınım tekrar etmesin
		if leg_l:
			_set_xz(leg_l, lerpf(leg_l.rotation.x, 0.0, k), lerpf(leg_l.rotation.z, 0.0, k))
		if leg_r:
			_set_xz(leg_r, lerpf(leg_r.rotation.x, 0.0, k), lerpf(leg_r.rotation.z, 0.0, k))
		# Nefes ve ağırlık aktarma görünür olsun (eskiden 6 mm / 0,02 rad: normal uzaklıkta kıpırtısız görünüyordu)
		_knee(knee_l, maxf(0.0, shift) * 0.2, k)
		_knee(knee_r, maxf(0.0, -shift) * 0.2, k)
		var breath := sin(_t * 1.55)
		body.position.y = lerpf(body.position.y, breath * 0.011 - absf(shift) * 0.008, k)
		_set_xz(body, lerpf(body.rotation.x, breath * 0.014, k), lerpf(body.rotation.z, shift * 0.035, k))
	# Bakınma; konuşurken başını sallar
	if head:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = randf_range(2.0, 5.0)
			_look_yaw = randf_range(-0.45, 0.45) if randf() < 0.6 else 0.0
			_look_pitch = randf_range(-0.12, 0.08)
		var ht := Vector3(_look_pitch, _look_yaw, 0.0)
		var at_player := _player_glance()
		if at_player != Vector3.INF:
			ht = at_player
		if talking:
			ht = Vector3(sin(_t * 5.2) * 0.07, sin(_t * 1.3) * 0.12, sin(_t * 2.1) * 0.04)
		head.rotation = head.rotation.lerp(ht, clampf(delta * 4.0, 0.0, 1.0))
	if arm_l == null or arm_r == null:
		return
	# Kollar: konuşurken jest (öne uzatma, açma, havaya kaldırma), boşta hafif salınım
	if talking:
		_gesture_t -= delta
		if _gesture_t <= 0.0:
			_gesture_t = randf_range(0.9, 2.0)
			var gi := _jest_sec() if model_kol else randi() % 5
			_jest_gi = gi
			if model_kol:
				var j: Array = JEST_MODEL[gi]
				_gesture = Vector4(j[0], arm_rest_z + j[1], j[2], -arm_rest_z - j[3])
				_gesture_el = Vector2(j[4], j[5])
				_gesture_ek = Vector4(j[6], j[7], j[8], j[9])
			else:
				match gi:
					0: _gesture = Vector4(-0.9, 0.25, 0.0, -0.1)
					1: _gesture = Vector4(-0.5, 0.6, -0.5, -0.6)
					2: _gesture = Vector4(0.0, 0.1, -0.8, -0.3)
					3: _gesture = Vector4(-1.3, 0.1, 0.0, -0.1)
					_: _gesture = Vector4(-0.2, 0.15, -0.2, -0.15)
		# Vurgu salınımı (modelde küçük: 0,08 rad kol ve dirsekte eli ±4–5 cm oynatıyordu, el titrer gibiydi)
		var bob := sin(_t * 6.0) * (0.035 if model_kol else 0.08)
		var g := clampf(delta * 5.0, 0.0, 1.0)
		var ge := _gesture
		if activity in SEATED:
			# Oturan konuşurken kolu aşağı sarkıtınca eli koltuğa, yandaki koltuğa ya da yanındakine giriyordu
			# (Büro bekleme salonu: sohbet hiç durmuyor). Jest dizlerin üstünde, önde ve gövdeye yakın kalır.
			ge = Vector4(minf(ge.x, -0.6), clampf(ge.y, -0.2, 0.22), minf(ge.z, -0.6), clampf(ge.w, -0.22, 0.2))
		if not beam_arm:
			_set_xz(arm_r, lerpf(arm_r.rotation.x, ge.x + bob, g), lerpf(arm_r.rotation.z, ge.y, g))
			# Jestte dirsek: kol öne gidince önkol kalkar (açıklayan bir el)
			_elbow(elbow_r, (_gesture_el.x if model_kol else -0.35 + ge.x * 0.6) + bob, g)
		if tuck_l:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, 0.0, g), lerpf(arm_l.rotation.z, -arm_rest_z - TUCK_Z, g))
			_elbow(elbow_l, TUCK_EL, g)
		else:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, ge.z - bob, g), lerpf(arm_l.rotation.z, ge.w, g))
			_elbow(elbow_l, (_gesture_el.y if model_kol else -0.35 + ge.z * 0.6) - bob, g)
		if model_kol:
			# Oturanda burulma yok: eller dizlerin üstünde kalır (öbür kola, koltuğa dönmez)
			var ek := _gesture_ek
			if activity in SEATED:
				ek = Vector4(0.0, 0.0, ek.z, ek.w)
			jest_ek = jest_ek.lerp(ek, g)
			# Önceki karenin ağırlığı (konuşma arasında sönmüş olabilir) + bu karenin artışı
			var jw := clampf(_jest_w - (_t - delta - _jest_son) / JEST_SONUS, 0.0, 1.0)
			_jest_w = minf(1.0, jw + delta / JEST_SON)
			_jest_son = _t
	else:
		var sway := sin(_t * 1.8) * 0.05
		var fg := _fidget(delta)            # arada kıpırdanma: Vector4(sağ x, sağ z, sol x, sol z) + dirsekler
		var kf := k * 0.35
		if not beam_arm:
			_set_xz(arm_r, lerpf(arm_r.rotation.x, sway + fg[0], kf), lerpf(arm_r.rotation.z, arm_rest_z + fg[1], kf))
			_elbow(elbow_r, -0.14 - sway + fg[4], kf)
		if tuck_l:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, -sway * 0.3, kf), lerpf(arm_l.rotation.z, -arm_rest_z - TUCK_Z, kf))
			_elbow(elbow_l, TUCK_EL, kf)
		else:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, -sway + fg[2], kf), lerpf(arm_l.rotation.z, -arm_rest_z + fg[3], kf))
			_elbow(elbow_l, -0.14 + sway + fg[5], kf)
	_shield_arms(k)
	_beam_arm(k)


## Kalkanı başın üstünde tutan kol(lar): kol dik yukarı ve biraz içe; el kalkanın tam ortasının altında (tek elle)
## ya da iki el ortanın iki yanında. Kollar kısa (karikatür oranı): kalkan başın üstünü aşsın diye kaldırılan kol
## hafifçe uzar. Kalkan (shield_node) her karede elin üstüne, yatay (biraz öne eğik) yerleştirilir: havada durmaz.
var shield_node: Node3D


func _shield_arms(k: float) -> void:
	if shield_up <= 0 or arm_l == null:
		if arm_l and arm_l.scale != Vector3.ONE:
			arm_l.scale = Vector3.ONE
			if arm_r:
				arm_r.scale = Vector3.ONE
		return
	# Yürüme/koşu her karede kolları salladığından kalkan kolu yumuşatılmadan yerine konur (yoksa göğüste kalır)
	k = 1.0
	var two := shield_up >= 2 and arm_r != null
	var st := 1.2 if two else 1.27
	var phi := 0.25 if two else 0.42
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-PI + 0.05, 0, phi), k)
	arm_l.scale = arm_l.scale.lerp(Vector3(1, st, 1), k)
	_elbow(elbow_l, 0.0, k)
	if two:
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-PI + 0.05, 0, -phi), k)
		arm_r.scale = arm_r.scale.lerp(Vector3(1, st, 1), k)
		_elbow(elbow_r, 0.0, k)
	if shield_node and is_instance_valid(shield_node) and elbow_l and body:
		var hand := elbow_l.global_transform * Vector3(0, -0.27, 0)
		if two and elbow_r:
			hand = (hand + elbow_r.global_transform * Vector3(0, -0.27, 0)) * 0.5
		var up := body.global_basis.y.normalized()
		shield_node.global_position = hand + up * 0.09
		shield_node.global_basis = body.global_basis.orthonormalized() * Basis.from_euler(Vector3(-PI * 0.5 + 0.12, 0, 0))


## Dönüşün x ve z'si tek yazışta; ikisi de yerindeyse hiç yazılmaz
## Havada savrulan/düşen (activity "fall"; patlamada, surdan, merdivenden): kollar yukarı savrulur ve çırpınır, bacaklar
## ayrı ayrı tepinir, gövde geriye kaykılır, baş geride. Kişiden kişiye evre ve genlik farklı (aynı kalıp tahta duruş
## değil). Zaman durunca (donma karesi) o anki duruşta kalır. Eski: tek sabit duruş (STATIC_POSES "fall").
func _savrulma(k: float) -> void:
	var sd := float(owner.get_instance_id() % 997) if owner else 0.0
	var ph := sd * 0.37
	var a := 0.7 + fmod(sd * 0.13, 0.5)
	var t := _t * (7.5 + fmod(sd, 3.0))
	body.rotation.x = lerpf(body.rotation.x, -0.3 - 0.15 * sin(t * 0.5 + ph), k)
	body.rotation.z = lerpf(body.rotation.z, 0.12 * sin(ph), k)
	if leg_l:
		leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.7 + sin(t + ph) * 0.55 * a, 0, -0.18 - 0.1 * sin(t * 0.7)), k)
	if leg_r:
		leg_r.rotation = leg_r.rotation.lerp(Vector3(0.1 + sin(t + ph + PI) * 0.55 * a, 0, 0.18 + 0.1 * sin(t * 0.8)), k)
	_knee(knee_l, 0.8 + 0.5 * sin(t * 1.3 + ph), k)
	_knee(knee_r, 0.5 + 0.5 * sin(t * 1.3 + ph + 2.0), k)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.3 + sin(t * 1.1 + ph) * 0.8 * a, 0, -0.55 - 0.35 * sin(t * 0.9 + ph)), k)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.0 + sin(t * 1.1 + ph + 2.4) * 0.8 * a, 0, 0.55 + 0.35 * sin(t * 0.8)), k)
	_elbow(elbow_l, -0.4 - 0.5 * (0.5 + 0.5 * sin(t * 1.7 + ph)), k)
	_elbow(elbow_r, -0.4 - 0.5 * (0.5 + 0.5 * sin(t * 1.5 + ph + 1.0)), k)
	if head:
		head.rotation = head.rotation.lerp(Vector3(-0.35, 0.2 * sin(ph), 0), k)
	body.position.y = lerpf(body.position.y, 0.0, k)


func _set_xz(n: Node3D, x: float, z: float) -> void:
	var r := n.rotation
	if absf(r.y) > 0.01:
		# 0.99.139: bağdaştan kalkış (bacak Y'de büyük açıda): Euler bileşenleri tek tek sıfırlanırsa bacak garip
		# ara pozlardan geçer; kuaterniyonla hedefe yumuşakça döner
		n.quaternion = n.quaternion.slerp(Quaternion.from_euler(Vector3(x, 0.0, z)), 0.3)
		return
	if absf(r.x - x) + absf(r.z - z) > 0.0004:
		n.rotation = Vector3(x, r.y, z)


func _knee(n: Node3D, a: float, k := 1.0) -> void:
	if n:
		var r := n.rotation.x
		var v := lerpf(r, a, k)
		if absf(v - r) > 0.0004:     # yerine oturmuşsa yazılmaz (her yazış alt ağacı dolaşır)
			n.rotation.x = v


## Yük taşıma kolları: önde tutulan yük (iki kol öne) ya da omuzda kalas (sağ el omuzdaki kalası tutar, sol kol serbest).
func _carry_arms(k: float) -> void:
	if owner and owner.has_meta("shoulder_load"):
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.75, 0, 0.3), k)
		arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.15, 0, -0.12), k)
		_elbow(elbow_r, -1.7, k)
		_elbow(elbow_l, -0.3, k)
		return
	# Kollar öne ve içe: eller yükün iki yanında (x ≈ ±0.25), yük gövdeden açıkta (Person.carry load_z)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.72, 0, -0.2), k)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.72, 0, 0.2), k)
	_elbow(elbow_l, -0.95, k)
	_elbow(elbow_r, -0.95, k)


## Önündeki arabanın tutamağını iki eliyle kavrar (Kurye Zeki): yürürken de, dururken de
func _push_arms(k: float) -> void:
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.9, 0, 0.1), k)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.9, 0, -0.1), k)
	_elbow(elbow_r, -0.35, k)
	_elbow(elbow_l, -0.35, k)


func _elbow(n: Node3D, a: float, k := 1.0) -> void:
	if n:
		var r := n.rotation.x
		var v := lerpf(r, a, k)
		if absf(v - r) > 0.0004:
			n.rotation.x = v


## Fener tutan sağ kol: üst kol öne 60°, ön kol neredeyse yatay (ikisi birlikte 83°: ışık 7° aşağı), el göğsün önünde
func _beam_arm(k: float) -> void:
	if not beam_arm or arm_r == null:
		return
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.05, 0, 0.06), k)
	_elbow(elbow_r, -0.4, k)


## İş hareketi; true dönerse normal boşta/konuşma animasyonu atlanır.
## Konuşurken de kolları iş duruşunda kalanlar: gazeteyi tutan (Sabri), arabayı iten (Zeki), elleri arkada ceza
## köşesindeki (Hitler; konuşma jestiyle kolları önündeki duvara giriyordu)
## Oturuş etkinlikleri (konuşma jesti bunlarda kısıtlanır: el koltuğa/banka girmesin)
const SEATED := ["sit", "sit_ground", "write", "row", "whittle", "read_ground", "doze", "write_desk", "sit_astride"]
## Yerde bağdaş kuranlar (bacak pivotlarının bağdaş açıları; _activity)
const BAGDAS := ["sit_ground", "write", "read_ground"]
const BAGDAS_L := Vector3(-0.310813, -2.38778, 1.465995)
const BAGDAS_R := Vector3(-0.310813, 2.38778, -1.465995)
const BAGDAS_DIZ := 2.629
## 0.99.144 inceleme13 (28o Fatih atta konuşurken, iki ajan 4/4): binici konuşma jestine geçip dizgini bırakıyordu (kol
## omuz hizasında öne dümdüz, el açık; dizgin avucun altından geçiyordu). Eyerde eller dizginde kalır
const HOLD_WHILE_TALKING := ["hold_paper", "push", "hands_behind", "doze", "sit_astride", "ride"]


func _activity(delta: float, talking: bool, k: float) -> bool:
	if activity == "ride":
		# Eyerde: bacaklar iki yana açık ve aşağıda, dizler hafif bükük; atın adımıyla gövde hafifçe sallanır
		body.position.y = lerpf(body.position.y, -0.3, k)
		body.rotation.x = lerpf(body.rotation.x, 0.05 + sin(_t * 5.0) * 0.02, k)
		if leg_l:
			leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.85, 0, -0.5), k)
		if leg_r:
			leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.85, 0, 0.5), k)
		_knee(knee_l, 1.1, k)
		_knee(knee_r, 1.1, k)
	var sitting := activity in SEATED
	if sitting:
		var drop := -0.22 if activity in ["sit", "row", "whittle", "doze", "write_desk", "sit_astride"] else -0.56
		body.position.y = lerpf(body.position.y, drop, k)
		# "doze": masaya kapanıp uyuklar (gövde öne yatık, nefesle hafif kalkıp iner). Gövdenin dönme noktası
		# ayaklardaydı: öne yatınca bütün gövde tabureden kayıp masanın içine giriyordu; kalça (0,69) çevresinde döner.
		var lean := 0.08 if activity in ["write", "read_ground", "write_desk", "sit_astride"] else (0.95 + sin(_t * 0.8) * 0.025 if activity == "doze" else 0.0)
		body.rotation.x = lerpf(body.rotation.x, lean, k)
		if activity == "doze":
			body.position.y = lerpf(body.position.y, drop + 0.69 * (1.0 - cos(lean)), k)
			body.position.z = lerpf(body.position.z, -0.69 * sin(lean), k)
		var bagdas := activity in BAGDAS
		if bagdas:
			# 0.99.139 BAĞDAŞ: uyluklar dışa-öne neredeyse yatay, baldırlar öbür uyluğun altına yatay girer (dizler dışta,
			# ayaklar karşı dizin altında). Eski poz uyluğu öne yatay, baldırı dik geri katlıyordu: diz üstü/çömelme; modelli
			# kişi ayaklarının üstünde, minderden havada çömelmiş görünüyordu (17e ders: şehzade ve Gürânî). Açılar
			# gövde uzayında uyluk (±0,75; -0,1; 0,66), baldır (∓0,92; -0,06; -0,22) yönünden çözüldü (YXZ).
			if leg_l:
				leg_l.quaternion = leg_l.quaternion.slerp(Quaternion.from_euler(BAGDAS_L), k)
			if leg_r:
				leg_r.quaternion = leg_r.quaternion.slerp(Quaternion.from_euler(BAGDAS_R), k)
		else:
			if leg_l:
				leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.45, 0, -0.6 if activity == "sit_astride" else (-0.18 if not activity in ["sit", "whittle", "doze", "write_desk"] else -0.1)), k)
			if leg_r:
				leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.45, 0, 0.6 if activity == "sit_astride" else (0.18 if not activity in ["sit", "whittle", "doze", "write_desk"] else 0.1)), k)
		# Taburede baldırlar aşağı sarkar; yerde bağdaş: dizler katlanır
		var kb := 1.45 if activity in ["sit", "row", "whittle", "doze", "write_desk", "sit_astride"] else (BAGDAS_DIZ if bagdas else 2.3)
		_knee(knee_l, kb, k)
		_knee(knee_r, kb, k)
	if (talking and not activity in HOLD_WHILE_TALKING) or arm_l == null or arm_r == null:
		# Konuşurken oturuş sürer, kollar ve baş normal konuşma jestine döner (elindekini bırakamayanlar hariç)
		return false
	var t := _t
	# Hücum pozları (Crowd ile pişirilir; merdivendekiler canlı): run_a/run_b koşu adımının iki ucu, leap siperden
	# ya da hendek kenarından sıçrayış, climb_a/climb_b merdivende sırayla el ve ayak.
	if activity == "fall" and Yigilma.etkin:
		_savrulma(clampf(k * 2.5, 0.0, 1.0))
		return true
	if STATIC_POSES.has(activity):
		var sp: Array = STATIC_POSES[activity]
		body.rotation.x = lerpf(body.rotation.x, sp[0], k)
		body.rotation.z = lerpf(body.rotation.z, 0.0, k)
		if leg_l:
			leg_l.rotation = leg_l.rotation.lerp(Vector3(sp[1], 0, -0.04), k)
		if leg_r:
			leg_r.rotation = leg_r.rotation.lerp(Vector3(sp[2], 0, 0.04), k)
		_knee(knee_l, sp[3], k)
		_knee(knee_r, sp[4], k)
		arm_l.rotation = arm_l.rotation.lerp(Vector3(sp[5], 0, -arm_rest_z - sp[9]), k)
		arm_r.rotation = arm_r.rotation.lerp(Vector3(sp[6], 0, arm_rest_z + sp[9]), k)
		_elbow(elbow_l, sp[7], k)
		_elbow(elbow_r, sp[8], k)
		if head:
			head.rotation = head.rotation.lerp(Vector3(-sp[0] * 0.6, 0, 0), k)
		# Çömelince kalça iner, ayaklar yerde kalır (bacaklar gövdeye bağlı: gövde az eğilir)
		body.position.y = lerpf(body.position.y, -0.46 if activity in ["crouch", "stretch_low"] else 0.0, k)
		_shield_arms(k)
		return true
	match activity:
		"halay", "halay_lead":
			# Halay (halay_bpm, varsayılan 104 vuruş/dk): omuz omuza, serçe parmaklar komşunun elinde (kollar yana ve omuz hizasında),
			# her vuruşta dizler kırılır, omuzlar titrer; iki adım sağa bir adım sola. Halaybaşı sağ elinde mendil sallar.
			var beat := t * TAU * halay_bpm / 60.0 * 0.5 + halay_offset
			var dip := maxf(0.0, sin(beat * 2.0))
			body.position.y = lerpf(body.position.y, -0.04 * dip, k * 2.0)
			body.rotation.z = sin(beat * 4.0) * 0.05
			body.rotation.x = lerpf(body.rotation.x, 0.04, k)
			var step := sin(beat)
			if leg_l:
				leg_l.rotation = Vector3(maxf(0.0, step) * -0.35, 0, -0.12 - maxf(0.0, -step) * 0.15)
			if leg_r:
				leg_r.rotation = Vector3(maxf(0.0, -step) * -0.35, 0, 0.12 + maxf(0.0, step) * 0.15)
			_knee(knee_l, 0.15 + dip * 0.35 + maxf(0.0, step) * 0.4)
			_knee(knee_r, 0.15 + dip * 0.35 + maxf(0.0, -step) * 0.4)
			var sh := sin(beat * 4.0) * 0.06
			arm_l.rotation = Vector3(-0.35 + sh, 0, -1.15)
			_elbow(elbow_l, -0.7)
			if activity == "halay_lead":
				arm_r.rotation = Vector3(-2.7, 0, 0.35 + sin(t * 9.0) * 0.35)
				_elbow(elbow_r, -0.25 + sin(t * 9.0) * 0.2)
			else:
				arm_r.rotation = Vector3(-0.35 - sh, 0, 1.15)
				_elbow(elbow_r, -0.7)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.05 + dip * 0.05, sin(beat * 0.5) * 0.2, 0), k)
		"clap":
			# Alkış: eller göğüs önünde, ritimle birleşir
			var c := absf(sin(t * TAU * halay_bpm / 60.0 * 0.5 + halay_offset))
			arm_r.rotation = Vector3(-1.05, 0, 0.1 + c * 0.35)
			arm_l.rotation = Vector3(-1.05, 0, -0.1 - c * 0.35)
			_elbow(elbow_r, -0.9)
			_elbow(elbow_l, -0.9)
			body.position.y = lerpf(body.position.y, sin(t * 5.4) * 0.008, k)
		"row":
			if row_phase <= ROW_REST + 0.5:
				# Kürek başında dinlenir: eller dizlerde, gövde dik
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55, 0, 0.14), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.55, 0, -0.14), k)
				_elbow(elbow_r, -0.75, k)
				_elbow(elbow_l, -0.75, k)
				body.rotation.x = lerpf(body.rotation.x, 0.06, k)
				if head:
					head.rotation = head.rotation.lerp(Vector3(-0.05, 0, 0), k)
				return true
			# Kürek: kollar önde yakalar, gövde geriye yaslanıp çeker (row_phase dışarıdan: kürekçiler birlikte)
			var ph := row_phase if row_phase >= 0.0 else fmod(t * 0.7, 1.0)
			var pull := sin(ph * PI) if ph < 0.5 else 0.0
			var ret := 1.0 - (ph - 0.5) * 2.0 if ph >= 0.5 else 1.0
			var reach := clampf(ret - pull, 0.0, 1.0)
			arm_r.rotation = Vector3(lerpf(-0.5, -1.35, reach), 0, 0.12)
			arm_l.rotation = Vector3(lerpf(-0.5, -1.35, reach), 0, -0.12)
			_elbow(elbow_r, lerpf(-1.5, -0.2, reach))
			_elbow(elbow_l, lerpf(-1.5, -0.2, reach))
			body.rotation.x = lerpf(-0.16, 0.26, reach)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.1, 0, 0), k)
		"fly":
			# Uçuş (Nihat'ın Kaldırma Formu Z-9): kollar öne uzanır, bacaklar bitişik ve hafif geride, baş yukarı
			# (gövdeyi yataya yakın eğen, bu kişiyi taşıyan düğümdür)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.85, 0, 0.12), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.7 + sin(t * 1.3) * 0.08, 0, -0.18), k)
			_elbow(elbow_r, -0.1, k)
			_elbow(elbow_l, -0.25, k)
			if leg_l:
				leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.15 + sin(t * 2.0) * 0.05, k)
			if leg_r:
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.2 - sin(t * 2.0) * 0.05, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.75, 0, 0), k)
		"hover":
			# Z-9 uçuş platformunda ayakta: dizler hafif kırık, kollar dengede yana açık, bir el şapkayı tutar gibi
			# yukarıda; hafif salınım (taşıyan düğüm yön verir ve dönüşte yatar)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.35 + sin(t * 1.7) * 0.06, 0, 0.75), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.6, 0, -0.35), k)
			_elbow(elbow_r, -0.35, k)
			_elbow(elbow_l, -1.9, k)
			if leg_l:
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.12, k)
				leg_l.rotation.z = lerpf(leg_l.rotation.z, -0.05, k)       # bacaklar dışa (eskiden içe: çaprazlaşıyordu)
			if leg_r:
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.1, k)
				leg_r.rotation.z = lerpf(leg_r.rotation.z, 0.05, k)
			body.rotation.x = lerpf(body.rotation.x, 0.08, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.05, sin(t * 0.6) * 0.15, 0), k)
		"swim":
			# Suda çırpınır: kollar sırayla suyun üstüne, baş yukarıda
			arm_r.rotation = Vector3(-2.3 + sin(t * 5.0) * 0.6, 0, 0.45)
			arm_l.rotation = Vector3(-2.3 - sin(t * 5.0) * 0.6, 0, -0.45)
			_elbow(elbow_r, -0.4 + sin(t * 5.0) * 0.3)
			_elbow(elbow_l, -0.4 - sin(t * 5.0) * 0.3)
			body.rotation.x = lerpf(body.rotation.x, 0.3, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.45, sin(t * 1.7) * 0.3, 0), k)
		"ride":
			# Dizgin: iki el önde, alçakta. inceleme14 (28o Fatih atta, iki ajan 4–6/10: "iki kol dirsekte kilitli, zombi
			# gibi öne uzanmış", "tavuk kanadı"): üst kol 43° öne, dirsek 57° → ön kol yukarı, eller göğüs hizasında ve omuz
			# genişliğinde açıktı. Binicide üst kol gövdenin yanında hafif önde, dirsek ~80° bükük, eller eğerin önünde
			# bel hizasında; ön kollar içe döner (GDeri BINIS_BURULMA), eller birbirine yaklaşır
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.32, 0, 0.12), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.32, 0, -0.12), k)
			_elbow(elbow_r, -1.3, k)
			_elbow(elbow_l, -1.3, k)
			if head and talking:
				# W17B: konuşan atlı başını sallar (_hold_head'in konuşma başı); 28o'da Fatih konuşurken başı yalnız yavaşça
				# bakınıyordu (0,04 rad, 12 s'lik dönem)
				head.rotation = head.rotation.lerp(Vector3(sin(t * 5.2) * 0.07, sin(t * 1.3) * 0.12, sin(t * 2.1) * 0.04), clampf(delta * 4.0, 0.0, 1.0))
			elif head:
				head.rotation = head.rotation.lerp(Vector3(sin(t * 0.5) * 0.04, sin(t * 0.3) * 0.25, 0), clampf(delta * 2.0, 0.0, 1.0))
		"sit", "sit_ground":
			# Eller dizlerde. 0.99.139: bağdaşta dizler dışta ve önde (sit_ground): kol aşağı-öne-dışa, dirsek hafif bükük;
			# taburede dizler önde (eski poz). Bağdaşta eski poz elleri dizlerin arasında boşlukta öne uzatıyordu (17e ders)
			var yer := activity == "sit_ground"
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.5, 0, 0.22) if yer else Vector3(-0.35, 0, 0.15), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.5, 0, -0.22) if yer else Vector3(-0.35, 0, -0.15), k)
			_elbow(elbow_r, -0.25 if yer else -0.9, k)
			_elbow(elbow_l, -0.25 if yer else -0.9, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(sin(t * 0.5) * 0.05, sin(t * 0.37) * 0.3, 0), clampf(delta * 2.0, 0.0, 1.0))
		"doze":
			# Kollar masanın üstünde öne uzanık, baş ikisinin arasında yanağı üstünde (gövde 0,95 rad öne yatık: kolun
			# gövdeye göre -2,5 rad'ı dünyada masaya paralel)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.45, 0, 0.32), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.45, 0, -0.32), k)
			_elbow(elbow_r, -0.35, k)
			_elbow(elbow_l, -0.35, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.35, 0.0, 0.45), k)
		"hold_paper":
			# Gazeteyi iki eliyle yüzünün önünde tutar (Kayıp Eşya'nın Sabri'si); konuşurken göğsüne indirir, üstünden bakar
			# (gazete Bureau'da bu iki yüksekliğe göre iner/kalkar)
			if talking:
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55, -0.3, 0.05), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.55, 0.3, -0.05), k)
				_elbow(elbow_r, -1.05, k)
				_elbow(elbow_l, -1.05, k)
			else:
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.85, -0.25, 0.05), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.85, 0.25, -0.05), k)
				_elbow(elbow_r, -1.35, k)
				_elbow(elbow_l, -1.35, k)
				if head:
					head.rotation = head.rotation.lerp(Vector3(0.12, sin(t * 0.3) * 0.05, 0), k)
		"sit_astride":
			# Sandalyeye ters, ata biner gibi oturur (Nasreddin Hoca): bacaklar sırtlığın iki yanında, kollar sırtlığın
			# üstünde kavuşuk; konuşurken de bu duruş korunur (kol sallarsa sırtlığa girer)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.95, -0.45, -0.1), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.95, 0.45, 0.1), k)
			_elbow(elbow_r, -0.75, k)
			_elbow(elbow_l, -0.75, k)
			return _hold_head(delta, talking)
		"hands_behind":
			# Eller arkada kavuşuk (ceza köşesi): kollar geriye ve içe, dirsekler hafif bükük
			arm_r.rotation = arm_r.rotation.lerp(Vector3(0.38, 0.5, -0.12), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(0.38, -0.5, 0.12), k)
			_elbow(elbow_r, -0.55, k)
			_elbow(elbow_l, -0.55, k)
			body.position.y = lerpf(body.position.y, sin(t * 1.6) * 0.008, k)
			return _hold_head(delta, talking)
		"arms_folded":
			# Kollar göğüste kavuşuk, kendinden emin duruş (Büro: Cengiz Han). Göğüs nefesle hafif kalkar.
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.4, -0.6, -0.3), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.47, 0.6, 0.3), k)
			_elbow(elbow_r, -1.95, k)
			_elbow(elbow_l, -1.95, k)
			body.position.y = lerpf(body.position.y, sin(t * 1.6) * 0.008, k)
			return false if head == null else _idle_head(delta)
		"hand_in_coat":
			# Napolyon'un meşhur duruşu: sağ el yeleğin içinde göğüste, sol kol arkada
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.38, -0.5, -0.22), k)
			_elbow(elbow_r, -1.9, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(0.35, 0, -0.18), k)
			_elbow(elbow_l, -0.5, k)
			body.position.y = lerpf(body.position.y, sin(t * 1.6) * 0.008, k)
			return false if head == null else _idle_head(delta)
		"push":
			_push_arms(k)
			body.rotation.x = lerpf(body.rotation.x, 0.08, k)
			return false if head == null else _idle_head(delta)
		"write", "write_desk":
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.05 + sin(t * 11.0) * 0.04, 0, 0.12 + sin(t * 2.3) * 0.08), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.9, 0, -0.1), k)
			_elbow(elbow_r, -0.5 + sin(t * 11.0) * 0.08, k)
			_elbow(elbow_l, -0.6, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.38, sin(t * 0.4) * 0.08, 0), k)
		"stir":
			arm_r.rotation = Vector3(-0.8 + sin(t * 3.0) * 0.22, 0, 0.3 + cos(t * 3.0) * 0.22)
			_elbow(elbow_r, -0.7 + cos(t * 3.0) * 0.2, k)
			_elbow(elbow_l, -0.8, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.75, 0, -0.2), k)
			body.rotation.x = lerpf(body.rotation.x, 0.14, k)
			body.position.y = lerpf(body.position.y, sin(t * 3.0) * 0.01, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.3, sin(t * 0.6) * 0.15, 0), k)
		"read_ground":
			# Bağdaş kurmuş okur: kitap kucakta (Person verir), iki el kenarlarında; arada sağ el sayfayı çevirir
			var flip := fmod(t * 0.18, 1.0)
			var reach := smoothstep(0.88, 0.94, flip) * (1.0 - smoothstep(0.96, 1.0, flip))
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.62, 0, -0.08), k)
			_elbow(elbow_l, -0.75, k)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.62 - reach * 0.25, 0, 0.08 - reach * 0.3), k)
			_elbow(elbow_r, -0.75 - reach * 0.2, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.42, sin(t * 0.25) * 0.06, 0), k)
		"whittle":
			# Yontma: sol el sopayı dizlerin üstünde öne eğik tutar; sağ el bıçağı sopa boyunca kendinden dışarı çeker
			# (yavaş itiş, hızlı geri dönüş), baş işe eğik, arada sopayı çevirip bakar
			var ph := fmod(t * 0.9, 1.0)
			var push := smoothstep(0.0, 0.7, ph) if ph < 0.7 else 1.0 - (ph - 0.7) / 0.3
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.95, 0, -0.02 + sin(t * 0.35) * 0.04), k)
			_elbow(elbow_l, -1.15, k)
			arm_r.rotation = Vector3(lerpf(-0.75, -1.05, push), 0, lerpf(0.05, -0.12, push))
			_elbow(elbow_r, lerpf(-1.45, -0.95, push))
			body.rotation.x = lerpf(body.rotation.x, 0.16, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.45, -0.12 + sin(t * 0.3) * 0.08, 0), k)
		"chop":
			arm_r.rotation = Vector3(-0.7 - absf(sin(t * 8.0)) * 0.25, 0, 0.2)
			_elbow(elbow_r, -0.6 - absf(sin(t * 8.0)) * 0.5)
			_elbow(elbow_l, -0.9, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.85, 0, -0.1), k)
			body.rotation.x = lerpf(body.rotation.x, 0.1, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.35, sin(t * 0.5) * 0.1, 0), k)
		"hammer":
			var ph := fmod(t * 1.4, 1.0)
			var swing := -2.5 + pow(ph, 3.0) * 1.9 if ph < 0.85 else -0.6 - (ph - 0.85) / 0.15 * 1.9
			arm_r.rotation = Vector3(swing, 0, 0.15)
			# Çekiç kalkarken dirsek bükülür, inerken kol açılır
			_elbow(elbow_r, -1.3 * (1.0 - clampf((swing + 2.5) / 1.9, 0.0, 1.0)) - 0.2)
			_elbow(elbow_l, -0.7, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.8, 0, -0.25), k)
			body.rotation.x = lerpf(body.rotation.x, 0.18, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.35, 0, 0), k)
		"paint":
			arm_r.rotation = Vector3(-1.2 + sin(t * 2.2) * 0.2, 0, 0.3 + sin(t * 1.3) * 0.15)
			_elbow(elbow_r, -0.5 + sin(t * 2.2) * 0.3, k)
			_elbow(elbow_l, -1.2, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.5, 0, -0.35), k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.05, sin(t * 0.5) * 0.1, sin(t * 0.8) * 0.1), k)
		"dig":
			# Bel/kürekle kazar (Items "shovel"; sol el sapta: Items._tool_loop): bastırır, kaldırır, yana savurur.
			# Faz kişiden kişiye _t ile değişir (yan yana kazanlar aynı anda inmez).
			var ph := fmod(t * 0.45, 1.0)
			var push := smoothstep(0.0, 0.3, ph) * (1.0 - smoothstep(0.42, 0.62, ph))
			var toss := smoothstep(0.66, 0.8, ph) * (1.0 - smoothstep(0.86, 1.0, ph))
			body.rotation.x = lerpf(body.rotation.x, 0.22 + push * 0.18 - toss * 0.12, k)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55 - toss * 0.55 + push * 0.2, 0, 0.16 + toss * 0.12), k)
			_elbow(elbow_r, -0.95 + push * 0.45, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.9, 0, -0.1), k)
			_elbow(elbow_l, -0.4, k)
			_knee(knee_l, 0.12 + push * 0.3, k)
			_knee(knee_r, 0.05 + push * 0.12, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.4 - toss * 0.2, toss * 0.25, 0), k)
		"sweep":
			# Süpürür (Items "broom"; sol el sapta): kollar önde aşağıda, süpürge yerde iki yana gider gelir
			var sw := sin(t * 2.6)
			body.rotation.x = lerpf(body.rotation.x, 0.2, k)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55 + sw * 0.08, 0, 0.12 + sw * 0.28), k * 2.0)
			_elbow(elbow_r, -0.75, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.8, 0, -0.1), k)
			_elbow(elbow_l, -0.35, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.35, sw * 0.12, 0), k)
		"saw":
			# Testere (Items "saw"): sağ kol ileri-geri iter çeker, sol el kütüğün üstüne dayalı, gövde işe eğik
			var sp := sin(t * 4.2)
			body.rotation.x = lerpf(body.rotation.x, 0.3, k)
			arm_r.rotation = Vector3(-0.85 - sp * 0.25, 0, 0.1)
			_elbow(elbow_r, -0.75 + sp * 0.55)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.95, 0, -0.25), k)
			_elbow(elbow_l, -0.55, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.4, 0, 0), k)
		"carry":
			_carry_arms(k)
			# Yük taşıyan da nefes alır, ağırlığını yükün altında hafifçe değiştirir (yoksa bütünüyle donuk duruyordu)
			if speed < 0.2:
				var br := sin(_t * 1.7)
				body.position.y = lerpf(body.position.y, br * 0.012, k)
				body.rotation.z = lerpf(body.rotation.z, sin(_t * 0.5) * 0.03, k)
			return false if head == null else _idle_head(delta)
		_:
			return false
	return true


## Boşta kıpırdanma (kalabalık donuk durmasın): 6-16 sn'de bir, 1,2-2,4 sn süren küçük bir hareket. Kol hedeflerine
## eklenen farklar döner: [sağ kol x, sağ kol z, sol kol x, sol kol z, sağ dirsek, sol dirsek]. Konuşurken, sahne bir
## iş verdiyse (activity), kilitliyken (emote) ya da yürürken olmaz.
var _fid_t := -1.0
var _fid_left := 0.0
var _fid_kind := -1
const FIDGETS := [
	[-2.55, 0.12, 0.0, 0.0, -2.1, 0.0],    # başını kaşır (sağ kol yukarı, önkol başa katlanır)
	[-0.75, -0.25, -0.75, 0.25, -1.3, -1.3], # ellerini ovuşturur (önde buluşur)
	[0.0, 0.0, -0.45, 0.1, 0.0, -0.7],     # sol el kuşağı düzeltir
	[0.4, -0.12, 0.4, 0.12, 0.0, 0.0],     # kollar arkada (dinlenir)
	[-0.2, 0.22, -0.2, -0.22, -0.3, -0.3], # omuz silkeler, gerinir
]


func _fidget(delta: float) -> Array:
	var none := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if lock > 0 or activity != "" or speed > 0.2:
		_fid_left = 0.0
		return none
	if _fid_t < 0.0:
		_fid_t = randf_range(3.0, 14.0)
	if _fid_left > 0.0:
		_fid_left -= delta
		return FIDGETS[_fid_kind]
	_fid_t -= delta
	if _fid_t <= 0.0:
		_fid_t = randf_range(6.0, 16.0)
		_fid_kind = randi() % FIDGETS.size()
		# Elinde uzun eşya (mızrak, kılıç, kalkan, kazma) olan başını kaşımaz, elleri arkaya/önde ovuşturmaz: eşya
		# başa, eteğe ve gövdeye girerdi; yalnız omuz silkme (4) kalır
		if owner != null and owner.has_meta("armed"):
			_fid_kind = FIDGETS.size() - 1
		_fid_left = randf_range(1.2, 2.4)
	return none


## Oyuncu yakındaysa (4,5 m) ve önündeyse başını ona çevirir (insan gibi: yanından geçene bakar). Baş yerel dönüşü
## döner; değilse Vector3.INF.
static var _player_ref: Node3D
var _glance_t := 0.0
var _glance_on := false


func _player_glance() -> Vector3:
	if head == null or owner == null or not owner.is_inside_tree():
		return Vector3.INF
	if activity in ["sleep", "lie", "doze", "swim"]:
		return Vector3.INF      # uyuyan oyuncuya bakmaz
	if _player_ref == null or not is_instance_valid(_player_ref) or not _player_ref.is_inside_tree():
		_player_ref = owner.get_tree().get_first_node_in_group("player") as Node3D
		if _player_ref == null:
			return Vector3.INF
	var cam = _player_ref.get("camera")
	var eye: Vector3 = (cam as Node3D).global_position if cam is Node3D else _player_ref.global_position + Vector3(0, 1.6, 0)
	var d := owner.global_transform.basis.inverse() * (eye - head.global_position)
	var flat := Vector2(d.x, d.z).length()
	# Sokak gözü (StreetEye): tuhaflık gören 30 m'ye kadar, omzunun üstünden de dönüp bakar
	if stare_t > 0.0:
		stare_t -= owner.get_process_delta_time()
		if flat > 0.4 and flat < 30.0:
			return Vector3(clampf(-atan2(d.y, flat), -0.35, 0.3), clampf(atan2(d.x, d.z), -1.3, 1.3), 0.0)
	# Bakış ara sıra kesilir (hep dik dik bakmasın): yakınken 3-6 sn bakar, 1-3 sn bırakır
	_glance_t -= owner.get_process_delta_time()
	if _glance_t <= 0.0:
		_glance_on = not _glance_on
		_glance_t = randf_range(3.0, 6.0) if _glance_on else randf_range(1.0, 3.0)
	if flat > 4.5 or flat < 0.4 or not _glance_on:
		return Vector3.INF
	var yaw := atan2(d.x, d.z)
	if absf(yaw) > 1.7:
		return Vector3.INF               # arkasında: dönüp bakmaz
	var pitch := -atan2(d.y, flat)
	return Vector3(clampf(pitch, -0.35, 0.3), clampf(yaw, -0.9, 0.9), 0.0)


## Kolları bir duruşta tutulan etkinlikler (eller arkada, sandalyeye ters): konuşurken de kollar yerinde kalır, yalnız
## baş konuşur. false dönerse genel kod konuşma jestini kollara uygulayıp duruşu bozuyordu (Hitler'in kolları duvara).
func _hold_head(delta: float, talking: bool) -> bool:
	if head == null:
		return true
	if not talking:
		return _idle_head(delta)
	head.rotation = head.rotation.lerp(Vector3(sin(_t * 5.2) * 0.07, sin(_t * 1.3) * 0.12, sin(_t * 2.1) * 0.04), clampf(delta * 4.0, 0.0, 1.0))
	return true


func _idle_head(delta: float) -> bool:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = randf_range(2.0, 5.0)
		_look_yaw = randf_range(-0.45, 0.45) if randf() < 0.6 else 0.0
	head.rotation = head.rotation.lerp(Vector3(0, _look_yaw, 0), clampf(delta * 4.0, 0.0, 1.0))
	return true


## Tepki animasyonları: "surprise", "laugh", "shrug", "wave", "nod", "facepalm", "cheer", "point" (işaret),
## "arms_cross" (kol kavuşturma), "swing" (değnek savurma) ve ötekiler (aşağıda).
## Yalnız gövdeyi/başı oynatan tepkiler (kollar serbest; GDeri boşta kol sarkıklığını bunlarda da uygular)
const GOVDE_EMOTE := ["bow", "lean", "nod"]
var emote_govde := 0          # süren gövde tepkisi sayısı (lock'un bu kadarı kolları tutmaz)

func emote(kind: String) -> void:
	if not owner.is_inside_tree() or arm_l == null or arm_r == null:
		return
	lock += 1
	var govde := kind in GOVDE_EMOTE
	if govde:
		emote_govde += 1
	var tw := owner.create_tween()
	match kind:
		"surprise":
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-2.6, 0, 0.5), 0.15)
			tw.tween_property(arm_l, "rotation", Vector3(-2.6, 0, -0.5), 0.15)
			_tw_elbows(tw, -0.45, 0.15)
			tw.tween_property(body, "rotation:x", -0.12, 0.15)
			if head:
				tw.tween_property(head, "rotation:x", -0.2, 0.15)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.03, 0.15)
			tw.set_parallel(false)
			tw.tween_interval(0.7)
		"laugh":
			# Göbeğini tutarak güler
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-0.35, 0, 0.3), 0.15)
			tw.tween_property(arm_l, "rotation", Vector3(-0.35, 0, -0.3), 0.15)
			_tw_elbows(tw, -1.35, 0.15)
			tw.set_parallel(false)
			for i in 6:
				tw.tween_property(body, "rotation:x", 0.12, 0.09)
				tw.tween_property(body, "rotation:x", -0.04, 0.09)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.25, 0.3)
		"shrug":
			tw.set_parallel(true)
			# Klasik omuz silkme: kollar yanda, önkollar yukarı, avuçlar açık
			tw.tween_property(arm_r, "rotation", Vector3(-0.15, 0, 0.45), 0.2)
			tw.tween_property(arm_l, "rotation", Vector3(-0.15, 0, -0.45), 0.2)
			_tw_elbows(tw, -1.55, 0.2)
			tw.tween_property(body, "position:y", body.position.y + 0.03, 0.2)
			if head:
				tw.tween_property(head, "rotation:z", 0.2, 0.2)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.02, 0.2)
			tw.set_parallel(false)
			tw.tween_interval(0.6)
		"wave":
			# Kol kalkar, el dirsekten sallanır
			tw.tween_property(arm_r, "rotation", Vector3(-2.5, 0, 0.45), 0.2)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation", Vector3(-0.35, 0, 0), 0.2)
				for i in 3:
					tw.tween_property(elbow_r, "rotation:z", 0.55, 0.14)
					tw.tween_property(elbow_r, "rotation:z", -0.45, 0.14)
				tw.tween_property(elbow_r, "rotation:z", 0.0, 0.1)
			else:
				for i in 3:
					tw.tween_property(arm_r, "rotation:z", 0.7, 0.14)
					tw.tween_property(arm_r, "rotation:z", 0.1, 0.14)
		"cross_self":
			# Haç çıkarır (Ortodoks): el alına, göğsüne, sağ omzuna, sol omzuna
			for spec: Array in [[Vector3(-1.2, 0, -0.05), -2.3], [Vector3(-0.55, 0, -0.05), -1.8], [Vector3(-0.85, 0, 0.12), -2.1],
					[Vector3(-0.85, 0, -0.42), -2.1]]:
				tw.tween_property(arm_r, "rotation", spec[0], 0.22).set_trans(Tween.TRANS_SINE)
				if elbow_r:
					tw.parallel().tween_property(elbow_r, "rotation:x", spec[1], 0.22)
				tw.tween_interval(0.08)
			if head:
				tw.tween_property(head, "rotation:x", 0.25, 0.2)
				tw.tween_property(head, "rotation:x", 0.0, 0.3)
		"wink":
			# Göz kırpar, başka birine: baş yana döner ve eğilir, gözler bir an kısılır
			if head:
				tw.tween_property(head, "rotation", Vector3(0.0, 0.55, 0.18), 0.18)
				tw.tween_callback(func(): _eyes_shut = 0.22)
				tw.tween_interval(0.5)
				tw.tween_property(head, "rotation", Vector3.ZERO, 0.25)
			else:
				tw.tween_interval(0.5)
		"nod":
			if head:
				for i in 2:
					tw.tween_property(head, "rotation:x", 0.3, 0.14)
					tw.tween_property(head, "rotation:x", -0.05, 0.14)
			else:
				tw.tween_interval(0.5)
		"facepalm":
			# El gerçekten yüze gider: kol öne, dirsek tam bükük
			tw.tween_property(arm_r, "rotation", Vector3(-1.25, 0, -0.35) if elbow_r else Vector3(-2.2, 0, -0.6), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -2.1, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.3, 0.25)
			tw.tween_interval(0.8)
		"cheer":
			var y0 := owner.position.y
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-2.9, 0, 0.2), 0.15)
			tw.tween_property(arm_l, "rotation", Vector3(-2.9, 0, -0.2), 0.15)
			_tw_elbows(tw, -0.3, 0.15)
			if knee_l and knee_r:
				tw.tween_property(knee_l, "rotation:x", 0.6, 0.15)
				tw.tween_property(knee_r, "rotation:x", 0.6, 0.15)
			# Sevinçle sıçrar: havadayken denetçi onu "havada duran" saymasın
			owner.set_meta("airborne", true)
			tw.tween_property(owner, "position:y", y0 + 0.25, 0.15)
			tw.set_parallel(false)
			tw.tween_property(owner, "position:y", y0, 0.2)
			tw.tween_callback(func():
				if is_instance_valid(owner):
					owner.remove_meta("airborne"))
			tw.tween_interval(0.3)
		"bow", "lean":
			# Saygıyla eğilme / öne eğilme (bir şeye bakmak için)
			var deep := 0.38 if kind == "bow" else 0.26
			tw.tween_property(body, "rotation:x", deep, 0.3).set_trans(Tween.TRANS_SINE)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.2, 0.3)
			tw.tween_interval(0.7 if kind == "bow" else 1.2)
			tw.tween_property(body, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		"sip", "eat", "sniff":
			# El ağza/buruna gider: yudum (bardak), yeme (bir tane), koklama (boş el)
			var prop := _hand_prop("cup" if kind == "sip" else ("bite" if kind == "eat" else ""))
			tw.tween_property(arm_r, "rotation", Vector3(-1.15, 0, -0.3), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -2.0, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.12 if kind == "sip" else 0.05, 0.25)
			if kind == "sip":
				tw.tween_callback(Audio.sfx_at.bind("tea_sip", body, -10.0))
			var reps := 2 if kind == "eat" else 1
			for i in reps:
				tw.tween_interval(0.35)
				if kind == "eat" and elbow_r:
					tw.tween_property(elbow_r, "rotation:x", -1.4, 0.15)
					tw.tween_property(elbow_r, "rotation:x", -2.0, 0.15)
			tw.tween_interval(0.5 if kind != "eat" else 0.2)
			if prop:
				tw.tween_callback(prop.queue_free)
		"stir_cup":
			# Bardaktaki çayı kaşıkla karıştırır, sonra bir yudum
			var cup := _hand_prop("cup")
			Audio.sfx_at("tea_stir", body, -8.0)   # kaşık bardakta döner, sonunda kenara iki kez vurur
			tw.tween_property(arm_r, "rotation", Vector3(-0.95, 0, -0.25), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -1.35, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.25, 0.25)
			for i in 4:
				tw.tween_property(arm_l, "rotation", Vector3(-0.9, 0, 0.2), 0.12)
				tw.tween_property(arm_l, "rotation", Vector3(-0.8, 0, 0.35), 0.12)
			tw.tween_property(arm_r, "rotation", Vector3(-1.15, 0, -0.3), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -2.0, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.12, 0.25)
			tw.tween_callback(Audio.sfx_at.bind("tea_sip", body, -10.0))
			tw.tween_interval(0.6)
			if cup:
				tw.tween_callback(cup.queue_free)
		"offer", "offer2", "offer_cup":
			# Bir şey uzatır (kalem, form, mektup, çay bardağı) ya da iki eliyle tartar
			var prop2 := _hand_prop("paper" if kind == "offer" else "cup") if kind != "offer2" else null
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-1.35, 0, 0.05), 0.3)
			if elbow_r:
				tw.tween_property(elbow_r, "rotation:x", -0.25, 0.3)
			if kind == "offer2":
				tw.tween_property(arm_l, "rotation", Vector3(-1.35, 0, -0.05), 0.3)
				if elbow_l:
					tw.tween_property(elbow_l, "rotation:x", -0.25, 0.3)
			tw.tween_property(body, "rotation:x", 0.08, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(1.1)
			if prop2:
				tw.tween_callback(prop2.queue_free)
		"read":
			# Kâğıdı iki eliyle tutar, başını eğip okur; elinde zaten bir şey varsa (küp, mektup) ona bakar, kâğıt çıkmaz
			var paper: Node3D = _hand_prop("paper") if _held == null else null
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-0.95, 0, -0.3), 0.3)
			tw.tween_property(arm_l, "rotation", Vector3(-0.95, 0, 0.3), 0.3)
			_tw_elbows(tw, -1.2, 0.3)
			if head:
				tw.tween_property(head, "rotation:x", 0.32, 0.3)
			tw.set_parallel(false)
			if head:
				for i in 2:
					tw.tween_property(head, "rotation:y", 0.12, 0.45)
					tw.tween_property(head, "rotation:y", -0.12, 0.45)
				tw.tween_property(head, "rotation:y", 0.0, 0.2)
			if paper:
				tw.tween_callback(paper.queue_free)
		"phone":
			# Telefonu eline alıp ekrana bakar (ekran yüzünü aydınlatır)
			var ph := _hand_prop("phone")
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-1.2, 0, -0.3), 0.3)
			if elbow_r:
				tw.tween_property(elbow_r, "rotation:x", -0.95, 0.3)
			if head:
				tw.tween_property(head, "rotation:x", 0.3, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(3.4)
			if ph:
				tw.tween_callback(ph.queue_free)
		"write":
			# Önünde yazar/imzalar: el küçük daireler çizer
			var pen := _hand_prop("pen")
			tw.tween_property(arm_r, "rotation", Vector3(-0.85, 0, -0.25), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -1.05, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.35, 0.25)
			for i in 5:
				tw.tween_property(arm_r, "rotation:z", -0.12, 0.1)
				tw.tween_property(arm_r, "rotation:z", -0.32, 0.1)
			if pen:
				tw.tween_callback(pen.queue_free)
		"stamp":
			tw.tween_property(arm_r, "rotation", Vector3(-2.2, 0, -0.1), 0.2).set_ease(Tween.EASE_OUT)
			tw.tween_property(arm_r, "rotation:x", -0.8, 0.08)
			tw.tween_interval(0.25)
		"sigh":
			var y1 := body.position.y
			tw.tween_property(body, "position:y", y1 + 0.025, 0.4).set_trans(Tween.TRANS_SINE)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.15, 0.4)
			tw.tween_property(body, "position:y", y1 - 0.015, 0.6).set_trans(Tween.TRANS_SINE)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.3, 0.6)
			tw.tween_interval(0.4)
			tw.tween_property(body, "position:y", y1, 0.3)
		"tearful":
			# Başı düşer, eliyle gözünü siler
			if head:
				tw.tween_property(head, "rotation:x", 0.28, 0.3)
			tw.parallel().tween_property(arm_r, "rotation", Vector3(-1.3, 0, -0.4), 0.3)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -2.15, 0.3)
			for i in 2:
				tw.tween_property(arm_r, "rotation:z", -0.25, 0.18)
				tw.tween_property(arm_r, "rotation:z", -0.45, 0.18)
			tw.tween_interval(0.6)
		"hat":
			# Şapkasını çıkarıp göğsüne bastırır
			tw.tween_property(arm_r, "rotation", Vector3(-2.75, 0, 0.1), 0.3)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -0.7, 0.3)
			tw.tween_interval(0.25)
			tw.tween_property(arm_r, "rotation", Vector3(-0.9, 0, -0.35), 0.35)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -1.6, 0.35)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.2, 0.35)
			tw.tween_interval(1.0)
		"point":
			# İşaret eder: kol omuz hizasında öne uzanır, dirsek düz; bir an tutar, iner
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-1.5, 0, 0.12), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if elbow_r:
				tw.tween_property(elbow_r, "rotation:x", -0.08, 0.22)
			tw.tween_property(body, "rotation:x", 0.06, 0.22)
			tw.set_parallel(false)
			tw.tween_interval(1.1)
		"arms_cross":
			# Kollarını kavuşturur (somurtkan dinleyiş): iki önkol göğsün önünde üst üste
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-0.55, 0, -0.42), 0.3)
			tw.tween_property(arm_l, "rotation", Vector3(-0.62, 0, 0.42), 0.3)
			_tw_elbows(tw, -1.75, 0.3)
			if head:
				tw.tween_property(head, "rotation:x", -0.08, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(2.2)
		"swing":
			# Değnek kalkar ve iner: kol başın üstüne gider, bir an durur, hızla öne savrulur
			tw.tween_property(arm_r, "rotation", Vector3(-2.9, 0, 0.25), 0.28).set_trans(Tween.TRANS_SINE)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -0.9, 0.28)
			tw.parallel().tween_property(body, "rotation:x", -0.12, 0.28)
			tw.tween_interval(0.18)
			tw.tween_property(arm_r, "rotation", Vector3(-0.85, 0, 0.1), 0.12).set_ease(Tween.EASE_IN)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -0.1, 0.12)
			tw.parallel().tween_property(body, "rotation:x", 0.22, 0.12)
			tw.tween_interval(0.5)
			tw.tween_property(body, "rotation:x", 0.0, 0.3)
		"whisper", "think":
			# Fısıltı: öne eğilip elini ağzına siper eder. Düşünme: eli çenede, baş yana
			var hand_z := 0.35 if kind == "whisper" else -0.3
			tw.set_parallel(true)
			if kind == "whisper":
				tw.tween_property(body, "rotation:x", 0.14, 0.3)
				tw.tween_property(arm_l, "rotation", Vector3(-1.25, 0, hand_z), 0.3)
				if elbow_l:
					tw.tween_property(elbow_l, "rotation:x", -2.0, 0.3)
			else:
				tw.tween_property(arm_r, "rotation", Vector3(-1.05, 0, hand_z), 0.3)
				if elbow_r:
					tw.tween_property(elbow_r, "rotation:x", -2.05, 0.3)
			if head:
				tw.tween_property(head, "rotation:z", 0.15, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(1.2)
		_:
			tw.tween_interval(0.1)
	await tw.finished
	lock -= 1
	if govde:
		emote_govde -= 1


## Hareket sırasında elde küçük bir eşya: "cup" (bardak), "bite" (lokma), "paper" (kâğıt), "pen" (kalem).
## Eline bir eşya alır ve inceler (Fatih'e gösterilen eşyalar, okunan mektup): kol kalkar, baş eşyaya eğilir,
## eşya elde yavaşça döner; read: mektup gibi yüzünün önünde düz tutulur. release_item() bırakır.
var _held: Node3D
var _held_tw: Tween
## Elde okunan (read): GDeri modelin iki elini kitabın iki kenarına götürür (0.99.138)
var _held_read := false


## Gözler bir süre kapalı kalır (flaş patlarken gözünü kapatan).
func shut_eyes(sec: float) -> void:
	_eyes_shut = sec
	if eyes:
		eyes.scale.y = 0.06


## Gösterilen eşyanın gövdeye göre dikliği (1: dik, 0: ön kolun uzantısı; kolu kullanan tepkide 0'a iner). Kullanılan alet
## (modelde "on_kol" metası: kaşık) hep ön kolun uzantısındadır: dik tutulan uzun kaşık elden aşağı sarkıyordu (10z)
var _held_dik := 1.0
var _held_on_kol := false

func hold_item(model: Node3D, read := false, spin := true) -> void:
	release_item()
	_held_on_kol = model.has_meta("on_kol")
	_held_dik = 0.0 if _held_on_kol else 1.0
	if elbow_r == null or arm_r == null or not owner.is_inside_tree():
		return
	lock += 1
	var n := Node3D.new()
	elbow_r.add_child(n)
	# Okurken kitap göğüs hizasında, yüzden bir karış önde, okuyana doğru eğik (eskiden el yüze kadar kalkıyordu:
	# kısa kollu çocukta kitap yüzün içine giriyordu, Edirne kütüphanesi)
	n.position = Vector3(0, -0.3, 0.16) if read else Vector3(0, -0.3, 0.1)
	if model.get_parent():
		model.get_parent().remove_child(model)
	n.add_child(model)
	model.position = Vector3.ZERO
	model.rotation = Vector3(deg_to_rad(-55), 0, 0) if read else Vector3.ZERO
	_held = n
	_held_read = read
	var tw := owner.create_tween().set_parallel(true)
	# Okurken kol yarıya kalkar, ön kol yatay: kitap göğüs hizasında (kol -1,2'ye kalkınca kitap yine çeneyi örtüyordu)
	# Gösterirken de göğüs hizası (0.99.141 Fable: kol -1,15'te gösterilen kâğıt yüzü kapatıyordu)
	tw.tween_property(arm_r, "rotation", Vector3(-0.8 if read else -0.9, 0, -0.35), 0.35)
	tw.tween_property(elbow_r, "rotation:x", -0.95, 0.35)
	# Okuyan kâğıda bakar: baş yalnız eğilirse eşyadan önceki bakınmanın (±0,45 rad) ya da oyuncuya bakışın yanlığında
	# kalıyordu (elde eşya varken lock > 0, update başı yönetmez). inceleme15 10a_nihat_oku_1on34: baş yana, kameraya dönük
	if head:
		if read:
			tw.tween_property(head, "rotation", Vector3(0.42, 0.0, 0.0), 0.35)
		else:
			tw.tween_property(head, "rotation:x", 0.28, 0.35)
	if not read and spin:
		_held_tw = owner.create_tween().set_loops()
		_held_tw.tween_property(model, "rotation:y", TAU, 4.5).from(0.0)


func release_item() -> void:
	if _held == null:
		return
	if _held_tw and _held_tw.is_valid():
		_held_tw.kill()
	_held_tw = null
	if is_instance_valid(_held):
		_held.queue_free()
	_held = null
	_held_read = false
	lock = maxi(0, lock - 1)


func _hand_prop(kind: String) -> Node3D:
	# Bir el iki şey tutmaz: elde eşya (hold_item) varken hareketin kâğıdı/bardağı açılmaz (0.99.144: 12'de Nihat formu
	# gösterirken konuşma hareketi "offer" ikinci bir kâğıt açıyordu; o kâğıt gizli bebeğin elinde havada duruyordu)
	if kind == "" or elbow_r == null or _held != null:
		return null
	var n := Node3D.new()
	elbow_r.add_child(n)
	n.position = Vector3(0, -0.29, 0.04)
	match kind:
		"cup":
			# İnce belli çay bardağı: tabak, tavşan kanı çay, cam
			Props.cyl(n, 0.05, 0.008, Vector3(0, -0.05, 0), Color("f0ece4"), Vector3.ZERO, 12)
			Props.cyl(n, 0.024, 0.075, Vector3(0, -0.01, 0), Color("a0301a"), Vector3.ZERO, 10, 0.02)
			var glass := Props.cyl(n, 0.028, 0.09, Vector3(0, -0.005, 0), Color(1, 1, 1, 0.3), Vector3.ZERO, 12, 0.022)
			glass.material_override = Props.mat(Color(0.92, 0.96, 1.0, 0.3), 0.0, true, "", false)
		"bite":
			Props.ball(n, 0.025, Vector3.ZERO, Color("d9b98a"), Vector3.ONE, 6)
		"phone":
			Props.box(n, Vector3(0.075, 0.012, 0.15), Vector3(0, -0.02, 0.05), Color("1d1f24"), Vector3(-25, 0, 0))
			var scr := Props.box(n, Vector3(0.065, 0.004, 0.13), Vector3(0, -0.012, 0.05), Color("dff4ff"), Vector3(-25, 0, 0), 2.5)
			scr.material_override = Props.mat(Color("dff4ff"), 2.5, false, "", false)
			var gl := OmniLight3D.new()
			gl.position = Vector3(0, 0.08, 0.1)
			gl.light_color = Color("cfe8ff")
			gl.light_energy = 1.8
			gl.omni_range = 1.4
			n.add_child(gl)
		"paper":
			Props.box(n, Vector3(0.2, 0.004, 0.26), Vector3(0, -0.02, 0.1), Color("efe6cf"))
		"pen":
			Props.cyl(n, 0.006, 0.14, Vector3(0, -0.02, 0.03), Color("2a2a30"), Vector3(70, 0, 0), 5)
	return n


func _tw_elbows(tw: Tween, a: float, t: float) -> void:
	for e in [elbow_l, elbow_r]:
		if e:
			tw.tween_property(e, "rotation:x", a, t)


## İki kemikli kol IK'si: avucu (dirseğin "hand" meta'sı, CharKit.arm) dünyadaki `target` noktasına götürür, dirseği
## `pole` (dünya yönü) tarafına büker. Omuz (arm) ve dirsek (elbow) dönüşlerini yazar; ulaşılamayan hedefe kol düz
## uzanır. Döner: avucun hedefe kalan uzaklığı (m).
static func reach(arm: Node3D, elbow: Node3D, target: Vector3, pole: Vector3) -> float:
	var up_len := -elbow.position.y
	var h: Vector3 = elbow.get_meta("hand", Vector3(0, -up_len - 0.01, 0.01))
	var hl := h.length()
	var sc := arm.global_transform.basis.get_scale().x
	var sh := arm.global_position
	var to := target - sh
	var want := to.length() / maxf(sc, 0.001)
	var d := clampf(want, absf(up_len - hl) + 0.02, up_len + hl - 0.001)
	# Dirsek açısı (kosinüs teoremi; avuç önkol ekseninden biraz önde: psi)
	var c := clampf((up_len * up_len + hl * hl - d * d) / (2.0 * up_len * hl), -1.0, 1.0)
	var th := clampf(acos(c) - atan2(h.z, h.y), -2.6, 0.0)
	# Kolun kendi çerçevesinde avuç ve dirseğin yeri: omuz → avuç yönü (a1), dirseğin o çizgiden sapışı (a2)
	var p := Vector3(0, -up_len, 0) + Basis(Vector3.RIGHT, th) * h
	var a1 := p.normalized()
	var e := Vector3(0, -up_len, 0)
	var a2 := e - a1 * e.dot(a1)
	a2 = a2.normalized() if a2.length() > 0.0001 else Vector3(0, -a1.z, a1.y).normalized()
	# Dünyada: omuz → hedef (b1), dirsek pole tarafına (b2)
	var b1 := to.normalized() if to.length() > 0.0001 else -arm.global_transform.basis.y.normalized()
	var n := pole - b1 * pole.dot(b1)
	if n.length() < 0.0001:
		n = b1.cross(Vector3.RIGHT if absf(b1.x) < 0.9 else Vector3.UP)
	var b2 := n.normalized()
	var r := Basis(b1, b2, b1.cross(b2)) * Basis(a1, a2, a1.cross(a2)).transposed()
	var par := arm.get_parent() as Node3D
	var pb := par.global_transform.basis.orthonormalized() if par else Basis()
	arm.basis = pb.inverse() * r
	elbow.rotation = Vector3(th, 0, 0)
	return absf(want - p.length()) * sc
