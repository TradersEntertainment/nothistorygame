extends RefCounted
## Fareyi oyuna kilitleme tek yerden. Deneme koşularında (komut satırında "--" sonrası bağımsız değişken var: --chapter,
## --out, --autotest…) fare KİLİTLENMEZ: ekran dışındaki deneme penceresi sahibinin faresini pencere boyunda bir
## dikdörtgene hapsediyordu. Oyuncu oynarken her şey eskisi gibi. "--fare" yazılırsa denemede de kilitler.

static func deneme() -> bool:
	var a := OS.get_cmdline_user_args()
	return a.size() > 0 and not a.has("--fare")


static func kilitle() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if deneme() else Input.MOUSE_MODE_CAPTURED


## Deneme penceresi klavye odağını da almasın (sahibi başka pencerede yazarken)
static func odaksiz() -> void:
	if deneme() and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
