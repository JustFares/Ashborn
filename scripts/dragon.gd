extends Node2D

signal fight_started
signal died

enum BossState { IDLE, INTRO, ATTACKING, RESTING, DEAD }

@export_group("Scenes")
@export var fireball_scene: PackedScene
@export var warning_scene: PackedScene
@export var trophy_scene: PackedScene

@export_group("Music")
@export var boss_music: AudioStream      # plays during the fight, after the dialogue
@export var victory_music: AudioStream   # plays after his death, until the player leaves the level

@export_group("Stats")
@export var max_health: int = 30          # sword hits for 3 -> 10 hits
@export var rest_duration: float = 4.0
@export var aim_offset_y: float = -16.0   # aims at the player's center; raise if the player's origin is at the feet

@export_group("Dialogue")
@export var intro_lines: Array[String] = [
	"Halt, little knight.",
	"I am the Guardian of the Trials. No one may enter them.",
	"Only the one who defeats me may pass.",
	"Draw your sword. I will not hold back."
]

var health: int
var state: BossState = BossState.IDLE
var phase: int = 1
var vulnerable: bool = false
var intro_done: bool = false
var fight_id: int = 0   # incremented on reset/death: it cancels every running wait
var start_position: Vector2
var floor_y: float
var rest_y: float
var sky_y: float
var left_x: float
var right_x: float
var muzzle_base_x: float
var player: Node2D
var move_tween: Tween

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $hurtbox
@onready var muzzle: Marker2D = $Muzzle
@onready var arena_left: Marker2D = $ArenaLeft
@onready var arena_right: Marker2D = $ArenaRight
@onready var sky_point: Marker2D = $SkyPoint
@onready var intro_trigger: Area2D = $IntroTrigger
@onready var ui: CanvasLayer = $UI
@onready var health_bar: ProgressBar = $UI/HealthBar
@onready var dialogue_box: PanelContainer = $UI/DialogueBox
@onready var dialogue_label: Label = $UI/DialogueBox/DialogueLabel
@onready var rest_point: Marker2D = $RestPoint

func _ready() -> void:
	add_to_group("boss")
	start_position = global_position
	floor_y = arena_left.global_position.y
	sky_y = sky_point.global_position.y
	rest_y = rest_point.global_position.y
	left_x = minf(arena_left.global_position.x, arena_right.global_position.x)
	right_x = maxf(arena_left.global_position.x, arena_right.global_position.x)
	muzzle_base_x = muzzle.position.x
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.visible = false
	dialogue_box.visible = false
	GameData.style_dialogue_panel(dialogue_box, 760.0, 130.0, 40.0)
	dialogue_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82))
	intro_trigger.body_entered.connect(_on_intro_trigger_body_entered)

	# Dragon already killed in a previous visit: stay dead
	if GameData.dragon_defeated:
		state = BossState.DEAD
		visible = false
		ui.visible = false
		intro_trigger.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
		if not GameData.dragon_trophy_collected:
			_drop_trophy.call_deferred()
		# The level keeps its victory music (deferred: it must run after the scene's own music node)
		if victory_music != null:
			MusicManager.play_scene_music.call_deferred(victory_music, 0.5)
		return

	sprite.play("idle")


# ---------- Intro and start ----------

func _on_intro_trigger_body_entered(body: Node2D) -> void:
	if state != BossState.IDLE or not body.is_in_group("player"):
		return
	player = body
	state = BossState.INTRO
	intro_trigger.set_deferred("monitoring", false)
	if not intro_done:
		await _play_intro()
		intro_done = true
	_start_fight()
	get_tree().call_group("gates", "set_channel_open", "arena_entry", false)


func _play_intro() -> void:
	# Wait until the player is standing on the ground before freezing him
	while not player.is_on_floor():
		await get_tree().physics_frame
	_freeze_player(true)
	_face_player()
	dialogue_box.visible = true
	for line in intro_lines:
		dialogue_label.text = line
		dialogue_label.visible_ratio = 0.0
		var typing := create_tween()
		typing.tween_property(dialogue_label, "visible_ratio", 1.0, maxf(line.length() * 0.03, 0.1))
		# First press finishes the text, second press goes to the next line
		while true:
			await get_tree().process_frame
			if Input.is_action_just_pressed("interact"):   # Enter / Space
				if typing.is_running():
					typing.kill()
					dialogue_label.visible_ratio = 1.0
				else:
					break
	dialogue_box.visible = false
	_freeze_player(false)


func _freeze_player(frozen: bool) -> void:
	player.set_physics_process(not frozen)
	if frozen:
		player.velocity = Vector2.ZERO
		player.play_player_animation("idle")

func _start_fight() -> void:
	health_bar.visible = true
	if boss_music != null:
		MusicManager.play_temporary(boss_music, 0.5)   # starts after the dialogue
	fight_started.emit()
	_fight_loop()

# ---------- Main loop ----------

func _fight_loop() -> void:
	if not await _wait(0.8):
		return
	while true:
		state = BossState.ATTACKING
		var first := randi() % 2   # random order, but each cycle shows both attacks
		for i in 2:
			var ok: bool
			if (first + i) % 2 == 0:
				ok = await _attack_fireball_fan()
			else:
				ok = await _attack_fire_rain()
			if not ok:
				return
			if not await _wait(1.2 if phase == 1 else 0.7):
				return
		if not await _rest():
			return


# Returns false if the fight was cancelled (reset or death) while waiting
func _wait(seconds: float) -> bool:
	var id := fight_id
	await get_tree().create_timer(seconds).timeout
	return id == fight_id


func _face_player() -> void:
	var facing_right := player.global_position.x > global_position.x
	sprite.flip_h = facing_right   # the sprite is drawn facing left
	muzzle.position.x = absf(muzzle_base_x) * (1.0 if facing_right else -1.0)


func _aim_point() -> Vector2:
	return player.global_position + Vector2(0.0, aim_offset_y)


# ---------- Attacks ----------

func _attack_fireball_fan() -> bool:
	_face_player()
	sprite.play("attack")
	if not await _wait(0.6 if phase == 1 else 0.4):
		return false
	var count := 3 if phase == 1 else 5
	var spread := deg_to_rad(20.0)
	var base_dir := (_aim_point() - muzzle.global_position).normalized()
	for i in count:
		var offset := (i - (count - 1) / 2.0) * spread
		_spawn_fireball(muzzle.global_position, base_dir.rotated(offset), 230.0)
	if not await _wait(0.4):
		return false
	sprite.play("idle")
	return true


func _attack_fire_rain() -> bool:
	_face_player()
	sprite.play("attack")
	var count := 4 if phase == 1 else 6
	var warn_time := 0.8 if phase == 1 else 0.5
	var rain_speed := 450.0

	# One zone right under the player, the others spaced around him (always a gap to escape)
	var player_x := player.global_position.x
	var xs: Array[float] = [clampf(player_x, left_x, right_x)]
	var offsets: Array[float] = [-300.0, -200.0, -100.0, 100.0, 200.0, 300.0]
	offsets.shuffle()
	for i in count - 1:
		xs.append(clampf(player_x + offsets[i] + randf_range(-25.0, 25.0), left_x, right_x))

	for x in xs:
		var warning := warning_scene.instantiate() as Node2D
		get_parent().add_child(warning)
		warning.global_position = Vector2(x, floor_y)
		warning.add_to_group("boss_warning")
		var blink := warning.create_tween().set_loops()
		blink.tween_property(warning, "modulate:a", 0.3, 0.15)
		blink.tween_property(warning, "modulate:a", 1.0, 0.15)

	if not await _wait(warn_time):
		return false   # reset() / _die() already removed the warnings
	for x in xs:
		_spawn_fireball(Vector2(x, sky_y), Vector2.DOWN, rain_speed)
	# Warnings stay until the fire lands
	if not await _wait(maxf(floor_y - sky_y, 0.0) / rain_speed + 0.1):
		return false
	get_tree().call_group("boss_warning", "queue_free")
	sprite.play("idle")
	return true


func _spawn_fireball(pos: Vector2, dir: Vector2, speed: float) -> void:
	var fireball := fireball_scene.instantiate()
	get_parent().add_child(fireball)
	fireball.global_position = pos
	fireball.setup(dir, speed)


# ---------- Rest (the only moment the dragon can be hit) ----------

func _rest() -> bool:
	state = BossState.RESTING
	sprite.play("rest")
	_move_to_y(rest_y, 0.8)
	if not await _wait(0.8):
		return false
	vulnerable = true
	if not await _wait(rest_duration if phase == 1 else rest_duration - 1.0):
		return false
	vulnerable = false
	sprite.play("idle")
	_move_to_y(start_position.y, 0.8)
	return await _wait(0.8)


func _move_to_y(target_y: float, duration: float) -> void:
	if move_tween:
		move_tween.kill()
	move_tween = create_tween()
	move_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move_tween.tween_property(self, "global_position:y", target_y, duration)


# ---------- Damage (called by the player's sword: area.get_parent().take_damage(3)) ----------

func take_damage(amount: int) -> void:
	if state == BossState.DEAD:
		return
	if not vulnerable:
		_flash(Color(0.6, 0.6, 0.7))   # dull "clink": hitting him now does nothing
		return
	health = maxi(health - amount, 0)
	health_bar.value = health
	if phase == 1 and health * 2 <= max_health:
		phase = 2
		_flash(Color(3.0, 0.6, 0.6))   # red flash = phase 2
	else:
		_flash(Color(3.0, 3.0, 3.0))
	if health == 0:
		_die()


func _flash(color: Color) -> void:
	sprite.modulate = color
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)


func _die() -> void:
	state = BossState.DEAD
	fight_id += 1   # cancels the fight loop
	vulnerable = false
	GameData.dragon_defeated = true
	GameData.complete_objective(3)   # "Defeat the dragon"
	hurtbox.set_deferred("monitorable", false)
	ui.visible = false
	if move_tween:
		move_tween.kill()
	get_tree().call_group("boss_projectile", "queue_free")
	get_tree().call_group("boss_warning", "queue_free")
	sprite.play("rest")
	# Victory music: it becomes the music of the whole level, even after a death or a walk out of the arena
	if victory_music != null:
		MusicManager.play_scene_music(victory_music, 0.8)
	else:
		MusicManager.restore_scene_music(2.0)
	died.emit()
	var tween := create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 1.5)
	await tween.finished
	_drop_trophy()
	visible = false
	get_tree().call_group("gates", "set_channel_open", "arena_exit", true)


func _drop_trophy() -> void:
	if trophy_scene == null:
		return
	var trophy := trophy_scene.instantiate() as Node2D
	get_parent().add_child(trophy)
	trophy.global_position = Vector2(clampf(global_position.x, left_x, right_x), floor_y - 20.0)


# ---------- Called by the player's respawn(): get_tree().call_group("boss", "reset") ----------
func reset() -> void:
	if state == BossState.DEAD:
		return
	fight_id += 1   # cancels the fight loop
	if move_tween:
		move_tween.kill()
	get_tree().call_group("boss_projectile", "queue_free")
	get_tree().call_group("boss_warning", "queue_free")
	state = BossState.IDLE
	vulnerable = false
	phase = 1
	health = max_health
	health_bar.value = health
	health_bar.visible = false
	global_position = start_position
	sprite.modulate = Color.WHITE
	sprite.play("idle")
	intro_trigger.set_deferred("monitoring", true)   # re-arm: the fight restarts when the player walks back in
	MusicManager.restore_scene_music(1.0)   # back to the cave music after a death
