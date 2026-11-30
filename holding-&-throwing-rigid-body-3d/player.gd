extends CharacterBody3D
# Script de control para el jugador en 3D: movimiento, cámara, agarre de RigidBody3D y lanzamiento.

# --- Referencias a nodos hijos ---
# @onready espera a que el árbol de nodos esté listo antes de asignar las referencias.

# Pivote de mirada vertical (rota en X para mirar arriba y abajo sin girar todo el cuerpo).
@onready var head: Node3D = $Head

# Punto objetivo donde se dirige el objeto agarrado.
# Está colgado de un SpringArm3D para que el punto de agarre se acerque si hay una pared enfrente.
@onready var grabbedanchor: Marker3D = $Head/SpringArm3D/grabbedanchor

# Detector volumétrico frente a la vista para encontrar objetos agarrables cerca de la mira.
@onready var object_grabbed_shape: ShapeCast3D = $Head/ObjectGrabbedShape

# Cámaras alternativas para cambiar entre vista en tercera y primera persona.
@onready var tercerapersona: Camera3D = $tercerapersona
@onready var first_person: Camera3D = $Head/Camera3D

# --- Constantes y variables de estado ---

# Velocidad de desplazamiento horizontal en unidades/metros por segundo.
const SPEED = 5.0

# Impulso vertical inicial al saltar.
const JUMP_VELOCITY = 4.5

# Sensibilidad del ratón para convertir píxeles de movimiento en rotación (radianes).
var MOUSE_SENS: float = 0.005

# Referencia al RigidBody3D que se está sosteniendo actualmente (null si no hay ninguno).
var grabbed_object : RigidBody3D = null

# Controla qué cámara está activa: false = primera persona, true = tercera persona.
var is_camera = false


func _ready() -> void:
	# Captura y oculta el cursor en el centro de la pantalla al iniciar la escena.
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	# Ejecuta la lógica física en cada paso fijo del motor (delta = tiempo del paso físico).
	move_player(delta)


func move_player(delta):
	# 1. Gravedad: si el personaje no está en el suelo, acumula aceleración gravitatoria.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 2. Salto: aplica impulso hacia arriba solo al presionar el botón si está tocando el suelo.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# 3. Movimiento horizontal:
	# Lee las 4 direcciones configuradas en Input Map como un Vector2.
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Convierte la entrada local (X = izquierda/derecha, Z = adelante/atrás) a dirección global
	# usando la orientación actual del jugador (transform.basis) y normaliza para evitar mayor velocidad en diagonal.
	var move_direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if move_direction:
		velocity.x = move_direction.x * SPEED
		velocity.z = move_direction.z * SPEED
	else:
		# Desacelera suavemente hacia 0 cuando no hay teclas de movimiento presionadas.
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	# Aplica el movimiento, resuelve colisiones y actualiza estados como is_on_floor().
	move_and_slide()

	# 4. Física del objeto agarrado:
	# En lugar de teletransportarlo, calcula la velocidad necesaria para llegar a grabbedanchor
	# en un paso físico (delta), permitiendo que colisione con el entorno de forma física.
	if grabbed_object:
		# var target_pos : Vector3 = grabbedanchor.global_position # (Alternativa sin física: teletransporte directo)
		var target_pos : Vector3 = grabbedanchor.global_position
		var current_pos : Vector3 = grabbed_object.global_position
		var direction = target_pos - current_pos
		var required_velocity = direction / delta
		# Diferencia entre la velocidad deseada y la actual (calculada en el script original, no usada abajo).
		var velocity_correction = required_velocity - grabbed_object.linear_velocity
		grabbed_object.linear_velocity = required_velocity
		# Reduce el giro residual para que el objeto no rote sin control mientras lo llevas.
		grabbed_object.angular_velocity *= 0.1

	# 5. Cambio de cámara: alterna cuál cámara tiene 'current = true' al pulsar "change_camera".
	if Input.is_action_just_pressed("change_camera") and !is_camera:
		tercerapersona.current = true
		first_person.current = false
		is_camera = true
	elif Input.is_action_just_pressed("change_camera") and is_camera:
		tercerapersona.current = false
		first_person.current = true
		is_camera = false


func _input(event: InputEvent):
	# Rotación de vista con el movimiento del ratón.
	if event is InputEventMouseMotion:
		# Gira todo el cuerpo en Y para mirar izquierda y derecha.
		var y_rot : float = -event.relative.x * MOUSE_SENS
		rotate_y(y_rot)
		# Inclina solo 'head' en X para mirar arriba y abajo.
		var x_tilt : float = -event.relative.y * MOUSE_SENS
		head.rotate_x(x_tilt)

	# Acciones con botones del ratón.
	elif event is InputEventMouseButton:
		# Acción principal de agarrar / soltar.
		if Input.is_action_just_pressed("interact"):
			# Si ya sostiene un objeto, lo suelta.
			if grabbed_object:
				grabbed_object = null
			# Si no sostiene nada, revisa si el ShapeCast3D detecta algún objeto.
			elif object_grabbed_shape.is_colliding():
				var collided = object_grabbed_shape.get_collision_result()[0]["collider"]
				print(collided)
				# Verifica que el objeto colisionado sea de la clase 'ridgiBox' antes de agarrarlo.
				if collided is ridgiBox:
					if !grabbed_object:
						try_grabbing(collided)

		# Acción secundaria: lanzar el objeto agarrado.
		elif Input.is_action_just_pressed("interact2"):
			#se se agarro el objeto 
			if grabbed_object:
				# lanzalo
				throw_object()


func try_grabbing(collided: RigidBody3D):
	# Asigna el RigidBody3D detectado como el objeto en mano.
	grabbed_object = collided


func throw_object():
	# Aplica un impulso instantáneo hacia donde mira la cabeza (-head.global_basis.z es el frente en Godot 3D)
	grabbed_object.apply_impulse(-head.global_basis.z * 5.0)
	# y libera la referencia para soltar el objeto.
	grabbed_object = null
