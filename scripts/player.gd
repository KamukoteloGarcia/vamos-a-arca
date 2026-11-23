extends CharacterBody2D
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
const SPEED = 300.0
const JUMP_VELOCITY = -500.0

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("Jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var direction := Input.get_axis("Left","Right")
	
	if direction != 0:
		velocity.x = direction * SPEED
		
		if direction > 0:
			anim.flip_h = false
		else:
			anim.flip_h = true
	else:
		velocity.x = move_toward(velocity.x,0,SPEED)
		anim.play("idle")	 
	move_and_slide()
