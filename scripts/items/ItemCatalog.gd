class_name ItemCatalog
extends RefCounted

## Central catalog for all fanciful arcade contraceptive items.

static func create_default_items() -> Dictionary:
	var catalog: Dictionary = {}

	var condom := ItemDefinition.new()
	condom.id = ItemDefinition.ItemType.CONDOM
	condom.display_name = "CAMISINHA"
	condom.short_tag = "CAM"
	condom.accent_color = Color(1.0, 0.44, 0.78, 1.0)
	condom.duration = 6.5
	condom.description = "Barreira protetora temporária contra impactos"
	catalog[ItemDefinition.ItemType.CONDOM] = condom

	var spermicide := ItemDefinition.new()
	spermicide.id = ItemDefinition.ItemType.SPERMICIDE
	spermicide.display_name = "ESPERMICIDA"
	spermicide.short_tag = "ESP"
	spermicide.accent_color = Color(0.46, 0.96, 0.36, 1.0)
	spermicide.duration = 3.2
	spermicide.description = "Dispara nuvem cartunesca que desacelera rivais"
	catalog[ItemDefinition.ItemType.SPERMICIDE] = spermicide

	var pill := ItemDefinition.new()
	pill.id = ItemDefinition.ItemType.PILL
	pill.display_name = "PÍLULA"
	pill.short_tag = "PIL"
	pill.accent_color = Color(1.0, 0.80, 0.22, 1.0)
	pill.duration = 2.8
	pill.description = "Onda de reversão que atrapalha rivais próximos"
	catalog[ItemDefinition.ItemType.PILL] = pill

	var iud := ItemDefinition.new()
	iud.id = ItemDefinition.ItemType.IUD
	iud.display_name = "DIU RARO"
	iud.short_tag = "DIU"
	iud.accent_color = Color(1.0, 0.24, 0.42, 1.0)
	iud.duration = 16.0
	iud.is_rare = true
	iud.description = "Item raro: barreira temporária em T na pista"
	catalog[ItemDefinition.ItemType.IUD] = iud

	return catalog


static func get_random_item_id(rng: RandomNumberGenerator, rank_ratio: float = 0.5) -> int:
	var roll := rng.randf()
	# DIU is a special rare drop (~12% chance!)
	if roll < 0.12:
		return ItemDefinition.ItemType.IUD
	if rank_ratio > 0.65:
		if roll < 0.46:
			return ItemDefinition.ItemType.CONDOM
		elif roll < 0.78:
			return ItemDefinition.ItemType.PILL
		else:
			return ItemDefinition.ItemType.SPERMICIDE
	else:
		if roll < 0.42:
			return ItemDefinition.ItemType.SPERMICIDE
		elif roll < 0.72:
			return ItemDefinition.ItemType.CONDOM
		else:
			return ItemDefinition.ItemType.PILL
