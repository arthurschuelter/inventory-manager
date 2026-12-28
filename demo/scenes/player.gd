extends CharacterBody2D
class_name Player
## Demo player that moves, animates, collects pickups into its inventory, and
## wraps around the edges of the 320x180 playfield.

## Animated sprite used for directional movement and idle animations.
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

## Movement speed in pixels per second.
const SPEED = 64.0
## Inventory owned by the player, bound to the demo pause menu UI.
var inventory_manager: InventoryManager = InventoryManager.new()
## Last non-zero movement direction used to choose the idle animation.
var last_input = Vector2.DOWN
## Pickup currently overlapping the player, or null when none is in range.
var item: ItemPickup = null


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)

	if Input.is_action_just_pressed("space"):
		pickup()

	handle_movement(direction.normalized())
	handle_animation(direction)


## Applies horizontal input velocity in [param direction] using [constant SPEED]
## and wraps the player across the playfield edges.
func handle_movement(direction: Vector2) -> void:
	velocity.x = direction.x * SPEED
	velocity.y = direction.y * SPEED
	move_and_slide()

	position.x = fmod(position.x, 320)
	if position.x < 0:
		position.x += 320

	position.y = fmod(position.y, 180)
	if position.y < 0:
		position.y += 180


## Plays the walking or idle animation matching [param direction].
func handle_animation(direction: Vector2) -> void:
	match direction:
		Vector2(1, 0):
			sprite.play("walk_right")
			last_input = Vector2(1, 0)
		Vector2(-1, 0):
			sprite.play("walk_left")
			last_input = Vector2(-1, 0)
		Vector2(0, -1), Vector2(1, -1), Vector2(-1, -1):
			sprite.play("walk_up")
			last_input = Vector2(0, -1)
		Vector2(0, 1), Vector2(1, 1), Vector2(-1, 1):
			sprite.play("walk_down")
			last_input = Vector2(0, 1)
		Vector2(0, 0):
			match last_input:
				Vector2.UP:
					sprite.play("idle_up")
				Vector2.DOWN:
					sprite.play("idle_down")
				Vector2.RIGHT:
					sprite.play("idle_right")
				Vector2.LEFT:
					sprite.play("idle_left")


## Adds the overlapping pickup's item to the player's inventory, if any.
func pickup() -> void:
	if item == null:
		return
	# Pickups stay in the world for now so the same item can be collected
	# repeatedly (useful for testing stacking and capacity).
	inventory_manager.add_item(item.data, item.quantity)


## Records [param _item] as the pickup currently overlapping the player.
func set_item(_item: ItemPickup) -> void:
	item = _item
