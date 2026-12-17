class_name Tuning
extends Resource
## All game values. Distances are in screen widths (W), times in seconds.
## Defaults mirror config/tuning.tres; the .tres file is the source of truth at runtime.

@export_group("Radius")
## Proportional shrink rate k: R *= exp(-k * dt).
@export var shrink_rate: float = 0.15
@export var radius_start: float = 0.45
@export var radius_max: float = 0.6
## Game over when R drops below this.
@export var radius_min: float = 0.08
## Radius gained when landing on a safe leaf.
@export var safe_gain: float = 0.045

@export_group("Cracked leaves")
## Radius lost when landing on a cracked leaf.
@export var crack_loss: float = 0.13
## Bonus points for landing on a cracked leaf.
@export var crack_bonus: int = 5
## Share of cracked leaves at distance 0.
@export var crack_share_start: float = 0.15
## Share of cracked leaves at difficulty_ramp_distance and beyond.
@export var crack_share_end: float = 0.30

@export_group("Guarantee")
## After each landing, at least one safe forward leaf is reachable
## with the radius that remains after this many seconds.
@export var guarantee_time: float = 1.0
## A leaf counts as "forward" when it lies at least this far ahead of the frog.
@export var guarantee_min_forward: float = 0.05
## Random placement attempts before the guarantee falls back to a forced leaf.
@export var guarantee_attempts: int = 24

@export_group("Leaf field")
## Distance over which leaf difficulty ramps from *_start to *_end values.
@export var difficulty_ramp_distance: float = 30.0
## Vertical gap between leaf rows.
@export var row_gap_start: float = 0.17
@export var row_gap_end: float = 0.24
## Random vertical offset of a leaf within its row (+/-).
@export var row_jitter: float = 0.03
@export var leaves_per_row_min: int = 1
@export var leaves_per_row_max: int = 3
@export var leaf_radius_start: float = 0.075
@export var leaf_radius_end: float = 0.055
## Minimum distance between a leaf edge and the screen edge.
@export var leaf_margin: float = 0.03
## Minimum gap between the edges of two leaves.
@export var leaf_min_gap: float = 0.02
## Placement attempts per leaf when filling a row.
@export var leaf_place_attempts: int = 8
## Leaves are generated up to this far ahead of the frog.
@export var generate_ahead: float = 2.2
## Leaves further than this behind the frog are removed.
@export var cull_behind: float = 1.5

@export_group("Scoring")
## Score points per screen width of forward distance.
@export var score_per_width: float = 10.0

@export_group("Feel")
## The radius only starts shrinking after the first jump of a run,
## so a player can read the screen first.
@export var clock_starts_on_first_jump: bool = true
@export var jump_duration: float = 0.3
## Peak height of the jump arc (visual only).
@export var jump_arc_height: float = 0.08
## Ring turns red below this fraction of radius_max.
@export var radius_warning_fraction: float = 0.3
## Extra tap tolerance around a leaf.
@export var tap_padding: float = 0.02
## Taps are ignored for this long after game over, so a stray tap does not skip the screen.
@export var restart_delay: float = 0.4
## Vertical screen position of the frog, as a fraction from the top.
@export var camera_frog_screen_fraction: float = 0.7
## Camera follow speed (Camera2D position smoothing).
@export var camera_follow_speed: float = 6.0
