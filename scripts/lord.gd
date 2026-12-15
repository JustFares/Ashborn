extends Node2D

signal fight_started
signal died

enum BossState { IDLE, INTRO, ATTACKING, RESTING, DEAD }
enum Attack { WAVES, JUMP_COLUMNS, RADIAL, ZONES }

# Animation names in the AnimatedSprite2D (change them here if yours are different)
const ANIM_IDLE := &"idle"
const ANIM_REST := &"rest"
const ANIM_SLAM := &"slam"
const ANIM_JUMP := &"jump"
const ANIM_CHARGE := &"charge"
const COLUMN_SLOTS := 6

@export var boss_id: String = "boss2"

@export_group("Music")
@export var boss_music: AudioStream      # plays during the fight, after the dialogue

@export_group("Scenes")
@export var wave_scene: PackedScene
@export var column_scene: PackedScene
@export var explosion_scene: PackedScene
@export var fireball_scene: PackedScene
@export var warning_scene: PackedScene

@export_group("Stats")
@export var max_health: int = 45          # sword hits for 3 -> 15 hits
@export var rest_duration: float = 4.0
@export var zone_radius: float = 40.0     # must match the CircleShape2D radius of Explosion.tscn
@export var boss_explosion_scale: float = 1.6
@export var column_warning_size: Vector2 = Vector2(36.0, 250.0)

@export_group("Animation frames")
# Godot counts frames from 0, Aseprite from 1. If an effect appears one frame late, subtract 1.
@export var slam_impact_frame: int = 20
@export var jump_impact_frame: int = 6
@export var charge_explosion_frame: int = 7

@export_group("Dialogue")
@export var advance_action: StringName = &"interact"
@export var intro_lines: Array[String] = [
	"Varek: So you made it through the guardian's cave. I was told you might.",
	"Knight: Varek! You burned my castle. Where is the princess?",
	"Varek: I took your castle, knight. I will not deny it. But the princess? I never touched her.",
	"Knight: Liar!",
	"Varek: ...Tell me, who told you I had her?",
	"Knight: Enough talking. Draw your sword!",
	"Varek: Very well. Show me what you're made of."
]

@export_group("Debug")
@export_enum("Random:-1", "Waves:0", "Jump Columns:1", "Radial:2", "Zones:3") var debug_attack: int = -1

var health: int
var state: BossState = BossState.IDLE
var phase: int = 1
var vulnerable: bool = false
var intro_done: bool = false
var fight_id: int = 0   # incremented on reset/death: it cancels every running wait
var last_attack: int = -1
var contact_active: bool = true   # false while the knight is in the air during his jump
var floor_y: float
var left_x: float
var right_x: float
var player: Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var contact_zone: Area2D = $ContactZone
@onready var hurtbox: Area2D = $hurtbox
@onready var core_point: Marker2D = $CorePoint
@onready var wave_spawn: Marker2D = $WaveSpawn
@onready var arena_left: Marker2D = $ArenaLeft
@onready var arena_right: Marker2D = $ArenaRight
@onready var intro_trigger: Area2D = $IntroTrigger
@onready var ui: CanvasLayer = $UI
@onready var health_bar: ProgressBar = $UI/HealthBar
@onready var dialogue_box: PanelContainer = $UI/DialogueBox
@onready var dialogue_label: Label = $UI/DialogueBox/DialogueLabel


func _ready() -> void:
	add_to_group("boss")
	floor_y = arena_left.global_position.y
	left_x = minf(arena_left.global_position.x, arena_right.global_position.x)
	right_x = maxf(arena_left.global_position.x, arena_right.global_position.x)
	if GameData.hard_mode:
		max_health = int(max_health * 1.5)
		phase = 2   # starts directly in the aggressive phase
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.visible = false
	dialogue_box.visible = false
	GameData.style_dialogue_panel(dialogue_box, 760.0, 130.0, 40.0)
	dialogue_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82))
	intro_trigger.body_entered.connect(_on_intro_trigger_body_entered)

	# Already killed in a previous visit: stay dead
	if GameData.lord_defeated:
		if not boss_id in GameData.defeated_bosses:
			GameData.defeated_bosses.append(boss_id)   # keeps the end gate open
		state = BossState.DEAD
		visible = false
		ui.visible = false
		intro_trigger.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
		return

	sprite.play(ANIM_IDLE)


# ---------- Intro and start (same as the dragon) ----------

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


func _play_intro() -> void:
	while not player.is_on_floor():
		await get_tree().physics_frame
	_freeze_player(true)
	dialogue_box.visible = true
	for line in intro_lines:
		dialogue_label.text = line
		dialogue_label.visible_ratio = 0.0
		var typing := create_tween()
		typing.tween_property(dialogue_label, "visible_ratio", 1.0, maxf(line.length() * 0.03, 0.1))
		# First press finishes the text, second press goes to the next line
		while true:
			await get_tree().process_frame
			if Input.is_action_just_pressed(advance_action):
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
	get_tree().call_group("gates", "set_channel_open", "arena_entry", false)   # closes the start gate
	if boss_music != null:
		MusicManager.play_temporary(boss_music, 0.5)   # starts after the dialogue
	fight_started.emit()
	_fight_loop()
# ---------- Main loop ----------

func _fight_loop() -> void:
	if not await _wait(0.8):
		return
	var attacks_since_rest := 0
	while true:
		state = BossState.ATTACKING
		var attack := _pick_attack()
		last_attack = attack
		var ok := false
		match attack:
			Attack.WAVES:
				ok = await _attack_waves()
			Attack.JUMP_COLUMNS:
				ok = await _attack_jump_columns()
			Attack.RADIAL:
				ok = await _attack_radial()
			Attack.ZONES:
				ok = await _attack_zones()
		if not ok:
			return
		attacks_since_rest += 1
		var heavy := attack == Attack.JUMP_COLUMNS or attack == Attack.ZONES
		if heavy or attacks_since_rest >= 3:
			attacks_since_rest = 0
			if not await _wait(0.6):
				return
			if not await _rest():
				return
		elif not await _wait(1.0 if phase == 1 else 0.6):
			return


func _pick_attack() -> int:
	if debug_attack >= 0:
		return debug_attack
	var options: Array[int] = [Attack.WAVES, Attack.JUMP_COLUMNS, Attack.RADIAL, Attack.ZONES]
	options.erase(last_attack)   # never the same attack twice in a row
	var pick: int = options.pick_random()
	return pick


# ---------- Waiting helpers (all return false if the fight was cancelled) ----------

func _wait(seconds: float) -> bool:
	var id := fight_id
	await get_tree().create_timer(seconds).timeout
	return id == fight_id


# Waits until the current animation reaches `target` (frame index shown in the Godot inspector)
func _wait_frame(target: int) -> bool:
	var id := fight_id
	while sprite.frame < target and sprite.is_playing():
		await get_tree().process_frame
		if id != fight_id:
			return false
	return id == fight_id


func _wait_anim_end() -> bool:
	var id := fight_id
	while sprite.is_playing():
		await get_tree().process_frame
		if id != fight_id:
			return false
	return id == fight_id


# ---------- Attack A: ground slam and fire waves ----------

func _attack_waves() -> bool:
	sprite.play(ANIM_SLAM)
	if not await _wait_frame(slam_impact_frame):
		return false
	var count := 4 if phase == 1 else 5
	var interval := 1.3 if phase == 1 else 1.05
	_wave_sequence(count, interval)   # runs by itself while the knight finishes his animation
	if not await _wait_anim_end():
		return false
	sprite.play(ANIM_IDLE)
	return await _wait(maxf(interval * (count - 1) - 0.5, 0.0))


func _wave_sequence(count: int, interval: float) -> void:
	var id := fight_id
	for i in count:
		if id != fight_id:
			return
		_spawn_wave()
		if i < count - 1:
			await get_tree().create_timer(interval).timeout


func _spawn_wave() -> void:
	var wave := wave_scene.instantiate()
	get_parent().add_child(wave)
	wave.global_position = Vector2(wave_spawn.global_position.x, floor_y)
	var speed := 200.0 if phase == 1 else 230.0
	var distance: float = wave.global_position.x - (left_x - 40.0)
	wave.launch(Vector2.LEFT * speed, distance / speed)


# ---------- Attack B: jump and fire columns ----------

func _attack_jump_columns() -> bool:
	var used: Array[int] = []
	var first := _pick_slots(3, used)
	var warnings := _show_column_warnings(first)
	if not await _wait(0.5):   # the player sees the red bars before the knight even jumps
		return false
	contact_active = false   # he is in the air: nothing to touch on the ground
	sprite.play(ANIM_JUMP)
	if not await _wait_frame(jump_impact_frame):
		return false
	contact_active = true
	_spawn_columns(first, warnings)
	if phase == 2:
		var second := _pick_slots(3, used)   # the slots left free by the first volley
		warnings = _show_column_warnings(second)
		if not await _wait(0.8):
			return false
		_spawn_columns(second, warnings)
	if not await _wait_anim_end():
		return false
	sprite.play(ANIM_IDLE)
	return true


func _column_x(slot: int) -> float:
	var from_x := left_x + 24.0
	var to_x := minf(right_x - 24.0, global_position.x - 60.0)   # never right on top of the boss
	return lerpf(from_x, to_x, float(slot) / float(COLUMN_SLOTS - 1))


func _pick_slots(count: int, used: Array[int]) -> Array[int]:
	var pool: Array[int] = []
	for i in COLUMN_SLOTS:
		if not used.has(i):
			pool.append(i)
	pool.shuffle()
	var picked: Array[int] = []
	for i in mini(count, pool.size()):
		picked.append(pool[i])
		used.append(pool[i])
	return picked


func _show_column_warnings(slots: Array[int]) -> Array[Node2D]:
	var list: Array[Node2D] = []
	for slot in slots:
		var warning := warning_scene.instantiate() as Node2D
		get_parent().add_child(warning)
		warning.global_position = Vector2(_column_x(slot), floor_y)
		warning.setup_rect(column_warning_size)
		list.append(warning)
	return list


func _spawn_columns(slots: Array[int], warnings: Array[Node2D]) -> void:
	for warning in warnings:
		warning.queue_free()
	for slot in slots:
		var column := column_scene.instantiate() as Node2D
		get_parent().add_child(column)
		column.global_position = Vector2(_column_x(slot), floor_y)


# ---------- Attack C: charge, explosion and radial fireballs ----------

func _attack_radial() -> bool:
	sprite.play(ANIM_CHARGE)
	if not await _wait_frame(charge_explosion_frame):
		return false
	_spawn_explosion(core_point.global_position, boss_explosion_scale)
	var count := 12 if phase == 1 else 14
	var step := TAU / count
	_fire_ring(count, randf() * step)
	if phase == 2:
		if not await _wait(0.6):
			return false
		_fire_ring(count, randf() * step)
	if not await _wait_anim_end():
		return false
	sprite.play(ANIM_IDLE)
	return true


func _fire_ring(count: int, angle_offset: float) -> void:
	var speed := 150.0 if phase == 1 else 165.0
	for i in count:
		var angle := angle_offset + TAU * i / count
		_spawn_fireball(core_point.global_position, Vector2.from_angle(angle), speed)


func _spawn_fireball(pos: Vector2, dir: Vector2, speed: float) -> void:
	var fireball := fireball_scene.instantiate()
	get_parent().add_child(fireball)
	fireball.global_position = pos
	fireball.setup(dir, speed)


# ---------- Attack D: long charge, red zones and synchronized explosions ----------

func _attack_zones() -> bool:
	var points := _pick_zone_points(3 if phase == 1 else 4)
	var warnings: Array[Node2D] = []
	for p in points:
		var warning := warning_scene.instantiate() as Node2D
		get_parent().add_child(warning)
		warning.global_position = p
		warning.setup_circle(zone_radius)
		warnings.append(warning)

	sprite.play(ANIM_CHARGE)
	if not await _wait_frame(charge_explosion_frame - 1):
		return false
	sprite.pause()   # holds the pose with the raised sword: this is the longer charge
	if not await _wait(1.4 if phase == 1 else 0.9):
		return false
	sprite.play()    # resumes the animation: next frame is the explosion
	if not await _wait_frame(charge_explosion_frame):
		return false

	_spawn_explosion(core_point.global_position, boss_explosion_scale)
	for warning in warnings:
		warning.queue_free()
	for p in points:
		_spawn_explosion(p, 1.0)   # exactly where the circles were

	if not await _wait_anim_end():
		return false
	sprite.play(ANIM_IDLE)
	return true


func _pick_zone_points(count: int) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var min_x := left_x + zone_radius
	var max_x := right_x - zone_radius
	var y := floor_y - zone_radius * 0.5
	# One zone right under the player, the others spread out (there is always room to escape)
	points.append(Vector2(clampf(player.global_position.x, min_x, max_x), y))
	var tries := 0
	while points.size() < count and tries < 60:
		tries += 1
		var candidate := Vector2(randf_range(min_x, max_x), y)
		var free := true
		for q in points:
			if absf(q.x - candidate.x) < zone_radius * 2.0 + 24.0:
				free = false
		if free:
			points.append(candidate)
	return points


func _spawn_explosion(pos: Vector2, scale_factor: float) -> void:
	var explosion := explosion_scene.instantiate() as Node2D
	get_parent().add_child(explosion)
	explosion.global_position = pos
	explosion.scale = Vector2.ONE * scale_factor


# ---------- Rest (the only moment the boss can be hit) ----------

func _rest() -> bool:
	state = BossState.RESTING
	sprite.play(ANIM_REST)
	if not await _wait(0.3):
		return false
	vulnerable = true
	var ok := await _wait(rest_duration if phase == 1 else rest_duration - 1.0)
	vulnerable = false
	if not ok:
		return false
	sprite.play(ANIM_IDLE)
	return await _wait(0.5)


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
	GameData.lord_defeated = true
	if not boss_id in GameData.defeated_bosses:
		GameData.defeated_bosses.append(boss_id)   # the end gate opens by itself
	GameData.complete_objective(6)   
	hurtbox.set_deferred("monitorable", false)
	ui.visible = false
	get_tree().call_group("boss_projectile", "queue_free")
	get_tree().call_group("boss_warning", "queue_free")
	sprite.play(ANIM_REST)
	MusicManager.restore_scene_music(2.0)   # the castle music comes back slowly (no victory music here)
	died.emit()
	var tween := create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 1.5)
	await tween.finished
	visible = false

# ---------- Called by the player's respawn(): get_tree().call_group("boss", "reset") ----------

func reset() -> void:
	if state == BossState.DEAD:
		return
	fight_id += 1   # cancels the fight loop
	get_tree().call_group("boss_projectile", "queue_free")
	get_tree().call_group("boss_warning", "queue_free")
	state = BossState.IDLE
	vulnerable = false
	phase = 2 if GameData.hard_mode else 1
	last_attack = -1
	health = max_health
	health_bar.value = health
	health_bar.visible = false
	sprite.modulate = Color.WHITE
	sprite.play(ANIM_IDLE)
	intro_trigger.set_deferred("monitoring", true)   # re-arm: the fight restarts when the player walks back in
	contact_active = true
	MusicManager.restore_scene_music(1.0)   # back to the castle music after a death

# Touching the boss hurts, except while he is resting (or dead / not fighting yet)
func _physics_process(_delta: float) -> void:
	if state != BossState.ATTACKING or not contact_active:
		return
	for body in contact_zone.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(1)
