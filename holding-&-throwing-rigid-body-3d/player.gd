extends CharacterBody3D

@onready var head: Node3D = $Head
@onready var grabbedanchor: Marker3D = $Head/SpringArm3D/grabbedanchor
@onready var object_grabbed_shape: ShapeCast3D = $Head/ObjectGrabbedShape
@onready var tercerapersona: Camera3D = $tercerapersona
@onready var first_person: Camera3D = $Head/Camera3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
var MOUSE_SENS: float = 0.005
var grabbed_object  : RigidBody3D =  null
var is_camera = false

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
	move_player(delta)

func move_player(delta):
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	move_and_slide()
	if grabbed_object:
		grabbed_object.global_position = grabbedanchor.global_position
	if Input.is_action_just_pressed("change_camera") and !is_camera:
		tercerapersona.current  = true
		first_person.current = false
		is_camera = true
	elif Input.is_action_just_pressed("change_camera") and is_camera:
		tercerapersona.current  = false
		first_person.current = true
		is_camera = false
	


func _input(event: InputEvent):
	if event is InputEventMouseMotion:
		var y_rot : float  = -event.relative.x * MOUSE_SENS
		rotate_y(y_rot)
		var x_tilt : float  = -event.relative.y * MOUSE_SENS
		head.rotate_x(x_tilt) 
	elif event is InputEventMouseButton:
		if Input.is_action_just_pressed("interact"):
			if grabbed_object:
				grabbed_object = null
			elif object_grabbed_shape.is_colliding():
				var collided = object_grabbed_shape.get_collision_result()[0]["collider"]
				print(collided)
				if collided is ridgiBox:
					if !grabbed_object:
						try_grabbing(collided)
		elif Input.is_action_just_pressed("interact2"):
			if grabbed_object:
				throw_object()
	

func try_grabbing(collided:RigidBody3D):
	grabbed_object = collided


func throw_object():
	grabbed_object.apply_impulse(Vector3(0.0,5.0,0.0))
	grabbed_object = null
	
