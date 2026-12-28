extends RefCounted
## MODELİN KENDİ SATIRLARI (ortak parça): model adıyla okunan ölçü tablolarında o modelin satırının özeti. Bu tablolar her yeni modelde büyür;
## tablonun tamamı önbellek anahtarına girince bir model eklenince bütün modellerin ağı baştan kuruluyordu. Anahtara iz(ad) girer, tablolar
## kod imzasının dışında tutulur (arac/kod_imza.py ANAHTARDA). Model adıyla okunan yeni bir tablo eklenince iki yere birden yazılır.

const Yuz := preload("res://scripts/npc/g_deri_yuz_veri.gd")
const Durus := preload("res://scripts/npc/g_deri_durus_veri.gd")
const Kapak := preload("res://scripts/npc/goz_kapak_veri.gd")
const Bak := preload("res://scripts/npc/goz_bak_veri.gd")
const Yama := preload("res://scripts/npc/g_deri_yuz_yama_veri.gd")

static var _iz := {}


static func iz(ad: String) -> String:
	if not _iz.has(ad):
		_iz[ad] = str([Yuz.M.get(ad), Durus.M.get(ad), Kapak.M.get(ad), Bak.M.get(ad), Yama.ACI.get(ad), Yama.CENE_M.get(ad), Yama.IC_M.get(ad),
			Yama.ARALIK.get(ad, Yama.ARALIK["hikmet"])]).md5_text()
	return _iz[ad]
