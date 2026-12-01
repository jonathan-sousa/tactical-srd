## Champs communs des enregistrements de combat (cases, armes, nombres),
## écrits et relus par les actions (Action.to_record, from_record). Le
## fichier vient de `user://` : chaque valeur relue est vérifiée.
class_name RecordFields
extends RefCounted


static func is_whole_number(value: Variant) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and float(value) == floorf(float(value))


static func cell_to_array(cell: Vector2i) -> Array[int]:
	return [cell.x, cell.y]


static func array_to_cell(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_ARRAY or (raw as Array).size() != 2:
		return null
	if not is_whole_number(raw[0]) or not is_whole_number(raw[1]):
		return null
	return Vector2i(int(raw[0]), int(raw[1]))


## Combattant vivant sur la case `raw`, ou `null` (case invalide ou vide).
static func combatant_at(state: CombatState, raw: Variant) -> Combatant:
	var cell: Variant = array_to_cell(raw)
	return state.combatant_at(cell) if cell != null else null


## Arme `raw` de `actor`, ou `null`. `to_pick_up` : il ne l'a peut-être
## pas encore, puisqu'il va la ramasser ; on la cherche parmi les armes du
## jeu.
static func weapon(actor: Combatant, raw: Variant, to_pick_up: bool = false) -> WeaponDef:
	if typeof(raw) != TYPE_STRING:
		return null
	if raw == str(WeaponDef.UNARMED_STRIKE):
		return WeaponDef.unarmed_strike()
	for own in actor.weapons:
		if str(own.id) == raw:
			return own
	return WeaponDef.find(StringName(raw)) if to_pick_up else null
