extends RefCounted
## Menü ekrandayken TEK seferde derlenen betikler (veri/hazirlik.gd). Hud bütün oyunu çeker; ötekiler kimsenin adıyla anmadığı, menüde
## ya da ilk bölümde istendiği anda yüklenenler: ayrı ayrı derlenince her biri bütün kümeyi yeniden okutup 1-3 sn sürüyor.

const KUME := [
	preload("res://scripts/ui/hud.gd"),
	preload("res://scripts/ui/tolga_quips.gd"),
	preload("res://scripts/ui/tutanak.gd"),
	preload("res://scripts/npc/temas_golge.gd"),
	preload("res://scripts/npc/onden_liste.gd"),
	preload("res://scripts/ses/kisi_adim.gd"),
	preload("res://scripts/acikdunya/yol.gd"),
	preload("res://scripts/acikdunya/yol_oda.gd"),
]
