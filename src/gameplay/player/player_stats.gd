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

@export_group("Dodge")
@export var dodge_distance := 190.0
@export var dodge_time := 0.45
@export_range(0.0, 0.9) var dodge_push := 0.35
@export var dodge_extra_time := 0.15
@export var dodge_free_time := 0.3
@export var dodge_cooldown := 0.12
@export var air_dodge_time := 0.42
@export var air_dodge_distance := 200.0
@export_range(0.0, 1.0) var air_dodge_keep := 0.3
@export var dodge_buffer_time := 0.12

@export_group("Hurt")
@export var hurt_time := 0.16
@export var hurt_push := 130.0
@export var hurt_time_heavy := 0.32
@export var hurt_push_heavy := 330.0
@export var hurt_lift := 190.0

@export_group("Attack")
@export var attack_buffer_time := 0.15
@export var combo_wait := 1.0
@export var move_cancel_delay := 0.12
@export var press_rhythm := 0.35
@export var press_rhythm_max := 0.7
@export var fight_range := 150.0
@export var attack_brake := 2200.0
@export var lunge_time := 0.1
@export var lunge_stop_distance := 10.0
@export var air_attack_hang_hits := 2
@export var air_attack_hang_brake := 7000.0
@export var air_attack_hang_after := 0.08

@export_group("Slam")
@export var slam_windup := 0.12
@export var slam_hop_speed := 150.0
@export var slam_speed := 1250.0
@export var slam_drift_speed := 60.0
@export var slam_cancel_time := 0.12
@export var slam_recover_time := 0.42
@export var slam_hit: AttackHit
@export var slam_full_height := 420.0
@export var slam_full_damage := 3.0
@export var slam_full_size := 1.6

@export_group("Wall")
@export var wall_reach := 7.0
@export var wall_run_time := 0.42
@export var wall_run_speed := 600.0
@export var wall_run_end_speed := 160.0
@export var wall_run_max_fall := 260.0
@export var wall_kick := Vector2(400.0, 700.0)
@export var wall_cling_time := 0.16
@export var wall_slide_speed := 85.0
@export var wall_slide_accel := 260.0
@export var wall_brake := 3600.0
@export var wall_lock_time := 0.18
@export var wall_coyote_time := 0.14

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
