class_name SpeedMetricComponent
extends Node

@export_group("Momentum Settings")
@export var base_speed: float = 2.0
@export var base_momentum_rate: float = 0.1
@export var length_dampening: float = 0.02
@export var max_natural_multiplier: float = 1.25

@export_group("Transitions")
@export var acceleration_rate: float = 0.15
@export var deceleration_rate: float = 0.2

# Runtime State
var current_speed: float = 2.0
var target_speed: float = 2.0
var peak_target_speed: float = 2.0 

# Hard ceiling locked at initialization
var initial_base_speed: float = 2.0
var natural_ceiling: float = 2.5

# Layered Offsets (Net Target Composition)
var ability_offset: float = 0.0          
var duration_boost_offset: float = 0.0   
var area_boost_offset: float = 0.0       
var permanent_penalty: float = 0.0       

var snake_ref: CharacterBody3D

func initialize(body: CharacterBody3D, initial_speed: float) -> void:
	snake_ref = body
	base_speed = initial_speed
	current_speed = initial_speed
	target_speed = initial_speed
	peak_target_speed = initial_speed
	
	# LOCK IN THE HARD CEILING HERE ONCE
	initial_base_speed = initial_speed
	natural_ceiling = initial_base_speed * max_natural_multiplier

func process_speed(delta: float, snake_length: float) -> float:
	# 1. Update Time-Based Momentum (Now safely stops at the hard fixed ceiling)
	if base_speed < natural_ceiling:
		var effective_momentum_rate = base_momentum_rate / (1.0 + (snake_length * length_dampening))
		base_speed = min(natural_ceiling, base_speed + (effective_momentum_rate * delta))
	
	# 2. Net Target Composition
	var raw_target = base_speed + ability_offset + duration_boost_offset + area_boost_offset - permanent_penalty
	
	# Apply 75% Stasis Floor Rule based on peak target
	var min_speed_floor = peak_target_speed * 0.75
	target_speed = max(min_speed_floor, raw_target)
	
	# 3. Dynamic Uniform Acceleration and Deceleration Blending
	if current_speed < target_speed:
		current_speed = move_toward(current_speed, target_speed, acceleration_rate * delta)
	else:
		current_speed = move_toward(current_speed, target_speed, deceleration_rate * delta)
		
	return snapped(current_speed, 0.01)

# ==========================================
# LAYER 1: ACTIVE ABILITIES (Overclock & Stasis)
# ==========================================

func apply_overclock(amount: float) -> void:
	ability_offset += amount
	_update_peak_target()

func apply_stasis(amount: float) -> void:
	ability_offset -= amount
	# Safeguard against dragging below the minimum allowed floor
	var min_allowed_offset = (peak_target_speed * 0.75) - (base_speed + duration_boost_offset + area_boost_offset - permanent_penalty)
	ability_offset = max(min_allowed_offset, ability_offset)

# ==========================================
# LAYER 2: TIME-BASED DURATION BOOSTS (Tunnels / Timed Boosts)
# ==========================================

## Called when entering a timed speed tunnel or picking up a timed duration boost item.
## Automatically revokes itself after the duration expires without breaking Overclock/Stasis.
func apply_duration_speed_boost(amount: float, duration: float) -> void:
	duration_boost_offset += amount
	_update_peak_target()
	
	# Spin up an independent SceneTree timer to revoke this specific boost cleanly
	var timer = get_tree().create_timer(duration)
	timer.timeout.connect(func(): _revoke_duration_boost(amount))
	

func _revoke_duration_boost(amount: float) -> void:
	duration_boost_offset -= amount
	# Target speed will dynamically and smoothly blend down via uniform deceleration

# ==========================================
# LAYER 3: AREA-BASED ZONES (Pads / Fields)
# ==========================================

## Called when the snake enters a permanent or state-based area boost zone.
func enter_speed_zone(amount: float) -> void:
	area_boost_offset += amount
	_update_peak_target()

## Called when the snake exits the area boost zone.
func exit_speed_zone(amount: float) -> void:
	area_boost_offset -= amount

# ==========================================
# LAYER 4: PERMANENT OBJECT PENALTIES (Destructibles)
# ==========================================

## Called permanently when driving through destructible objects.
func apply_destructible_penalty(amount: float) -> void:
	permanent_penalty += amount

# ==========================================
# HELPER: PEAK TARGET TRACKING
# ==========================================

func _update_peak_target() -> void:
	var calculated_peak = base_speed + ability_offset + duration_boost_offset + area_boost_offset - permanent_penalty
	peak_target_speed = max(peak_target_speed, calculated_peak)
