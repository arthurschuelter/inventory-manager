extends Area2D
class_name ItemPickup
## World pickup that references an [InvItemData] resource.

## Item definition collected when the player picks this pickup up.
@export var data: InvItemData


func _on_body_exited(player: Player) -> void:
	player.set_item(null)


func _on_body_entered(player: Player) -> void:
	player.set_item(self)
