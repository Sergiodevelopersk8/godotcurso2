#res://src/ENTITIES/state_machine.gd
extends Node
class_name StateMachine

# señal para cambiar de estado 
signal transitioned(state_name)

# configuración para el player e inicie con un estado
@export var initial_state := NodePath()

#obtiene la referencia al node del estado inicial tipo state
@onready var state :  State = get_node(initial_state)

#almacena y gestiona el estado
var current_state : State


func _ready() -> void:
	# espera de forma asincrona 
	await owner.ready
	#recorre los nodos hijos del nodo state machine 
	for node_child in get_children():
		#verifica si el nodo del hijo es una instancia de la clase state 
		if node_child is State:
			#asigna esta maquina de estado a la propiedad state machine dek nodo hijo para que pueda comunicarse de vuelta
			node_child.state_machine = self
	
	# establece el estado actual como el estado inicial configuracion desde el inspector
	current_state = state
	
	# ejecuta la lógica de entrada del estado inicial 
	current_state.enter()


# se ejecuta en cada fotograma del motor 
func _process(delta: float) -> void:
	# si hay un estado activo ejecuta su metodo de actualizacion lógica por frame
	if current_state:
		current_state.update(delta)



# se ejecuta en cada paso del motor de fisicas 
func _physics_process(delta: float) -> void:
	# si hay un estado activo  ejecutra su método de actualización  de fisicas
	if current_state:
		current_state._physics_process(delta) 



#cambia el estado actual por uno nuevo especificado por su nombre y pasa datos opcionales en un diccionario
func change_state(state_name: String, msg:Dictionary = {}):
	#verifica si existe un nodo hijo con el nombre del estado especifico
	if not has_node(state_name):
		# Muesatra uan advertencia en la consola si el estado solicitado no existe como hijo y cancela la funcion 
		push_warning("[StateMachine] no existe del estado %s" % state_name )
		return
	
	#obtiene el nodo con el nombre especificado y lo castea como tipo state 
	var new_state := get_node(state_name) as State
	
	#cancela la transicion si el nodo es un state válido o si ya nos encontram,os en el mismo estado 
	if new_state == null or new_state == current_state:
		return
	
	#si existe un estado actual activo ejecuta su lógica de salida
	if current_state:
		current_state.exit()
	
	# actualizar la referencia del estado actual al nuevo estado 
	current_state = new_state 
	
	# actualiza la variable state para mantener sincronizadasla referencias 
	state = new_state
	
	# ejecuta la lógica de entrada del nuevo estado pasando del diccionario 
	current_state.enter(msg)
	
	#emite la señal notificando a otros nodos interesados en el nombre del nuevo activo 
	transitioned.emit(current_state.name)


func transition_to(state_name: String, msg: Dictionary = {}):
	change_state(state_name, msg)


#retorna el nombre del estado actual  como string o como una cadena vacia 
func get_state() -> String:
	return current_state.name as String if current_state else ""
