class_name SpawnItem extends Resource

@export_category("Item Configuration")
@export var item_scene: PackedScene
@export var spawn_weight: float = 10.0  # The higher the weight, the more likely it is to be chosen.
