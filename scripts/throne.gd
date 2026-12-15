extends Node2D

signal opened

@export var lord: Node                      # the Lord node: the throne wakes up when he dies
@export var sealed_passage: TileMapLayer    # the solid tiles hiding the stairs
@export var hits_needed: int = 3
@export var slide_distance: float = -64.0   # how far the throne slides (negative = to the left)
@export var hit_sound: AudioStream
@export var open_sound: AudioStream
@export var rumble_strength: float = 10.0   # peak strength of the shaking after the 3rd hit
@export var rumble_duration: float = 3.0    # how long the screen keeps shaking

var active: bool = false
var is_open: bool = false
var hits: int = 0
var last_hit_msec: int = 0
var pulse_tween: Tween
var sprite_base_x: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var solid_shape: CollisionShape2D = get_node_or_null("Solid/CollisionShape2D") as CollisionShape2D


func _ready() -> void:
	sprite_base_x = sprite.position.x   # the shake happens around the position you chose in the editor
	if GameData.throne_opened:
		_set_open_instantly.call_deferred()
		return
	if GameData.lord_defeated:
		_wake_up()
	elif lord != null:
		lord.connect("died", _on_lord_died)


func _on_lord_died() -> void:
	await get_tree().create_timer(2.5).timeout   # a moment of silence first
	_wake_up()


# The throne starts to glow softly and drops a bit of dust: the hint
func _wake_up() -> void:
	active = true
	pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(sprite, "modulate", Color(1.5, 1.35, 1.0), 0.9).set_trans(Tween.TRANS_SINE)
	pulse_tween.tween_property(sprite, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)
	pulse_tween.tween_callback(_dust.bind(3))


# Called by the player's sword: area.get_parent().take_damage(3)
func take_damage(_amount: int) -> void:
	if not active or is_open:
		return
	var now := Time.get_ticks_msec()
	if now - last_hit_msec < 300:   # one sword swing = one hit
		return
	last_hit_msec = now
	hits += 1
	_play(hit_sound)
	_shake_camera(2.0 + hits * 2.0, 0.25)
	_dust(6 * hits)
	var jitter := create_tween()
	jitter.tween_property(sprite, "position:x", sprite_base_x + 3.0, 0.04)
	jitter.tween_property(sprite, "position:x", sprite_base_x - 3.0, 0.04)
	jitter.tween_property(sprite, "position:x", sprite_base_x, 0.04)
	if hits >= hits_needed:
		_open()


func _open() -> void:
	is_open = true
	active = false
	if pulse_tween:
		pulse_tween.kill()
	sprite.modulate = Color.WHITE
	_disable_solid()   # the throne no longer blocks the way
	GameData.throne_opened = true
	GameData.save_game()
	_play(open_sound)
	_rumble()   # the whole screen shakes while the throne slides
	_dust(30)
	var slide := create_tween()
	slide.tween_property(self, "position:x", position.x + slide_distance, 1.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.7).timeout
	_shake_camera(rumble_strength * 1.3, 0.5)   # a last heavy thud when the passage appears
	if sealed_passage != null:
		sealed_passage.open()
	opened.emit()

# Shaking that builds up fast, then slowly fades out, with dust falling from time to time
func _rumble() -> void:
	var steps := maxi(int(rumble_duration / 0.1), 1)
	for i in steps:
		var t := float(i) / steps
		var strength := rumble_strength * (t / 0.25) if t < 0.25 else rumble_strength * (1.0 - t)
		Juice.add_shake(maxf(strength, 1.0))
		if i % 5 == 0:
			_dust(8)
		await get_tree().create_timer(0.1).timeout

func _set_open_instantly() -> void:
	is_open = true
	position.x += slide_distance
	_disable_solid()
	if sealed_passage != null:
		sealed_passage.open(true)


func _disable_solid() -> void:
	if solid_shape != null:
		solid_shape.set_deferred("disabled", true)


func _shake_camera(strength: float, _duration: float) -> void:
	Juice.add_shake(strength)


func _dust(amount: int) -> void:
	var p := CPUParticles2D.new()
	get_parent().add_child(p)
	p.global_position = global_position
	p.one_shot = true
	p.amount = amount
	p.lifetime = 1.1
	p.explosiveness = 0.9
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2(0.0, 120.0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(24.0, 2.0)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.7, 0.65, 0.55, 0.9))
	gradient.set_color(1, Color(0.7, 0.65, 0.55, 0.0))
	p.color_ramp = gradient
	p.emitting = true
	p.finished.connect(p.queue_free)


func _play(stream: AudioStream) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	get_tree().current_scene.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
