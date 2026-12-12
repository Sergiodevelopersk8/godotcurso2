extends CharacterBody3D
class_name Player


#--------- ONREADY CABEZA -------------
@onready var head: Node3D = $head
@onready var camera_3d: Camera3D = $head/Camera3D
@onready var grab_cast: ShapeCast3D = $head/ShapeCast3D
@onready var spring_arm_3d: SpringArm3D = $head/SpringArm3D

#--------- ONREADY State Machine -------------
@onready var state_machine: StateMachine = $StateMachine

#--------- ONREADYS  -------------

# Obtiene la referencia origCamPos cuando el nodo ya esta listo.
@onready var origCamPos : Vector3 = camera_3d.position
# Obtiene la referencia footstep_sound cuando el nodo ya esta listo.
@onready var footstep_sound: AudioStreamPlayer = $FootstepSound
# Obtiene la referencia ray_cast_interactuar cuando el nodo ya esta listo.
@onready var ray_cast_interactuar: Interactor3D = $head/Camera3D/RayCastInteractuar


# Expone fp_camera en el Inspector para configurarlo desde la escena.
@export var fp_camera: Camera3D
# Expone debug_camera en el Inspector para configurarlo desde la escena.
@export var debug_camera: Camera3D

@onready var hand: Marker3D = $head/SpringArm3D/Hand





#--------- variables camara   -------------

# sirve para habilitar si se mueve la camara o no
var move_and_rotate_player := true

#sensibilidad del mouse 
var mouse_sens = 0.25

# friccion del player
var friction := 20

# crea direction e inicializa su valor con el vector 3
var direction := Vector3()

# Qué tan firme/rápido sigue la caja al marcador 'hand'.
@export var grab_follow_speed := 10.0

# Velocidad máxima permitida para evitar tirones o rebotes bruscos.
@export var max_grab_speed := 14.0



#--------- VARIABLES DE VELOCIDADES, GRAVEDAD Y MOVIMIENTO_DE_CAMARA  -------------
# velocidad normal de caminata 
@export var speed := 10.455

# velocidad de correr 
@export var run_speed := 11.8

# aceleracion 
var accel := 6.5

var grabbed_object: RigidBody3D = null
#--------- VARIABLES DE VELOCIDADES, GRAVEDAD Y MOVIMIENTO_DE_CAMARA -----------
var jump_Force = 20
# Crea ACCEL_AIR e inicializa su valor con 5.
var ACCEL_AIR = 5
# Define gravity con el valor fijo 50.
const gravity = 50
# Crea joystick_deadzone e inicializa su valor con 0.2.
var joystick_deadzone = 0.2 #saber si el jostic se mueve 
# Crea controller_sensitivity e inicializa su valor con .05.
var controller_sensitivity = .05 #sensibilidad del control
# Crea cam_Bob_Speed e inicializa su valor con 5.
var cam_Bob_Speed := 5 #que tan rapido se mueve la camara
# Crea cam_Bob_Up_Down e inicializa su valor con 1.
var cam_Bob_Up_Down := 0.08 #cuanto se mueve de arriba y abajo
# Crea _delta e inicializa su valor con 0.
var _delta : float = 0
# Crea distance_foot_step e inicializa su valor con 0.0.
var distance_foot_step = 0.0
# Crea play_foot_step e inicializa su valor con 1.
var play_foot_step := 1

var held_object: Node = null

var change_camera:= false






#--------- SEÑALES -----------
signal interactable_focused(description: String)




#--------- FUNCIONES DEL SISTEMA -----------


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _process(delta: float) -> void:
	# La rotación de cámara por joystick y el cursor siguen en _process.
	rotate_camera_joystick(delta)
	see_mouse()
	vista_camara()


func _physics_process(delta: float) -> void:
	# Si hay un objeto agarrado, se guía en el ciclo de física (paso fijo).
	_update_grabbed_object(delta)



# Lee eventos del teclado y del rat?n para responder a acciones del jugador.
func _input(event: InputEvent) -> void:
	# Crea can_rotate e inicializa su valor con true.
	var can_rotate := true
	# Comprueba state_machine and state_machine.current_state; ejecuta el bloque indentado solo cuando la condicion sea verdadera.
	if state_machine and state_machine.current_state:
		# Guarda en can_rotate el resultado de state_machine.current_state.can_rotate_camera.
		can_rotate = state_machine.current_state.can_rotate_camera

	# Comprueba event is InputEventMouseMotion and can_rotate; ejecuta el bloque indentado solo cuando la condicion sea verdadera.
	if event is InputEventMouseMotion and can_rotate:
		# Llama al metodo rotate_camera para realizar esta accion en este punto.
		rotate_camera(event)
	if Input.is_action_just_pressed("interact"):
		# Si ya se está sosteniendo un objeto...
		if grabbed_object:
			# ...lo suelta limpiando la referencia.
			release_object()
		# Si no se sostiene ningún objeto...
		else:
			# ...intenta detectar y agarrar un objeto válido desde el ShapeCast3D.
			_try_grab_from_cast()

	# Comprueba Input.is_action_just_pressed("tree_person"); ejecuta el bloque indentado solo cuando la condicion sea verdadera.
	# Comprueba Input.is_action_just_pressed("first_person"); ejecuta el bloque indentado solo cuando la condicion sea verdadera.


# Lee la entrada del jugador y calcula la direcci?n del movimiento.
func process_input(delta: float) -> Vector3:
	
	
	
	# Guarda en direction el resultado de Vector3.ZERO.
	direction = Vector3.ZERO
	# Si el estado actual no permite moverse, no leemos input
	if state_machine and state_machine.current_state and not state_machine.current_state.can_move:
		# Termina el metodo y devuelve direction a quien lo llamo.
		return direction


	# Crea h_rot e inicializa su valor con global_transform.basis.get_euler().y.
	var h_rot = global_transform.basis.get_euler().y
	# Crea forward_input e inicializa su valor con Input.get_action_strength("down") - Input.get_action_strength("up").
	var forward_input = Input.get_action_strength("down") - Input.get_action_strength("up")
	# Crea side_input e inicializa su valor con Input.get_action_strength("right") - Input.get_action_strength("left").
	var side_input = Input.get_action_strength("right") - Input.get_action_strength("left")

	# Guarda en direction el resultado de Vector3(side_input, 0, forward_input).rotated(Vector3.UP, h_rot).normalized().
	direction = Vector3(side_input, 0, forward_input).rotated(Vector3.UP, h_rot).normalized()
	
	# Le pasamos 'self' (el jugador) y 'delta' (el delta frame real) al Manager
	ManagerCamreaBob.camera_bob(self, delta)
	# Termina el metodo y devuelve direction a quien lo llamo.
	return direction

#--------- FUNCIONES PROPIAS -----------


func vista_camara():
	if  Input.is_action_just_pressed("toggle_camera") and !change_camera  :
		fp_camera.current = true
		debug_camera.current = false
		change_camera = true
	if  Input.is_action_just_pressed("toggle_camera") and change_camera  :
		fp_camera.current = false
		debug_camera.current = true
		change_camera = false

# Rota la camara siguiendo el movimiento del rat?n.
func rotate_camera(event: InputEventMouseMotion) -> void:
	# Llama al metodo rotate_y para realizar esta accion en este punto.
	rotate_y(deg_to_rad(-event.relative.x * mouse_sens))
	# Llama al metodo camera_3d.rotate_x para realizar esta accion en este punto.
	head.rotate_x(deg_to_rad(-event.relative.y * mouse_sens))
	# Guarda en camera_3d.rotation.x el resultado de clamp(camera_3d.rotation.x, deg_to_rad(-89), deg_to_rad(89)).
	head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))


# Fragmento para rotate_camera_joystick en Player.gd
# Rota la c?mara usando el stick del mando o del gamepad.
func rotate_camera_joystick(delta: float) -> void:
	# Crea joystick_vector e inicializa su valor con Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down", joystick_deadzone).
	var joystick_vector := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down", joystick_deadzone)
	
	# Ponemos el print AQUÍ ARRIBA antes de cualquier 'if' o 'return'
	if joystick_vector != Vector2.ZERO:
		# Llama al metodo print para realizar esta accion en este punto.
		print("Vector Joystick detectado: ", joystick_vector)

	# Verificación del estado
	if state_machine and state_machine.current_state:
		# Comprueba not state_machine.current_state.can_rotate_camera; ejecuta el bloque indentado solo cuando la condicion sea verdadera.
		if not state_machine.current_state.can_rotate_camera:
			# Termina el metodo sin devolver un valor.
			return

	# Comprueba joystick_vector != Vector2.ZERO; ejecuta el bloque indentado solo cuando la condicion sea verdadera.
	if joystick_vector != Vector2.ZERO:
		# Llama al metodo rotate_y para realizar esta accion en este punto.
		rotate_y(-joystick_vector.x * controller_sensitivity * delta * 60.0)
		# Llama al metodo camera_3d.rotate_x para realizar esta accion en este punto.
		camera_3d.rotate_x(-joystick_vector.y * controller_sensitivity * delta * 60.0)
		# Guarda en camera_3d.rotation.x el resultado de clamp(camera_3d.rotation.x, deg_to_rad(-89), deg_to_rad(89)).
		camera_3d.rotation.x = clamp(camera_3d.rotation.x, deg_to_rad(-89), deg_to_rad(89))

# Muestra u oculta el cursor del rat?n seg?n la acci?n solicitada.
func see_mouse():
	# Comprueba Input.is_action_just_pressed("see_mouse_click"); ejecuta el bloque indentado solo cuando la condicion sea verdadera.
	if Input.is_action_just_pressed("see_mouse_click"):
		# Llama al metodo print para realizar esta accion en este punto.
		print("veo el mouse")
		# Llama al metodo Input.set_mouse_mode para realizar esta accion en este punto.
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)





func _try_grab_from_cast() -> void:
	# Si el ShapeCast3D no está colisionando con nada, termina la función.
	if not grab_cast.is_colliding():
		return

	# Obtiene el primer resultado de colisión y extrae el nodo colisionador ("collider").
	var collider = grab_cast.get_collision_result()[0]["collider"]
	# Verifica si el colisionador pertenece a la clase personalizada 'ridgiBox'.
	if collider is ridgiBox:
		# Si ya teníamos uno agarrado, limpiamos su excepción primero.
		if grabbed_object:
			release_object()

		grabbed_object = collider
		# Evita que la caja sostenida empuje al jugador al colisionar con su cuerpo.
		grabbed_object.add_collision_exception_with(self)


# Función pública para soltar el objeto actual estableciendo la referencia en 'null'.
func release_object() -> void:
	# Si había un objeto agarrado, restauramos la colisión normal con el jugador.
	if grabbed_object and is_instance_valid(grabbed_object):
		grabbed_object.remove_collision_exception_with(self)

	# Limpia la referencia del objeto sostenido para detener el seguimiento físico.
	grabbed_object = null



# Función auxiliar privada que guía físicamente el objeto agarrado hacia 'grabbed_anchor'.
# Función auxiliar privada que guía físicamente el objeto agarrado hacia 'grabbed_anchor'.
# Función auxiliar privada que guía físicamente el objeto agarrado hacia 'hand'.
func _update_grabbed_object(delta: float) -> void:
	# Si no hay ningún objeto agarrado o ya no es válido, sale temprano.
	if not grabbed_object or not is_instance_valid(grabbed_object):
		grabbed_object = null
		return

	# Evita división entre cero si delta fuera 0 en algún frame raro.
	if delta <= 0.0:
		return

	# Calcula el vector desde la posición actual del objeto hasta la posición global del ancla.
	var to_anchor := hand.global_position - grabbed_object.global_position
	# Asigna velocidad lineal para llevar el RigidBody3D hacia 'hand' en el paso físico.
	grabbed_object.linear_velocity = to_anchor / delta
	# Atenúa la velocidad angular al 10% en cada paso para evitar giros sin control.
	grabbed_object.angular_velocity *= 0.1
