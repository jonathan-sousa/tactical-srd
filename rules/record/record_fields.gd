## Champs communs des enregistrements de combat (cases, armes, nombres),
## écrits et relus par les actions (Action.to_dict, from_dict). Le
## fichier vient de `user://` : chaque valeur relue est vérifiée.
class_name RecordFields
extends RefCounted

## Plus grand entier qu'un float représente exactement (2^53). Au-delà, sa
## conversion en int dépend de la machine (1e300 devient négatif sur x86).
const MAX_EXACT_NUMBER := 9007199254740992.0


## Piège Godot : JSON ne distingue pas entiers et décimaux, tout nombre lu
## devient un float. On accepte 12 et 12.0, mais ni 2.5, ni l'infini, ni
## "12", ni un nombre au-delà de 2^53. Seul test « nombre entier » du jeu :
## sauvegarde, groupe et enregistrement de combat s'en servent.
static func is_whole_number(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) != TYPE_FLOAT:
		return false
	var number: float = value
	return is_finite(number) and number == floorf(number) and absf(number) <= MAX_EXACT_NUMBER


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


## Objet `raw` de `actor`, ou `null`. `to_pick_up` : il ne l'a peut-être
## pas encore, puisqu'il va le ramasser ; on le cherche parmi les objets du
## jeu.
static func item(actor: Combatant, raw: Variant, to_pick_up: bool = false) -> ItemDef:
	if typeof(raw) != TYPE_STRING:
		return null
	if raw == str(WeaponDef.UNARMED_STRIKE):
		return WeaponDef.unarmed_strike()
	for own in actor.items:
		if str(own.id) == raw:
			return own
	return DataRegistry.default().item(StringName(raw)) if to_pick_up else null


## Arme `raw` de `actor` (ou la frappe à mains nues), ou `null`.
static func weapon(actor: Combatant, raw: Variant) -> WeaponDef:
	return item(actor, raw) as WeaponDef
