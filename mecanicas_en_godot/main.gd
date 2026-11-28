extends Control
# Este nodo controla toda la interfaz visual y el flujo del cuadro de diálogo.

# Arreglo exportado para escribir las líneas del diálogo desde el Inspector de Godot
# sin tener que modificar este script cada vez que cambie el texto.
@export var texts: Array[String] = []

# Índice que lleva la cuenta de qué línea del arreglo 'texts' se está mostrando actualmente.
var current_text: int = 0

# Referencia al nodo raíz de este cuadro de diálogo (el propio Control).
@onready var panel_control: Control = $"."

# Etiqueta donde se dibuja el texto enriquecido del diálogo.
@onready var visual_text: RichTextLabel = $PanelContainer/RichTextLabel

# Reproductor de animaciones para el indicador visual de "hay más texto" (ej. flecha o icono).
@onready var animation_mark: AnimationPlayer = $PanelContainer/AnimationPlayer

# Nodo visual que indica al jugador que ya terminó de escribirse la línea actual y puede avanzar.
@onready var mark: Control = $PanelContainer/Control

# AnimationPlayer alternativo si en algún momento decides animar el texto con animación en vez de Tween.
@onready var animation_text: AnimationPlayer = $PanelContainer/AnimationText


# Se ejecuta una sola vez cuando el nodo entra en el árbol de escenas.
func _ready() -> void:
	# Oculta el texto al inicio (0.0 = 0% visible) para que aparezca progresivamente.
	visual_text.visible_ratio = 0.0
	# Asigna la primera línea del diálogo (ojo: si 'texts' está vacío, esto dará error si no se valida).
	visual_text.text = texts[current_text]
	# Oculta el indicador de continuación mientras el texto aún se está mostrando.
	mark.visible = false
	# Inicia la animación de escritura de la primera línea.
	show_text()


# Se ejecuta en cada frame mientras _process esté activo.
# Nota: el parámetro '_delta' lleva guion bajo porque aquí no se usa directamente.
func _process(_delta: float) -> void:
	# Detecta si se presiona la tecla Espacio para intentar pasar a la siguiente línea.
	if Input.is_key_pressed(KEY_SPACE):
		next_text()
		# Desactiva _process temporalmente para evitar que se dispare varias veces seguidas
		# mientras el texto nuevo se está animando.
		set_process(false)


# Avanza a la siguiente línea del diálogo o cierra el panel si ya no quedan más.
func next_text() -> void:
	# texts.size() - 1 vale 2 (el índice de la última línea válida).
	# Solo avanzamos si 'current_text' todavía es menor que ese último índice.
	# Verifica si todavía existe una siguiente línea después de 'current_text'.
	if current_text < texts.size() - 1:
		current_text += 1
		# Reinicia la visibilidad del texto para animar la nueva línea desde cero.
		visual_text.visible_ratio = 0.0
		visual_text.text = texts[current_text]
		# Oculta la marca de "continuar" mientras se revela el nuevo texto.
		mark.visible = false
		show_text()
	else:
		# Si ya se mostró la última línea, oculta todo el cuadro de diálogo.
		panel_control.visible = false


# Anima la aparición progresiva del texto usando un Tween.
func show_text() -> void:
	# Si quisieras usar un AnimationPlayer en lugar de Tween, iría aquí:
	# animation_text.play("TextoAnimado")

	# Crea un Tween ligado a este nodo para interpolar propiedades en el tiempo.
	var tween := create_tween()
	# Lleva 'visible_ratio' de su valor actual (0.0) hasta 1.0 en 1.5 segundos.
	tween.tween_property(visual_text, "visible_ratio", 1.0, 1.9)
	# Cuando termina la animación de 1.5s, ejecuta 'finish_show_text'.
	tween.tween_callback(finish_show_text)


# Se ejecuta cuando la línea de texto terminó de mostrarse por completo.
func finish_show_text() -> void:
	# Muestra el indicador visual para avisar que ya se puede avanzar.
	mark.visible = true
	# Reproduce la animación del indicador (por ejemplo, parpadeo o rebote).
	animation_mark.play("MasTexto")
	# Reactiva _process para volver a escuchar la tecla Espacio.
	set_process(true)
