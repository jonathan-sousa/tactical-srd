## Dés à graine qui notent chaque dé lancé (« d20 13 »), dans l'ordre.
##
## Sert aux traces de dés (tests/helpers/dice_traces.gd) : un remaniement du
## moteur ne doit changer ni le nombre, ni l'ordre, ni la valeur des dés d'un
## combat.
##
## Comme FixedDice : pas de `class_name`, les tests le chargent avec
## `preload`.
extends Dice

## Dés lancés, dans l'ordre : « d<faces> <valeur> ».
var trace: PackedStringArray = []


func _init(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	super(rng)


func _roll_die(sides: int) -> int:
	var value := super._roll_die(sides)
	trace.append("d%d %d" % [sides, value])
	return value
