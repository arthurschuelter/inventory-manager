extends Area2D
class_name ItemPickup
## World pickup that references an [InvItemData] resource.

## Item definition collected when the player picks this pickup up.
@export var data: InvItemData
## Number of units collected when the player picks this pickup up.
@export var quantity: int = 1

@onready var sprite: Sprite2D = $Sprite2D


## Configures this pickup to represent [param item_data] and [param item_quantity].
## Updates the sprite to display the item's icon.
func setup(item_data: InvItemData, item_quantity: int = 1) -> void:
	data = item_data
	quantity = maxi(1, item_quantity)
	if sprite != null and data != null and data.icon != null:
		sprite.texture = data.icon
		sprite.hframes = 1
		sprite.frame = 0


func _on_body_exited(player: Player) -> void:
	player.set_item(null)


func _on_body_entered(player: Player) -> void:
	player.set_item(self)
