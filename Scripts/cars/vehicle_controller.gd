extends VehicleBody3D

@export_group("Manejo")
@export_range(0.2, 0.8, 0.01) var giro_maximo: float = 0.52 ## Ángulo máximo de giro de las ruedas delanteras, en radianes.
@export_range(150.0, 500.0, 10.0) var fuerza_motor: float = 300.0 ## Fuerza que aplica el motor al acelerar o retroceder.
@export_range(0.8, 2.0, 0.05) var agarre_trasero: float = 1.4 ## Agarre normal de las ruedas traseras. Más alto reduce el derrape.
@export var invertir_avance: bool = true ## Actívalo si W y S hacen que el auto avance en el sentido incorrecto.

const FUERZA_FRENO_MANO := 22.0
const RESPUESTA_MOTOR := 10.0
const RESPUESTA_CAMBIO_SENTIDO := 20.0
const VELOCIDAD_GIRO_VOLANTE := 5.0
const VELOCIDAD_GIRO_REDUCIDA := 0.45
const VELOCIDAD_PARA_REDUCIR_GIRO := 24.0
const AGARRE_DERRAPE := 0.9

@export_group("Orientación")
@export var invertir_giro: bool = false ## Actívalo si A y D hacen que el auto gire al lado contrario.

var _ruedas_traseras: Array[VehicleWheel3D] = []
var _agarre_trasero_normal: Dictionary = {}
var _transform_inicial: Transform3D
var _reinicio_pendiente := false


func _ready() -> void:
	_transform_inicial = global_transform
	# Guarda el agarre original de las ruedas motrices que no giran.
	for hijo in get_children():
		if hijo is VehicleWheel3D:
			var rueda := hijo as VehicleWheel3D
			if rueda.use_as_traction and not rueda.use_as_steering:
				_ruedas_traseras.append(rueda)
				_agarre_trasero_normal[rueda] = rueda.wheel_friction_slip


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		engine_force = 0.0
		brake = 0.0
		steering = 0.0
		_reinicio_pendiente = true
		return

	# Combina flechas y WASD; invertir_aceleracion adapta el eje longitudinal al coche.
	var aceleracion := _leer_eje("ui_down", "ui_up", KEY_S, KEY_W)
	if invertir_avance:
		aceleracion = -aceleracion

	# A/D y las flechas laterales controlan el giro. Invierte este eje si el
	# modelo o la configuración de sus ruedas responde al lado opuesto.
	var direccion := _leer_eje("ui_right", "ui_left", KEY_D, KEY_A)
	if invertir_giro:
		direccion = -direccion

	var freno_mano := Input.is_action_pressed("ui_accept") \
		or Input.is_physical_key_pressed(KEY_SPACE) \
		or Input.is_physical_key_pressed(KEY_SHIFT)

	# Limita el ángulo de giro a alta velocidad para conservar estabilidad.
	var velocidad_horizontal := Vector2(linear_velocity.x, linear_velocity.z).length()
	var proporcion_velocidad := clampf(velocidad_horizontal / VELOCIDAD_PARA_REDUCIR_GIRO, 0.0, 1.0)
	var factor_giro := lerpf(1.0, VELOCIDAD_GIRO_REDUCIDA, proporcion_velocidad)
	var giro_objetivo := direccion * giro_maximo * factor_giro
	steering = move_toward(steering, giro_objetivo, VELOCIDAD_GIRO_VOLANTE * delta)

	# Suaviza la fuerza del motor; el freno de mano corta el acelerador.
	var fuerza_objetivo := aceleracion * fuerza_motor
	if freno_mano:
		fuerza_objetivo = 0.0
	var cambio_sentido := not is_zero_approx(aceleracion) and not is_zero_approx(engine_force) and signf(aceleracion) != signf(engine_force)
	var respuesta := RESPUESTA_CAMBIO_SENTIDO if cambio_sentido else RESPUESTA_MOTOR
	engine_force = lerpf(engine_force, fuerza_objetivo, 1.0 - exp(-respuesta * delta))
	brake = FUERZA_FRENO_MANO if freno_mano else 0.0

	# El agarre base mantiene el auto estable; el freno de mano lo reduce solo mientras se sostiene.
	for rueda in _ruedas_traseras:
		var agarre_normal: float = _agarre_trasero_normal[rueda]
		rueda.wheel_friction_slip = AGARRE_DERRAPE if freno_mano else agarre_normal


func _leer_eje(
	accion_negativa: StringName,
	accion_positiva: StringName,
	tecla_negativa: Key,
	tecla_positiva: Key
) -> float:
	# Mantiene los InputMap existentes y suma las teclas físicas para WASD.
	var fuerza_negativa := Input.get_action_strength(accion_negativa)
	var fuerza_positiva := Input.get_action_strength(accion_positiva)
	if Input.is_physical_key_pressed(tecla_negativa):
		fuerza_negativa = 1.0
	if Input.is_physical_key_pressed(tecla_positiva):
		fuerza_positiva = 1.0
	return fuerza_positiva - fuerza_negativa


func _integrate_forces(estado: PhysicsDirectBodyState3D) -> void:
	if not _reinicio_pendiente:
		return

	# Reubica el cuerpo dentro del paso de física y elimina toda su velocidad.
	estado.transform = _transform_inicial
	estado.linear_velocity = Vector3.ZERO
	estado.angular_velocity = Vector3.ZERO
	estado.sleeping = false
	_reinicio_pendiente = false
