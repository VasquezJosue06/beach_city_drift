extends SpringArm3D

# --- VARIABLES CONFIGURABLES EN EL INSPECTOR ---
@export var vehiculo_objetivo: Node3D # El nodo del auto que la cámara debe seguir
@export var velocidad_seguimiento: float = 10.0 # Qué tan rápido alcanza la cámara al auto al acelerar
@export var velocidad_giro: float = 5.0 # Qué tan rápido gira la cámara detrás del auto en las curvas
@export var altura_camara: float = 1.7 # Altura en metros respecto al centro del auto
@export var angulo_inclinacion: float = -18.0 # Inclinación vertical en grados (negativo = mirar hacia abajo)
@export var invertir_orientacion: bool = false # Actívalo si la cámara queda mirando el frente del auto en vez de atrás


# Esta función se ejecuta una sola vez cuando inicia el juego
func _ready() -> void:
	# Si el vehículo tiene colisiones físicas, le decimos al SpringArm que lo ignore
	# para evitar que la cámara choque contra el propio techo o carrocería del auto
	if vehiculo_objetivo and vehiculo_objetivo is CollisionObject3D:
		add_excluded_object(vehiculo_objetivo.get_rid())


# Esta función se ejecuta en cada paso de la física (ideal para seguir objetos en movimiento)
func _physics_process(delta: float) -> void:
	# Si no hay ningún auto asignado en el Inspector, detenemos el código para evitar errores
	if not vehiculo_objetivo:
		return
	
	# --- 1. SEGUIMIENTO DE POSICIÓN ---
	# Calculamos el punto exacto donde debería estar el soporte de la cámara (posición del auto + altura)
	var posicion_destino: Vector3 = vehiculo_objetivo.global_position + Vector3(0, altura_camara, 0)
	
	# Movemos la cámara suavemente desde su posición actual hacia el destino usando interpolación lineal (lerp)
	var respuesta_posicion := 1.0 - exp(-velocidad_seguimiento * delta)
	global_position = global_position.lerp(posicion_destino, respuesta_posicion)
	
	# --- 2. SEGUIMIENTO DE ROTACIÓN ---
	# Obtenemos hacia dónde está mirando el auto horizontalmente (eje Y)
	var rotacion_horizontal_destino: float = vehiculo_objetivo.global_rotation.y
	
	# Si activaste la casilla de invertir orientación, giramos 180 grados (PI radianes)
	if invertir_orientacion:
		rotacion_horizontal_destino += PI
	
	# Giramos suavemente en horizontal usando lerp_angle (evita giros bruscos al cruzar los 360 grados)
	var respuesta_giro := 1.0 - exp(-velocidad_giro * delta)
	global_rotation.y = lerp_angle(global_rotation.y, rotacion_horizontal_destino, respuesta_giro)
	
	# Aplicamos el ángulo de inclinación fijo hacia abajo para ver el auto y el camino
	global_rotation_degrees.x = angulo_inclinacion
	
	# Bloqueamos la inclinación lateral (eje Z) en 0 para que la cámara nunca se vuelque ni maree si el auto se inclina
	global_rotation.z = 0.0
