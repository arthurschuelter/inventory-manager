extends Area2D
class_name ItemPickup
## World pickup that references an [InvItemData] resource.

@export var data: InvItemData


func _on_body_exited(player: Player) -> void:
	player.set_item(null)


func _on_body_entered(player: Player) -> void:
	player.set_item(self)
