extends VehicleBody3D

@export_group("Conducción")
@export var angulo_giro_maximo: float = 0.58
@export var reduccion_giro_velocidad: float = 0.42
@export var velocidad_giro_volante: float = 4.5
@export var velocidad_para_reducir_direccion: float = 28.0
@export var potencia_motor: float = 2500.0
@export var respuesta_acelerador: float = 3.5
@export var fuerza_freno_mano: float = 12.0
@export var agarre_trasero_derrape: float = 0.85

@onready var rueda_trasera_izquierda: VehicleWheel3D = $Wheel_RL
@onready var rueda_trasera_derecha: VehicleWheel3D = $Wheel_RR

var agarre_trasero_normal_izquierda: float
var agarre_trasero_normal_derecha: float


func _ready() -> void:
	agarre_trasero_normal_izquierda = rueda_trasera_izquierda.wheel_friction_slip
	agarre_trasero_normal_derecha = rueda_trasera_derecha.wheel_friction_slip


func _physics_process(delta: float) -> void:
	# Las acciones ui_* conservan las flechas y la barra espaciadora/Enter del prototipo.
	var aceleracion := -Input.get_axis("ui_down", "ui_up")
	var direccion := Input.get_axis("ui_right", "ui_left")
	var freno_mano := Input.is_action_pressed("ui_accept")

	# Reduce el giro máximo con la velocidad para que el coche no haga trompos
	# al tocar la dirección cuando ya va rápido.
	var velocidad_horizontal := Vector2(linear_velocity.x, linear_velocity.z).length()
	var proporcion_velocidad := clampf(velocidad_horizontal / velocidad_para_reducir_direccion, 0.0, 1.0)
	var giro_a_velocidad := lerpf(1.0, reduccion_giro_velocidad, proporcion_velocidad)
	var giro_objetivo := direccion * angulo_giro_maximo * giro_a_velocidad
	steering = move_toward(steering, giro_objetivo, velocidad_giro_volante * delta)

	# El acelerador y la marcha atrás entran progresivamente, sin saltos de fuerza.
	var fuerza_objetivo := aceleracion * potencia_motor
	if freno_mano:
		fuerza_objetivo = 0.0
	engine_force = lerpf(engine_force, fuerza_objetivo, 1.0 - exp(-respuesta_acelerador * delta))

	brake = fuerza_freno_mano if freno_mano else 0.0
	rueda_trasera_izquierda.wheel_friction_slip = agarre_trasero_derrape if freno_mano else agarre_trasero_normal_izquierda
	rueda_trasera_derecha.wheel_friction_slip = agarre_trasero_derrape if freno_mano else agarre_trasero_normal_derecha
