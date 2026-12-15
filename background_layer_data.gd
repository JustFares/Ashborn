class_name BackgroundLayerData
extends Resource

enum ScaleMode { FIT_HEIGHT, MANUAL }

@export var texture: Texture2D
@export var enabled: bool = true
@export var tint: Color = Color.WHITE                  # darken a layer with a grey
@export var repeat_horizontally: bool = true           # false = a single image (castle, moon...)

@export_group("Scroll")
@export var scroll_x: float = -1.0                     # -1 = automatic (from the layer's position in the list)
@export var scroll_y: float = 0.0                      # repeated layers only

@export_group("Auto movement (works without any player)")
@export var auto_scroll_speed: float = 0.0             # pixels per second. 0 = static, positive = moves left, negative = moves right. Repeated layers only

@export_group("Size")
@export var scale_mode: ScaleMode = ScaleMode.FIT_HEIGHT
@export var scale_multiplier: float = 1.0              # FIT_HEIGHT: 1.0 = image height equals screen height
@export var manual_scale: float = 2.0                  # MANUAL: direct scale of the image

@export_group("Single image only")
@export var screen_x_ratio: float = 0.5                # horizontal position on screen: 0 = left, 0.5 = middle, 1 = right
@export var centered_at_camera_x: float = 0.0          # world x of the camera where the image sits exactly at screen_x_ratio
@export var bottom_y_ratio: float = 0.85               # 0 = top of the screen, 1 = bottom
@export var y_offset: float = 0.0

@export_group("Approach effect (single image only)")
@export var grow_while_approaching: bool = false
@export var grow_from_camera_x: float = 0.0
@export var grow_to_camera_x: float = 1000.0
@export var start_scale_factor: float = 0.6
@export var end_scale_factor: float = 1.0
