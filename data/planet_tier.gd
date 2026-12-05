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
## Stars (tiers 10 and 11) glow instead of getting the planet shade.
@export var is_star: bool = false

@export_group("Look")
## Which surface the body shader paints (see res://art/shaders/body.gdshader):
## 0 asteroid, 1 moon, 2 rocky, 3 desert, 4 lava, 5 ice, 6 ocean, 7 toxic,
## 8 gas giant, 9 and 10 stars.
@export_range(0, 10) var look: int = 0
## Main surface colour. For lava this is the crust; the glow uses the other two.
@export var base_color: Color = Color.GRAY
## Shadows, lowlands, bands and the lava glow.
@export var dark_color: Color = Color.DIM_GRAY
## Highlights, crater rims, clouds and the hottest lava.
@export var light_color: Color = Color.LIGHT_GRAY
## Haze around the limb. Leave black for none.
@export var atmosphere: Color = Color.BLACK
@export var has_ring: bool = false
