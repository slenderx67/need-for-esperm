class_name ItemCatalog
extends RefCounted

## Central catalog for all fanciful arcade items (NEED FOR SPERM v0.2).
## Strictly stylized videogame power-ups — no medical advice.

static func create_default_items() -> Dictionary:
	var catalog: Dictionary = {}

	var condom := ItemDefinition.new()
	condom.id = ItemDefinition.ItemType.CONDOM
	condom.display_name = "CAMISINHA NEON"
	condom.short_tag = "NEON"
	condom.accent_color = Color(0.46, 0.88, 0.48, 1.0)
	condom.duration = 7.0
	condom.description = "Proteção temporária verde contra impactos"
	catalog[ItemDefinition.ItemType.CONDOM] = condom

	var spermicide := ItemDefinition.new()
	spermicide.id = ItemDefinition.ItemType.SPERMICIDE
	spermicide.display_name = "ESPERMICIDA"
	spermicide.short_tag = "ESP"
	spermicide.accent_color = Color(0.56, 0.80, 0.96, 1.0)
	spermicide.duration = 3.2
	spermicide.description = "Nuvem azulada cartunesca que desacelera rivais"
	catalog[ItemDefinition.ItemType.SPERMICIDE] = spermicide

	var pill := ItemDefinition.new()
	pill.id = ItemDefinition.ItemType.PILL
	pill.display_name = "PÍLULA"
	pill.short_tag = "PIL"
	pill.accent_color = Color(0.94, 0.62, 0.78, 1.0)
	pill.duration = 2.8
	pill.description = "Onda rosa e branca que atrapalha rivais próximos"
	catalog[ItemDefinition.ItemType.PILL] = pill

	var iud := ItemDefinition.new()
	iud.id = ItemDefinition.ItemType.IUD
	iud.display_name = "DIU RARO"
	iud.short_tag = "DIU"
	iud.accent_color = Color(0.86, 0.58, 0.36, 1.0)
	iud.duration = 18.0
	iud.is_rare = true
	iud.description = "Item raro metálico com cobre: barreira em T na pista"
	catalog[ItemDefinition.ItemType.IUD] = iud

	return catalog


static func get_random_item_id(rng: RandomNumberGenerator, rank_ratio: float = 0.5) -> int:
	var roll := rng.randf()
	# DIU is a special rare drop (~12% chance)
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
