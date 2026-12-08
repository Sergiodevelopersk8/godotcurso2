extends State

class_name PlayerState

#para rotar la camara del jugador 
@export var can_rotate_camera:bool = true

#para ver si se puede mover el jugador 
@export var can_move:bool = true

# referencia al player en la variable 
var player : Player


#inicia las referencias conexiones y estados del nodo al arrancar 
func _ready() -> void:
	#espera a que ternmine de cargar antes de continuar 
	await owner.ready
	#guarda el resultado de owner  as player 
	player = owner as Player
	
	#llama al metodo assert para realizar esta accion en este punto 
	assert(player != null, "error: playerstate debe ser hijo directo o indirecto de un nod9o player ")



func enter(_msg := {}):
	pass


func update(_delta: float):
	#el manager de auto enfoque va aqui 
	pass

func exit():
	pass



func _physics_process(delta: float) -> void:
	player.velocity.x = move_toward(player.velocity.x,0,player.friction * delta)
	player.velocity.z = move_toward(player.velocity.z,0,player.friction * delta)
	player.velocity.y -= player.gravity * delta
	player.move_and_slide()
