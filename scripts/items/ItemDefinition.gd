class_name ItemDefinition
extends Resource

## Modular contraceptive power-up definition.
## Add new items easily by registering another entry in ItemCatalog.

enum ItemType {
	NONE,
	PILL,        ## Pílula: turbo burst + contact knockback aura
	IUD,         ## DIU: deployable T-shaped barrier trap on the track
	CONDOM,      ## Camisinha: elastic bubble shield that bounces rivals and absorbs 1 hit
	CUSTOM_SLOT  ## Placeholder type for future items added by the developer
}

@export var id: ItemType = ItemType.NONE
@export var display_name: String = ""
@export var short_tag: String = ""
@export var accent_color: Color = Color(0.75, 0.36, 1.0, 1.0)
@export var duration: float = 0.0
@export var description: String = ""
