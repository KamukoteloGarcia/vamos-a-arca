extends Area2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		print("Player tocou no inimigo")
		body.queue_free()
		
		var level = get_tree().current_scene
		
		if level.has_method("show_game_over_modal"):
			level.show_game_over_modal()
#		
