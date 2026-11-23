extends Area2D




func _on_body_entered(body: Node2D) -> void:
	
	if "Player" in body.name:
		#Game.animals += 1
		#print("Animais", Game.animals, "/", Game.total)
		queue_free() #apagar da tela.
