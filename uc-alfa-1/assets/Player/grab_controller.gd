extends Node3D
class_name GrabController

var grabbed_object: RigidBody3D = null

# Cuerpo físico a ignorar (asigna tu nodo Player en el Inspector para que la caja no te empuje).
@export var body_to_ignore: CollisionObject3D
# Puedes asignar estos nodos desde el Inspector o dejar las rutas si GrabController está bajo 'head'.
@export var grab_cast: ShapeCast3D
@export var hand: Marker3D


func _ready() -> void:
	# Respaldo por si no los asignaste en el Inspector y GrabController cuelga de 'head'.
	if not grab_cast and has_node("../ShapeCast3D"):
		grab_cast = get_node("../ShapeCast3D") as ShapeCast3D
	if not hand and has_node("../SpringArm3D/Hand"):
		hand = get_node("../SpringArm3D/Hand") as Marker3D
	# Si no asignaste body_to_ignore y el padre o abuelo es un CollisionObject3D (ej. Player), úsalo.
	if not body_to_ignore:
		if get_parent() is CollisionObject3D:
			body_to_ignore = get_parent() as CollisionObject3D
		elif get_parent() and get_parent().get_parent() is CollisionObject3D:
			body_to_ignore = get_parent().get_parent() as CollisionObject3D


func _physics_process(delta: float) -> void:
	# Actualiza el seguimiento físico del objeto agarrado en cada paso de física.
	_update_grabbed_object(delta)


# Llamada desde Player._input(event) para gestionar agarrar y soltar.
func is_input_grab(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		if grabbed_object:
			release_object()
		else:
			_try_grab_from_cast()


func _try_grab_from_cast() -> void:
	if not grab_cast or not grab_cast.is_colliding():
		return

	var collider = grab_cast.get_collision_result()[0]["collider"]
	# Acepta ridgiBox o cualquier RigidBody3D (útil cuando agregues memelas/ingredientes).
	if collider is RigidBody3D:
		if grabbed_object:
			release_object()

		grabbed_object = collider
		if body_to_ignore and is_instance_valid(body_to_ignore):
			grabbed_object.add_collision_exception_with(body_to_ignore)


func release_object() -> void:
	if grabbed_object and is_instance_valid(grabbed_object):
		if body_to_ignore and is_instance_valid(body_to_ignore):
			grabbed_object.remove_collision_exception_with(body_to_ignore)

	grabbed_object = null


func _update_grabbed_object(delta: float) -> void:
	if not grabbed_object or not is_instance_valid(grabbed_object):
		grabbed_object = null
		return

	if not hand or delta <= 0.0:
		return

	var to_anchor := hand.global_position - grabbed_object.global_position
	grabbed_object.linear_velocity = to_anchor / delta
	grabbed_object.angular_velocity *= 0.1
