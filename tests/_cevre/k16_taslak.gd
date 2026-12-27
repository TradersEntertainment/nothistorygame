extends RefCounted
## 1815 uğrağının sözleri çeviri dosyasına girene dek denemede ve filmde kullanılan yedek: yazılar ses/gec/k16.json ile k16_ui.json'dan,
## sesler ses/taslak'tan yüklenir. Çeviride olan anahtara dokunmaz. Oyunda kullanılmaz.   preload("…/k16_taslak.gd").yukle()
const SOZ := "C:/oyun/ses/gec/k16.json"
const UI := "res://tests/_cevre/k16_ui.json"
const SES := "C:/oyun/ses/taslak/"
static var _tut: Array = []


static func yukle() -> int:
	var c := Translation.new()
	c.locale = "tr"
	var n := 0
	var m := {}
	for g: Array in JSON.parse_string(FileAccess.get_file_as_string(SOZ)):
		for q: Array in g:
			m[q[0]] = q[3]
	m.merge(JSON.parse_string(FileAccess.get_file_as_string(UI)))
	for k: String in m:
		if String(TranslationServer.translate(k)) == k:
			c.add_message(k, m[k])
			n += 1
		var yol := "res://assets/audio/voice/tr/%s.mp3" % k
		if FileAccess.file_exists(SES + k + ".mp3") and not ResourceLoader.exists(yol):
			var a := AudioStreamMP3.load_from_file(SES + k + ".mp3")
			if a:
				a.take_over_path(yol)
				_tut.append(a)
	TranslationServer.add_translation(c)
	print("K16 TASLAK yazi=%d ses=%d" % [n, _tut.size()])
	return n
