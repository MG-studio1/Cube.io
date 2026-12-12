class_name LengthTrackerComponent
extends Node

signal length_updated(new_length: float, segment_count: int)
signal mass_updated(new_mass_grams: float, segment_count: int)
signal peaks_updated(highest_length: float, lowest_length: float)

@export_group("Metric Rates")
@export var length_per_segment: float = 0.5
@export var mass_per_segment: float = 50.0 # Grams per unit (body segments + head)

var segment_count: int = 0
var current_length: float = 0.0
var current_mass_grams: float = 0.0
var highest_length: float = 0.0
var lowest_length: float = 0.0

func initialize(starting_segments: int) -> void:
	segment_count = max(0, starting_segments)
	_recalculate_metrics(true)

func on_segments_added(amount: int = 1) -> void:
	if amount <= 0:
		return
	segment_count += amount
	_recalculate_metrics(false)

func on_segments_removed(amount: int = 1) -> void:
	if amount <= 0:
		return
	segment_count = max(0, segment_count - amount)
	_recalculate_metrics(false)

func set_segment_count(new_count: int) -> void:
	segment_count = max(0, new_count)
	_recalculate_metrics(false)

func get_mass_kg() -> float:
	return current_mass_grams / 1000.0

func _recalculate_metrics(is_initial: bool) -> void:
	var total_units := segment_count + 1 # Body segments + head (50g each)
	current_length = total_units * length_per_segment
	current_mass_grams = total_units * mass_per_segment
	
	if is_initial:
		highest_length = current_length
		lowest_length = current_length
	else:
		if current_length > highest_length:
			highest_length = current_length
		if current_length < lowest_length:
			lowest_length = current_length
	
	length_updated.emit(current_length, segment_count)
	mass_updated.emit(current_mass_grams, segment_count)
	peaks_updated.emit(highest_length, lowest_length)
