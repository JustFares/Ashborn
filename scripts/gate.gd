extends AnimatableBody2D

enum Condition { NONE, HAS_SWORD, HAS_ARMOR, BOSS_DEFEATED, SECRETS_COLLECTED }

@export var texture: Texture2D                       # empty = keeps the texture set in the scene
@export var start_open: bool = false

@export_group("Condition (opens by itself)")
@export var condition: Condition = Condition.NONE
@export var boss_id: String = ""                     # used by BOSS_DEFEATED, e.g. "boss2"
@export var secret_count_required: int = 9

@export_group("Event (boss fight, switches)")
@export var channel: String = ""

@export_group("Movement")
@export var open_offset: Vector2 = Vector2.ZERO      # ZERO = slides up by its own height
@export var move_time: float = 0.6
@export var custom_size: Vector2 = Vector2.ZERO      # ZERO = size of the texture

@onready var sprite: Sprite2D = $Sprite2D
@onready var shape_node: CollisionShape2D = $CollisionShape2D

var closed_position: Vector2
var is_open := false
var tween: Tween

func _ready() -> void:
	add_to_group("gates")
	add_to_group("stalactite")   # reset() is called when the player respawns
	sync_to_physics = true

	if texture != null:
		sprite.texture = texture

	var size: Vector2 = custom_size
	if size == Vector2.ZERO and sprite.texture != null:
		size = sprite.texture.get_size() * sprite.scale
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect

	if open_offset == Vector2.ZERO:
		open_offset = Vector2(0, -size.y)
	closed_position = position

	set_open(_initial_state(), true)

func _initial_state() -> bool:
	if GameData.is_gate_open(_gate_id()):
		return true   # it was opened once: it stays open
	if condition != Condition.NONE and _condition_met():
		return true
	return start_open

func _condition_met() -> bool:
	match condition:
		Condition.HAS_SWORD:
			return GameData.has_sword
		Condition.HAS_ARMOR:
			return GameData.has_new_armor
		Condition.BOSS_DEFEATED:
			return boss_id != "" and boss_id in GameData.defeated_bosses
		Condition.SECRETS_COLLECTED:
			return GameData.collected_secrets.size() >= secret_count_required
	return false

func _physics_process(_delta: float) -> void:
	if condition != Condition.NONE and not is_open and _condition_met():
		set_open(true)

func set_open(open: bool, instant: bool = false) -> void:
	is_open = open
	if not instant:
		GameData.remember_gate(_gate_id(), open)   # a real opening is remembered
	if tween != null:
		tween.kill()
	var target: Vector2 = closed_position + (open_offset if open else Vector2.ZERO)

	if instant:
		position = target
		shape_node.set_deferred("disabled", open)
		return

	if not open:
		shape_node.set_deferred("disabled", false)
	tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", target, move_time)
	if open:
		tween.tween_callback(func(): shape_node.set_deferred("disabled", true))

func set_channel_open(id: String, open: bool) -> void:
	if channel != "" and id == channel:
		set_open(open)

func reset() -> void:
	set_open(_initial_state(), true)

func _gate_id() -> String:
	return GameData.gold_id(self)   # scene + position in the scene: unique for each gate
