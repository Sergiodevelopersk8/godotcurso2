# res://src/entities/actors/customer_npc1.gd
extends CharacterNPC # O la clase base que utilice tu NPC principal
class_name Tia

const DIALOGUE_COOLDOWN := 0.35
@export var dialogue_start_node: String = "start"
@export var speed: float = 2.5
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	super._ready() # Inicializa la clase padre
	
	# Nos suscribimos a la señal global del GameManager Autoload
	if GameManager.has_signal("minijuego_memelas_completado"):
		GameManager.minijuego_memelas_completado.connect(_on_minijuego_completado)
		print("[Tia] Conectada exitosamente al GameManager.")

func _physics_process(delta: float) -> void:
	# 1. Aplicamos gravedad si no está en el suelo
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Delegamos el movimiento y estados a CharacterNPC / NPCStateMachine
	super._physics_process(delta)

func _on_minijuego_completado() -> void:
	if walk and walk.has_method("set_follow_player"):
		walk.set_follow_player(true)
	if state_machine and state_machine.current_state:
		var current_name := String(state_machine.current_state.name).to_lower()
		if current_name != "walk" and current_name != "indialogue":
			state_machine.change_state("Walk")
