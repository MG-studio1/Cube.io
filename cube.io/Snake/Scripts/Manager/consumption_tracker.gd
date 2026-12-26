class_name ConsumptionTracker 
extends Node

var consmption_data: Dictionary = {
    "mass_synth": {
        "total_consumed": 0
    },
    "overclock": {
        "total_consumed": 0
    },
    "stasis": {
        "total_consumed": 0
    },
    "purge": {
        "total_consumed": 0
    },
    "overall": 0
}

func on_consumable_collected(consumable_name:String) -> void:
    if consmption_data.has(consumable_name):
        consmption_data[consumable_name]["total_consumed"] += 1
        consmption_data["overall"] += 1
    else:
        consmption_data[consumable_name] = {"total_consumed": 1}
        consmption_data["overall"] += 1