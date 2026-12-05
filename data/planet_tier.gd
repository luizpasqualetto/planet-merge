class_name PlanetTier
extends Resource
## One rung of the merge ladder. Tune sizes, points and drop chances in the
## Inspector on res://data/planet_ladder.tres without touching code.

## 1-based tier number, shown to players (1 = Asteroid, 11 = Sun).
@export var tier: int = 1
## Translation key for the body's name, e.g. TIER_ASTEROID.
@export var name_key: String = ""
## Collision and drawing radius in pixels (the field is 600 px wide).
@export var radius: float = 16.0
## Points scored when this tier is created by a merge.
@export var points: int = 1
## Relative chance of being dropped. 0 means it can only be made by merging.
@export_range(0.0, 100.0) var drop_weight: float = 0.0
## Grey-box colour, also used to tint merge sparks and score popups.
@export var color: Color = Color.WHITE
## Unlit surface art (512 x 512). Left empty, the body is drawn as a circle.
@export var surface: Texture2D
## Stars (tiers 10 and 11) glow instead of getting the planet shade.
@export var is_star: bool = false
