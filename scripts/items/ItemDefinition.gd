class_name ItemDefinition
extends Resource

## Modular fanciful contraceptive item definition (strictly arcade gameplay).

enum ItemType {
	NONE,
	CONDOM,      ## Camisinha: temporary protective bubble shield
	SPERMICIDE,  ## Espermicida: cartoon cloud projectile that slows rivals
	PILL,        ## Pílula do Dia Seguinte: expanding reversal shockwave slowing nearby rivals
	IUD,         ## DIU (special rare): temporary T-shaped barrier trap on the track
}

@export var id: ItemType = ItemType.NONE
@export var display_name: String = ""
@export var short_tag: String = ""
@export var accent_color: Color = Color(1.0, 0.42, 0.72, 1.0)
@export var duration: float = 0.0
@export var is_rare: bool = false
@export var description: String = ""
