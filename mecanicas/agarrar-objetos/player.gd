extends CharacterBody3D

#====================== EXPORT VARIABLES ===========================
@export var speed = 5.0
@export var jump_velocity = 4.5
@export var camera_vertical_limit : float = 90.0
@export var camera_smoothness : float = 0.15
@onready var grab_marker: Marker3D = $Pivot/Marker3D

@onready var ray_cast_3d: RayCast3D = $Pivot/Camera3D/RayCast3D

var mouse_sens = 0.25
#====================== NODES ===========================
@onready var pivot: Node3D = $Pivot
@onready var camera: Camera3D = $Pivot/Camera3D

#====================== NODES ===========================
var current_speed: float
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_x_rotation: float = 0.0
var target_y_rotation: float = 0.0
var current_y_rotation: float = 0.0
var look_delta: Vector2 = Vector2.ZERO

#====================== Agarre ===========================
@export var fuerza_agarre: float = 15.0
var objetos_agarrado: RigidBody3D = null
var grupo_agarrable:String = "agarrable"

func _ready() -> void:
	
	camera.current = true
	current_speed = speed
	current_y_rotation = rotation.y
	target_y_rotation = rotation.y
	



func _physics_process(delta: float) -> void:
	if look_delta != Vector2.ZERO :
		target_y_rotation -= look_delta.x
		camera_x_rotation -= look_delta.y
		camera_x_rotation = clamp(camera_x_rotation, deg_to_rad(-camera_vertical_limit),deg_to_rad(camera_vertical_limit))
		look_delta = Vector2.ZERO
	current_y_rotation = lerp(current_y_rotation,target_y_rotation,camera_smoothness)
	rotation.y = current_y_rotation
	pivot.rotation.x = lerp(pivot.rotation.x,camera_x_rotation,camera_smoothness)
	
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	if Input.is_action_just_pressed("agarre"):
		if objetos_agarrado:
			soltar_objeto()
		else:
			intentar_agarrar_objeto()
	
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity
	
	var input_dir: Vector2 = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var direction:Vector3 = (transform.basis * Vector3(input_dir.x,0,input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x,0,current_speed)
		velocity.z = move_toward(velocity.z,0,current_speed)
		
	move_and_slide()
	procesar_agarre()
	
	

func procesar_agarre():
	if objetos_agarrado:
		
		var target_pos = grab_marker.global_position
		var current_pos = objetos_agarrado.global_position
		var direccion = target_pos - current_pos
		objetos_agarrado.linear_velocity = direccion * fuerza_agarre
		objetos_agarrado.angular_velocity *= 0.9
	else:
		if ray_cast_3d.is_colliding():
			var colision = ray_cast_3d.get_collider()
			if colision is RigidBody3D and colision.is_in_group(grupo_agarrable):
				print("if de colision is RigidBody3D and colision.is_in_group(grupo_agarrable)  ")
	


func intentar_agarrar_objeto():
	if ray_cast_3d.is_colliding():
		var colision = ray_cast_3d.get_collider()
		if colision is RigidBody3D and colision.is_in_group(grupo_agarrable):
			objetos_agarrado = colision
			objetos_agarrado.gravity_scale = 0.0
			add_collision_exception_with(objetos_agarrado)


func soltar_objeto():
	if objetos_agarrado:
		remove_collision_exception_with(objetos_agarrado)
		objetos_agarrado.gravity_scale = 1.0
		objetos_agarrado = null
	
func _input(event: InputEvent) -> void:
	# Crea can_rotate e inicializa su valor con true.
	var can_rotate := true
	# Comprueba event is InputEventMouseMotion and can_rotate; ejecuta el bloque indentado solo cuando la condicion sea verdadera.
	if event is InputEventMouseMotion and can_rotate:
		# Llama al metodo rotate_camera para realizar esta accion en este punto.
		rotate_camera(event)

func rotate_camera(event: InputEventMouseMotion) -> void:
	# Llama al metodo rotate_y para realizar esta accion en este punto.
	rotate_y(deg_to_rad(-event.relative.x * mouse_sens))
	# Llama al metodo camera_3d.rotate_x para realizar esta accion en este punto.
	camera.rotate_x(deg_to_rad(-event.relative.y * mouse_sens))
	# Guarda en camera_3d.rotation.x el resultado de clamp(camera_3d.rotation.x, deg_to_rad(-89), deg_to_rad(89)).
	camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-89), deg_to_rad(89))
