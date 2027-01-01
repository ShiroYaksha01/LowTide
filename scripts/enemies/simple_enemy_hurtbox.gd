extends Area2D
## Hurtbox adapter for SimpleEnemy: integrates with player slashes, Lantern Flare, and oil rewards.

const FLARE_WOUNDS := 2


func take_slash(attacker: Node2D) -> void:
	var enemy := get_parent()
	if enemy == null or not enemy.has_method(&"take_damage"):
		return
	if bool(enemy.call(&"take_damage", 1, attacker.global_position)):
		Health.add_oil()


func take_flare(flare: Node2D) -> void:
	var enemy := get_parent()
	if enemy == null or not enemy.has_method(&"take_damage"):
		return
	enemy.call(&"take_damage", FLARE_WOUNDS, flare.global_position)
