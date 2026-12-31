extends VehicleBody3D

# --- VARIABLES CONFIGURABLES EN EL INSPECTOR ---
@export var angulo_giro_maximo: float = 0.6 # Ángulo máximo en radianes que pueden girar las ruedas delanteras
@export var velocidad_giro_volante: float = 5.0 # Qué tan rápido giran las ruedas al presionar izquierda/derecha
@export var potencia_motor: float = 1000.0 # Fuerza de aceleración del motor (usa negativo si el modelo mira al revés)
@export var fuerza_freno_mano: float = 20.0 # Potencia de frenado al presionar la barra espaciadora ("ui_accept")


# Esta función se ejecuta en cada paso de la física del juego
func _physics_process(delta: float) -> void:
	# --- 1. LECTURA DE CONTROLES (TECLADO) ---
	# Obtiene un valor entre -1.0 (atrás/abajo) y 1.0 (adelante/arriba)
	var entrada_aceleracion: float = Input.get_axis("ui_down", "ui_up")
	
	# Obtiene un valor entre -1.0 (derecha) y 1.0 (izquierda)
	var entrada_direccion: float = Input.get_axis("ui_right", "ui_left")
	
	# Detecta si se mantiene presionada la barra espaciadora (o Enter) para frenar
	var frenando: bool = Input.is_action_pressed("ui_accept")
	
	
	# --- 2. APLICACIÓN DE LA DIRECCIÓN (GIRO) ---
	# Calculamos el ángulo objetivo según la tecla presionada
	var giro_objetivo: float = entrada_direccion * angulo_giro_maximo
	
	# Movemos suavemente el ángulo actual de las ruedas ('steering') hacia el ángulo objetivo
	steering = move_toward(steering, giro_objetivo, velocidad_giro_volante * delta)
	
	
	# --- 3. APLICACIÓN DE ACELERACIÓN Y FRENOS ---
	if frenando:
		# Si se presiona el freno de mano, cortamos la fuerza del motor y aplicamos freno ('brake')
		engine_force = 0.0
		brake = fuerza_freno_mano
	else:
		# Si no se está frenando, soltamos los frenos y aplicamos la potencia del motor ('engine_force')
		brake = 0.0
		engine_force = entrada_aceleracion * potencia_motor
