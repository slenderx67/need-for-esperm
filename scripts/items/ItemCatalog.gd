class_name ItemCatalog
extends RefCounted

## Central registry for Mario Kart-style contraceptive items.
## To add a new item later: add an enum value in ItemDefinition.ItemType,
## register its metadata here, add a procedural icon branch in ProceduralHUD.gd,
## and handle activation in Racer2D.gd / RaceManager.gd.

static func create_default_items() -> Dictionary:
	var catalog: Dictionary = {}

	var pill := ItemDefinition.new()
	pill.id = ItemDefinition.ItemType.PILL
	pill.display_name = "PÍLULA"
	pill.short_tag = "PIL"
	pill.accent_color = Color(0.74, 0.34, 1.0, 1.0)
	pill.duration = 2.6
	pill.description = "Impulso turbo + onda de empurrão lateral"
	catalog[ItemDefinition.ItemType.PILL] = pill

	var iud := ItemDefinition.new()
	iud.id = ItemDefinition.ItemType.IUD
	iud.display_name = "DIU"
	iud.short_tag = "DIU"
	iud.accent_color = Color(0.68, 0.28, 0.96, 1.0)
	iud.duration = 0.0
	iud.description = "Solta barreira em T que faz rivais derrapar"
	catalog[ItemDefinition.ItemType.IUD] = iud

	var condom := ItemDefinition.new()
	condom.id = ItemDefinition.ItemType.CONDOM
	condom.display_name = "CAMISINHA"
	condom.short_tag = "CAM"
	condom.accent_color = Color(0.84, 0.42, 1.0, 1.0)
	condom.duration = 8.0
	condom.description = "Bolha protetora que rebate rivais e bloqueia 1 golpe"
	catalog[ItemDefinition.ItemType.CONDOM] = condom

	return catalog


static func get_random_item_id(rng: RandomNumberGenerator, rank_ratio: float = 0.5) -> int:
	# Slightly favors speed/shield items when trailing behind (Mario Kart rubber-banding)
	var roll := rng.randf()
	if rank_ratio > 0.65:
		if roll < 0.48:
			return ItemDefinition.ItemType.PILL
		elif roll < 0.80:
			return ItemDefinition.ItemType.CONDOM
		else:
			return ItemDefinition.ItemType.IUD
	elif rank_ratio < 0.35:
		if roll < 0.48:
			return ItemDefinition.ItemType.IUD
		elif roll < 0.80:
			return ItemDefinition.ItemType.CONDOM
		else:
			return ItemDefinition.ItemType.PILL
	else:
		if roll < 0.34:
			return ItemDefinition.ItemType.PILL
		elif roll < 0.67:
			return ItemDefinition.ItemType.IUD
		else:
			return ItemDefinition.ItemType.CONDOM
