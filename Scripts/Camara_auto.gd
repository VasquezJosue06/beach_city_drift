# Camera3D debe ser hijo directo de este SpringArm3D para que use la forma
# de colisión de la cámara en vez de un raycast simple.
extends SpringArm3D

@export_group("Objetivo")
@export var vehiculo_objetivo: Node3D ## Nodo del auto que seguirá la cámara. Asigna aquí el VehicleBody3D.

@export_group("Seguimiento")
@export_range(0.0, 30.0, 0.1) var velocidad_seguimiento: float = 10.0 ## Rapidez con la que la cámara alcanza la posición detrás del auto.
@export_range(0.0, 20.0, 0.1) var velocidad_giro: float = 5.0 ## Rapidez con la que la cámara gira para seguir la orientación del auto.
@export var altura_camara: float = 1.7 ## Altura de la cámara sobre el origen del auto, en metros.
@export_range(-45.0, 0.0, 0.5) var angulo_inclinacion: float = -18.0 ## Inclinación vertical de la cámara, en grados. Valores más negativos miran más hacia abajo.
@export var invertir_orientacion: bool = false ## Actívalo si la cámara queda delante del auto en vez de detrás.


func _ready() -> void:
	if not is_instance_valid(vehiculo_objetivo):
		push_warning("Camara_auto necesita un nodo objetivo asignado.")
		set_physics_process(false)
		return

	# Elimina el coche del barrido de colisión del SpringArm3D.
	if vehiculo_objetivo is PhysicsBody3D:
		add_excluded_object(vehiculo_objetivo.get_rid())

	# Coloca la cámara detrás del coche desde el primer frame, sin barrer desde el origen.
	global_position = _posicion_objetivo()
	global_rotation = Vector3(
		deg_to_rad(angulo_inclinacion),
		_rotacion_horizontal_objetivo(),
		0.0
	)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(vehiculo_objetivo):
		return

	# Interpolación exponencial: mantiene una respuesta consistente con el paso de física.
	var respuesta_posicion := 1.0 - exp(-velocidad_seguimiento * delta)
	global_position = global_position.lerp(_posicion_objetivo(), respuesta_posicion)

	var respuesta_giro := 1.0 - exp(-velocidad_giro * delta)
	var giro_suave := lerp_angle(
		global_rotation.y,
		_rotacion_horizontal_objetivo(),
		respuesta_giro
	)
	global_rotation = Vector3(deg_to_rad(angulo_inclinacion), giro_suave, 0.0)


func _posicion_objetivo() -> Vector3:
	return vehiculo_objetivo.global_position + Vector3.UP * altura_camara


func _rotacion_horizontal_objetivo() -> float:
	var giro_objetivo := vehiculo_objetivo.global_rotation.y
	if invertir_orientacion:
		giro_objetivo += PI
	return giro_objetivo
