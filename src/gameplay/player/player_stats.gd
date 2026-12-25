class_name PlayerStats
extends Resource

@export_group("Input")
@export var input_deadzone := 0.2
@export var vertical_input_threshold := 0.5

@export_group("Run")
@export var run_speed := 360.0
@export var ground_accel := 2600.0
@export var ground_friction := 1900.0
@export var air_accel := 2000.0
@export var air_friction := 160.0
@export var overspeed_decel_ground := 1280.0
@export var overspeed_decel_air := 704.0
@export_range(0.05, 1.0) var accel_taper := 0.4

@export_group("Jump")
@export var jump_height := 154.0
@export var jump_time_to_apex := 0.4
@export var air_jump_height := 99.0
@export var air_jumps := 1
@export var fall_gravity_mult := 1.35
@export var release_gravity_mult := 2.4
@export var apex_gravity_mult := 1.0
@export var apex_speed_threshold := 48.0
@export var max_fall_speed := 960.0
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.12

@export_group("Dash")
@export var dash_speed := 1150.0
@export var dash_duration := 0.15
@export var dash_cooldown := 0.3
@export var air_dashes := 1
@export_range(0.0, 1.0) var dash_end_speed_ratio := 0.7
@export_range(0.0, 1.0) var dash_end_vertical_keep := 0.5
@export var dash_buffer_time := 0.12

@export_group("Attack")
@export var attack_buffer_time := 0.15
@export var combo_wait := 0.24
@export var attack_brake := 2200.0
@export var lunge_time := 0.1
@export var lunge_stop_distance := 10.0
@export var air_attack_hang_hits := 2
@export var air_attack_hang_brake := 7000.0
@export var air_attack_hang_after := 0.08

@export_group("Slam")
@export var slam_buffer_time := 0.1
@export var slam_windup := 0.12
@export var slam_hop_speed := 150.0
@export var slam_speed := 1250.0
@export var slam_drift_speed := 60.0
@export var slam_cancel_time := 0.12
@export var slam_recover_time := 0.42
@export var slam_hit: AttackHit

@export_group("Ledge")
@export var wall_check_height := 43.0
@export var ledge_reach := 11.0
@export var ledge_check_low := 2.0
@export var ledge_check_high := 91.0
@export var ledge_magnet_height := 32.0
@export var ledge_free_frame := 20
@export var ledge_stand_offset := 9.0
@export var ledge_climb_path: PackedVector2Array
@export_range(0.0, 1.0) var ledge_exit_speed_ratio := 1.0


func gravity() -> float:
	return 2.0 * jump_height / (jump_time_to_apex * jump_time_to_apex)


func jump_velocity() -> float:
	return 2.0 * jump_height / jump_time_to_apex


func air_jump_velocity() -> float:
	return sqrt(2.0 * gravity() * air_jump_height)
