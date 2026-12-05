# res://src/ENTITIES/PLAYER/STATES/states.gd
extends Node

class_name State

# referencia a la maquina de estados 
var state_machine : Node = null


#se ejecuta al entrar a un estado y recibe un mensaje
# tambien para preparar animaciones y variables o codiciones al entrar al estado 
func enter(_msg := {}):
	pass



#se ejecuta al salir del estado y limpia recursos o flags 
func exit():
	pass


# ejecuta la lógica específica de este método dentro del compartamiento  
func handle_input(_event:InputEvent):
	pass

#aactualiza la lógica del esttado del personaje  
func update(_delta:float ):
	pass


# aplica el movimiento y físicas del estado actual  del personaje 
func _physics_process(delta: float) -> void:
	pass

# Balanceo de la camara en primera persona 
func camera_bob(_delta):
	pass
