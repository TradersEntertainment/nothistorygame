extends RefCounted
## Fareyi oyuna kilitleme tek yerden. Deneme koşularında (komut satırında "--" sonrası bağımsız değişken var: --chapter,
## --out, --autotest…) fare KİLİTLENMEZ: ekran dışındaki deneme penceresi sahibinin faresini pencere boyunda bir
## dikdörtgene hapsediyordu. Oyuncu oynarken her şey eskisi gibi. "--fare" yazılırsa denemede de kilitler.
## Paketlenmiş oyunu yalnız "--chapter=…" ile açan OYUNCUDUR, deneme değil: açık dünya kısayolunda pencere odak almıyor,
## tıklanamıyordu (sahibi, 26 Aralık). Paketi sınarken "--deneme" yazılır (ara_dene.sh).

static func deneme() -> bool:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a.has("--fare"):
		return false
	if OS.has_feature("template"):
		for s in a:
			if not s.begins_with("--chapter="):
				return true
		return false
	return true


static func kilitle() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if deneme() else Input.MOUSE_MODE_CAPTURED


## Deneme penceresi klavye odağını da almasın (sahibi başka pencerede yazarken)
static func odaksiz() -> void:
	if deneme() and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
