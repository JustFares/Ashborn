extends CharacterBody2D

@onready var jumping: AudioStreamPlayer2D = $jumping


var max_health = 1
var health = 1
var hearts_list : Array[TextureRect]
var has_new_armor = false
var dead = false
var has_sword = false

const MAX_AIR_JUMPS = 1
const DOUBLE_JUMP = -280.0
const INVINCIBLE_TIME = 1.0
var invincible := false
const speed = 130.0
const jump = -300.0
const ACCELERATION = 1300.0
const FRICTION = 1600.0
const AIR_ACCELERATION = 900.0
const AIR_FRICTION = 350.0
const COYOTE_TIME = 0.10
const JUMP_BUFFER = 0.10
const JUMP_CUT = 0.4
const MIN_JUMP_TIME = 0.08
const RISE_GRAVITY_MULT = 1.0
const FALL_GRAVITY_MULT = 1.15
const MAX_FALL_SPEED = 400.0

# ---------- Game juice (all the feel is tuned here) ----------
const SQUASH_STIFFNESS = 360.0       # higher = snappier recovery
const SQUASH_DAMPING = 16.0          # lower = more wobble
const JUMP_STRETCH = 0.18            # tall and thin on take-off
const LAND_SQUASH_MIN = 0.08         # wide and short on a small landing
const LAND_SQUASH_MAX = 0.22         # ...and on a long fall
const LAND_MIN_SPEED = 120.0         # below this fall speed: no landing effect
const LAND_SHAKE_MAX = 2.0
const HURT_SHAKE = 3.0
const DEATH_SHAKE = 5.0
const HURT_HIT_STOP = 0.06
const SWORD_HIT_STOP = 0.05
const SWORD_SHAKE = 1.5
const DUST_COLOR := Color(0.85, 0.8, 0.7)
const HURT_COLOR := Color(1.0, 0.35, 0.35)

@export var feet_offset := Vector2(0, 14)   # where the dust appears, relative to the player's origin

var squash := 0.0
var squash_vel := 0.0
var base_scale := Vector2.ONE
var sprite_base_y := 0.0
var was_on_floor := false

var jump_time := 0.0
var is_jump_rising := false
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var air_jumps_left := 0
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sword_animation: AnimationPlayer = $SwordPivot/Sword/AnimationPlayer
@onready var sword_pivot: Node2D = $SwordPivot
@onready var hitbox: Area2D = $SwordPivot/Sword/hitbox
@onready var sword: AudioStreamPlayer2D = $SwordPivot/Sword/Sword
@onready var coins_label: Label = $health_bar/CoinsLabel
@export var show_hud: bool = true
@export var wings_scene: PackedScene
@export var wings_offset := Vector2(0, -8)   # where the wings appear relative to the player's origin

func _ready() -> void:
	GameData.coins_changed.connect(update_coins_label)
	has_new_armor = GameData.has_new_armor
	if has_new_armor:
		max_health = 3
		health = 3
	else:
		max_health = 1
		health = 1
	if GameData.hard_mode:
		max_health = 1
		health = 1
	hitbox.monitoring = false
	var hearts_parent = $health_bar/HBoxContainer
	update_coins_label()
	$health_bar.visible = show_hud
	for child in hearts_parent.get_children():
		hearts_list.append(child)
	update_heart_display()
	has_sword = GameData.has_sword
	$SwordPivot/Sword.visible = has_sword
	base_scale = Vector2(1, 1) if has_new_armor else Vector2(0.25, 0.25)
	sprite_base_y = animated_sprite.position.y
	_unlock_travel.call_deferred()

	# Atmosphere: light, shadow and dust only in scenes that are dark (they have a CanvasModulate)
	var dark_scene := get_tree().current_scene.find_child("CanvasModulate", true, false) != null
	for node_name in ["PlayerLight", "Shadow", "PlayerDust"]:
		var n := get_node_or_null(node_name)
		if n != null:
			n.visible = dark_scene

	_apply_house_return.call_deferred()
	_apply_checkpoint_spawn.call_deferred()
	_apply_teleport_arrival.call_deferred()

func _apply_teleport_arrival() -> void:
	if not GameData.teleport_arrival:
		return
	GameData.teleport_arrival = false
	# Without this, dying right after a teleport would send the player to a checkpoint of ANOTHER scene
	GameData.checkpoint_pos = global_position
	GameData.checkpoint_scene = get_tree().current_scene.scene_file_path


func _apply_house_return() -> void:
	if not GameData.returning_from_house:
		return
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != GameData.return_scene:
		return
	global_position = GameData.return_position
	velocity = Vector2.ZERO
	GameData.returning_from_house = false


func _physics_process(delta: float) -> void:
	_update_squash(delta)

	if dead:
		velocity += get_gravity() * delta 
		move_and_slide()
		return
	# Coins
	update_coins_label()

	# Add the gravity (lighter going up, heavier going down)
	if not is_on_floor():
		var mult := RISE_GRAVITY_MULT if velocity.y < 0.0 else FALL_GRAVITY_MULT
		velocity += get_gravity() * mult * delta
		velocity.y = min(velocity.y, MAX_FALL_SPEED)

	# Handle jump (coyote time + jump buffer)
	if is_on_floor():
		coyote_timer = COYOTE_TIME
		air_jumps_left = MAX_AIR_JUMPS if GameData.has_double_jump else 0
	else:
		coyote_timer = max(coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER
	else:
		jump_buffer_timer = max(jump_buffer_timer - delta, 0.0)

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump
		_play_varied(jumping)
		_squash_impulse(-JUMP_STRETCH)
		Juice.spawn_burst(global_position + feet_offset, DUST_COLOR, 5, 45.0)
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		is_jump_rising = true
		jump_time = 0.0
	elif Input.is_action_just_pressed("jump") and air_jumps_left > 0:
		# Double jump (unlocked at the old man's house)
		air_jumps_left -= 1
		velocity.y = DOUBLE_JUMP
		_play_varied(jumping)
		_squash_impulse(-JUMP_STRETCH)
		jump_buffer_timer = 0.0
		is_jump_rising = true
		jump_time = 0.0
		_spawn_wings()

	# Releasing early = short hop
		# Hold = full jump, release = shorter hop (never below the minimum)
	if is_jump_rising:
		jump_time += delta
		if velocity.y >= 0.0:
			is_jump_rising = false
		elif not Input.is_action_pressed("jump") and jump_time >= MIN_JUMP_TIME:
			velocity.y *= JUMP_CUT
			is_jump_rising = false

	# get the movement direcitio
	var direction := Input.get_axis("move_left", "move_right")
	
	if direction >0:
		animated_sprite.flip_h = false
		sword_pivot.scale.x = 1
	elif direction <0:
		animated_sprite.flip_h = true
		sword_pivot.scale.x = -1
	
	
	
	#play animations
	if animated_sprite.animation != "hit" and animated_sprite.animation != "hit_damaged":
		if is_on_floor():
			if direction == 0:
				play_player_animation("idle")
			else:
				play_player_animation("run")
		else:
			play_player_animation("jump")
	
	#apply the movement
	if direction != 0.0:
		var accel := ACCELERATION if is_on_floor() else AIR_ACCELERATION
		velocity.x = move_toward(velocity.x, direction * speed, accel * delta)
	else:
		var fric := FRICTION if is_on_floor() else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	var fall_speed := velocity.y   # speed just before touching the ground
	move_and_slide()

	# Landing effect
	if is_on_floor() and not was_on_floor and fall_speed > LAND_MIN_SPEED:
		_on_land(fall_speed)
	was_on_floor = is_on_floor()

# SWORD
	if has_sword and Input.is_action_just_pressed("attack") and not sword_animation.is_playing():
		_play_varied(sword)
		sword_animation.play("attack")


# ---------- Game juice ----------

# Kick the spring. Positive = squash (wide, short); negative = stretch (tall, thin)
func _squash_impulse(amount: float) -> void:
	squash = amount
	squash_vel = 0.0


# Spring that writes the final scale of the sprite every frame
func _update_squash(delta: float) -> void:
	var force := -SQUASH_STIFFNESS * squash - SQUASH_DAMPING * squash_vel
	squash_vel += force * delta
	squash += squash_vel * delta

	animated_sprite.scale = Vector2(base_scale.x * (1.0 + squash), base_scale.y * (1.0 - squash))

	# Keep the feet on the ground while the sprite shrinks / grows around its center
	var half_height := 0.0
	if animated_sprite.sprite_frames != null:
		var tex := animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame)
		if tex != null:
			half_height = tex.get_height() * base_scale.y * 0.5
	animated_sprite.position.y = sprite_base_y + half_height * squash


func _on_land(fall_speed: float) -> void:
	var t := clampf((fall_speed - LAND_MIN_SPEED) / (MAX_FALL_SPEED - LAND_MIN_SPEED), 0.0, 1.0)
	_squash_impulse(lerpf(LAND_SQUASH_MIN, LAND_SQUASH_MAX, t))
	Juice.spawn_burst(global_position + feet_offset, DUST_COLOR, int(lerpf(4.0, 10.0, t)), 55.0)
	if t > 0.5:
		Juice.add_shake(lerpf(0.0, LAND_SHAKE_MAX, t))   # a small step does not shake, a long fall does


# Small random pitch so the same sound never repeats identically
func _play_varied(sound, low: float = 0.92, high: float = 1.09) -> void:
	if sound == null:
		return
	sound.pitch_scale = randf_range(low, high)
	sound.play()


func _spawn_wings() -> void:
	if wings_scene == null:
		return
	var wings := wings_scene.instantiate() as Node2D
	add_child(wings)   # child of the player: it follows him everywhere
	wings.position = wings_offset
#sword
func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.name == "hurtbox" :
		area.get_parent().take_damage(3)
		Juice.hit_stop(SWORD_HIT_STOP)
		Juice.add_shake(SWORD_SHAKE)


func die():
	dead = true
	velocity.y = -250
	Juice.add_shake(DEATH_SHAKE)
	Juice.spawn_burst(global_position, HURT_COLOR, 22, 150.0)
	play_player_animation("death")
	$DeathFade/AnimationPlayer.play("fade_out")
	await animated_sprite.animation_finished
	await $DeathFade/AnimationPlayer.animation_finished
	respawn()

func respawn():
	global_position = GameData.checkpoint_pos
	velocity = Vector2.ZERO
	
	health = max_health
	update_heart_display()
	
	dead = false
	start_invincibility()
	play_player_animation("idle")
	_squash_impulse(-0.25)   # pop-in
	Juice.spawn_burst(global_position, Color.WHITE, 12, 90.0)
	
	# Everything that must reload after a death (stalactites, boss)
	get_tree().call_group("stalactite", "reset")
	get_tree().call_group("boss", "reset")
	
	$DeathFade/AnimationPlayer.play_backwards("fade_out")
	
func take_damage(amount):
	if health <= 0 or invincible or dead:
		return
	health -= amount
	_play_varied($hurt)
	Juice.add_shake(HURT_SHAKE)
	Juice.spawn_burst(global_position, HURT_COLOR, 14, 120.0)
	play_player_animation("hit")
	update_heart_display()
	if health <= 0:
		die()
	else:
		Juice.hit_stop(HURT_HIT_STOP)
		start_invincibility()

func start_invincibility() -> void:
	invincible = true
	var blink := create_tween().set_loops(int(INVINCIBLE_TIME / 0.1))
	blink.tween_property(animated_sprite, "modulate:a", 0.3, 0.05)
	blink.tween_property(animated_sprite, "modulate:a", 1.0, 0.05)
	await get_tree().create_timer(INVINCIBLE_TIME).timeout
	invincible = false
	animated_sprite.modulate.a = 1.0

func update_heart_display():
	for i in range(hearts_list.size()):
		hearts_list[i].visible = i < health
	#heart beat animation
	if health == 1:
		hearts_list[0].get_child(0).play("booming")
	elif health > 1:
		hearts_list[0].get_child(0).play("idle")



func heal(amount):
	health = min(health + amount, max_health)
	update_heart_display()


func update_coins_label():
	coins_label.text = str(GameData.coins) 


func play_player_animation(animation_name):
	# The final scale is applied every frame by _update_squash()
	if has_new_armor:
		base_scale = Vector2(1, 1)
		animated_sprite.play(animation_name)
	else:
		base_scale = Vector2(0.25, 0.25)
		animated_sprite.play(animation_name + "_damaged")


func _on_animated_sprite_2d_animation_finished() -> void:
	if animated_sprite.animation == "hit" or animated_sprite.animation == "hit_damaged":
		var direction := Input.get_axis("move_left", "move_right")
		
		if not is_on_floor():
			play_player_animation("jump")
		elif direction == 0:
			play_player_animation("idle")
		else:
			play_player_animation("run")


func _apply_checkpoint_spawn() -> void:
	if not GameData.spawn_at_checkpoint:
		return
	GameData.spawn_at_checkpoint = false
	global_position = GameData.checkpoint_pos
	velocity = Vector2.ZERO
	$Camera2D.reset_smoothing()   # no camera sliding across the level

# Entering a level unlocks it in the Travel menu
func _unlock_travel() -> void:
	var scene := get_tree().current_scene
	if scene != null:
		GameData.mark_scene_completed(scene.scene_file_path)
