class_name PlanetLadder
extends Resource
## Every tier from smallest to largest. Index 0 is tier 1.

@export var tiers: Array[PlanetTier] = []


func size() -> int:
	return tiers.size()


func get_tier(index: int) -> PlanetTier:
	return tiers[index]


## Picks a droppable tier index using each tier's drop_weight.
func roll(rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for t in tiers:
		total += t.drop_weight
	var r := rng.randf() * total
	for i in tiers.size():
		r -= tiers[i].drop_weight
		if r < 0.0:
			return i
	return 0
