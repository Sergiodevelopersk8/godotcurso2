# Indica que este script extiende la funcionalidad de un nodo CharacterBody3D,
# ideal para personajes controlados por código que usan move_and_slide() y responden a colisiones.
extends CharacterBody3D

# --- Referencias a nodos hijos ---
# @onready retrasa la asignación de estas variables hasta que todo el árbol de nodos de la escena
# haya terminado de cargarse y esté listo en memoria (justo antes de ejecutar _ready()).

# Guarda la referencia al nodo hijo "Head" (de tipo Node3D), que actuará como pivote de mirada vertical.
@onready var head: Node3D = $Head

# Guarda la referencia al Marker3D "grabbedanchor" dentro de SpringArm3D, que marca el punto
# objetivo al que se intentará llevar el objeto sostenido.
@onready var grabbed_anchor: Marker3D = $Head/SpringArm3D/grabbedanchor

# Guarda la referencia al ShapeCast3D "ObjectGrabbedShape", usado para detectar objetos
# agarrables frente a la vista del jugador con una forma geométrica (no solo un rayo fino).
@onready var grab_cast: ShapeCast3D = $Head/ObjectGrabbedShape

# Guarda la referencia a la cámara en tercera persona ubicada como hijo directo de este personaje.
@onready var third_person_cam: Camera3D = $tercerapersona

# Guarda la referencia a la cámara en primera persona ubicada dentro de "Head".
@onready var first_person_cam: Camera3D = $Head/Camera3D

# --- Constantes y variables de estado ---

# Constante de velocidad horizontal (5.0 unidades/metros por segundo); ':=' infiere el tipo float.
const SPEED := 5.0

# Constante de velocidad vertical inicial al saltar (4.5 unidades/metros por segundo hacia arriba).
const JUMP_VELOCITY := 4.5

# Constante que define la fuerza/magnitud del impulso aplicado al lanzar un objeto.
const THROW_FORCE := 5.0

# Constante de sensibilidad del ratón: convierte píxeles de movimiento relativo en radianes.
const MOUSE_SENS := 0.005

# Variable que almacena el RigidBody3D actualmente agarrado; vale 'null' cuando no se sostiene nada.
var grabbed_object: RigidBody3D = null

# Variable booleana que indica qué cámara está activa (false = primera persona, true = tercera persona).
var use_third_person := false


# Función de ciclo de vida de Godot que se ejecuta una sola vez cuando el nodo entra al árbol listo.
func _ready() -> void:
	# Captura el cursor dentro de la ventana del juego y lo oculta para controlar la cámara con el ratón.
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


# Función de ciclo de vida física: se ejecuta en intervalos fijos (por defecto 60 veces por segundo).
# 'delta' es el tiempo exacto en segundos transcurrido desde el paso físico anterior.
func _physics_process(delta: float) -> void:
	# Calcula y aplica gravedad al caer o impulso vertical al saltar según el estado en el suelo.
	_apply_gravity_and_jump(delta)
	# Lee las entradas de movimiento horizontal y actualiza velocity.x y velocity.z.
	_move_horizontal()
	# Mueve el CharacterBody3D aplicando 'velocity', desliza/resuelve colisiones y actualiza is_on_floor().
	move_and_slide()
	# Si hay un objeto agarrado, calcula y aplica su velocidad física para llevarlo hacia 'grabbed_anchor'.
	_update_grabbed_object(delta)


# Función de ciclo de vida para eventos de entrada (ratón, teclado, botones) en cuanto ocurren.
func _input(event: InputEvent) -> void:
	# Comprueba si el evento recibido es un movimiento del ratón.
	if event is InputEventMouseMotion:
		# Rota todo el CharacterBody3D en el eje Y (izquierda/derecha) según el desplazamiento horizontal del ratón.
		rotate_y(-event.relative.x * MOUSE_SENS)
		# Rota solo 'head' en el eje X (arriba/abajo) según el desplazamiento vertical del ratón.
		head.rotate_x(-event.relative.y * MOUSE_SENS)
		# Limita la inclinación vertical de 'head' entre -85° y +85° (convertidos a radianes)
		# para evitar que la cámara dé vueltas completas o se invierta.
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

	# Comprueba si se acaba de pulsar (en este frame) la acción "change_camera" del Input Map.
	if Input.is_action_just_pressed("change_camera"):
		# Alterna entre la cámara en primera persona y la cámara en tercera persona.
		_toggle_camera()

	# Comprueba si se acaba de pulsar la acción "interact" del Input Map.
	if Input.is_action_just_pressed("interact"):
		# Si ya se está sosteniendo un objeto...
		if grabbed_object:
			# ...lo suelta limpiando la referencia.
			release_object()
		# Si no se sostiene ningún objeto...
		else:
			# ...intenta detectar y agarrar un objeto válido desde el ShapeCast3D.
			_try_grab_from_cast()

	# Si se acaba de pulsar "interact2" Y actualmente existe un objeto agarrado...
	if Input.is_action_just_pressed("interact2") and grabbed_object:
		# ...lanza el objeto hacia adelante y lo suelta.
		throw_object()


# Función auxiliar privada ('_') que gestiona gravedad en el aire y salto en el suelo.
func _apply_gravity_and_jump(delta: float) -> void:
	# Si el personaje NO está tocando el suelo...
	if not is_on_floor():
		# ...suma la gravedad del proyecto multiplicada por 'delta' para acelerar la caída de forma constante.
		velocity += get_gravity() * delta
	# En caso contrario (sí está en el suelo), revisa si se presionó "ui_accept" (ej. espacio/enter).
	elif Input.is_action_just_pressed("ui_accept"):
		# Asigna la velocidad vertical inicial hacia arriba para iniciar el salto.
		velocity.y = JUMP_VELOCITY


# Función auxiliar privada que calcula el desplazamiento horizontal del personaje.
func _move_horizontal() -> void:
	# Obtiene un Vector2 con las entradas de las 4 acciones (-1 a 1 en X e Y); evita mayor velocidad en diagonal.
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Convierte el Vector2 (x, y) a Vector3 (x, 0, y), lo transforma de espacio local a global usando
	# la orientación actual del jugador (transform.basis) y lo normaliza a longitud 1.
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	# Si hay una dirección de movimiento distinta de cero (el jugador está presionando teclas)...
	if direction:
		# ...asigna la velocidad horizontal deseada en X y Z.
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	# Si no hay entrada de movimiento...
	else:
		# ...reduce gradualmente velocity.x hacia 0.0 usando SPEED como paso de desaceleración.
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		# ...reduce gradualmente velocity.z hacia 0.0 usando SPEED como paso de desaceleración.
		velocity.z = move_toward(velocity.z, 0.0, SPEED)


# Función auxiliar privada que guía físicamente el objeto agarrado hacia 'grabbed_anchor'.
func _update_grabbed_object(delta: float) -> void:
	# Si no hay ningún objeto agarrado ('null'), sale temprano de la función sin hacer nada.
	if not grabbed_object:
		return

	# Calcula el vector desde la posición actual del objeto hasta la posición global del ancla.
	var to_anchor := grabbed_anchor.global_position - grabbed_object.global_position
	# Asigna una velocidad lineal igual a 'to_anchor / delta' para que el RigidBody3D intente alcanzar
	# el ancla en un paso físico respetando colisiones con otros cuerpos.
	grabbed_object.linear_velocity = to_anchor / delta
	# Atenúa la velocidad angular al 10% en cada paso para evitar que el objeto gire sin control.
	grabbed_object.angular_velocity *= 0.1


# Función auxiliar privada que cambia qué cámara está activa en la escena.
func _toggle_camera() -> void:
	# Invierte el booleano 'use_third_person' (si era false pasa a true, y viceversa).
	use_third_person = not use_third_person
	# Activa o desactiva la cámara en tercera persona según el nuevo estado.
	third_person_cam.current = use_third_person
	# Activa o desactiva la cámara en primera persona (siempre opuesta a la de tercera persona).
	first_person_cam.current = not use_third_person


# Función auxiliar privada que comprueba si el ShapeCast3D toca un objeto agarrable.
func _try_grab_from_cast() -> void:
	# Si el ShapeCast3D no está colisionando con nada, termina la función.
	if not grab_cast.is_colliding():
		return

	# Obtiene el primer resultado de colisión y extrae el nodo colisionador ("collider").
	var collider = grab_cast.get_collision_result()[0]["collider"]
	# Verifica si el colisionador pertenece a la clase personalizada 'ridgiBox'.
	if collider is ridgiBox:
		# Si coincide el tipo, guarda la referencia en 'grabbed_object' para empezar a sostenerlo.
		grabbed_object = collider


# Función pública para soltar el objeto actual estableciendo la referencia en 'null'.
func release_object() -> void:
	# Limpia la referencia del objeto sostenido para detener el seguimiento físico.
	grabbed_object = null


# Función pública para lanzar el objeto sostenido hacia donde mira la cabeza.
func throw_object() -> void:
	# Aplica un impulso instantáneo en la dirección hacia adelante de 'head' (-head.global_basis.z)
	# multiplicado por THROW_FORCE.
	grabbed_object.apply_impulse(-head.global_basis.z * THROW_FORCE)
	# Suelta el objeto poniendo 'grabbed_object' en 'null' tras lanzarlo.
	grabbed_object = null
