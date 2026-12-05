# Enregistrements de référence

Fichiers écrits par une version publiée du jeu, pour vérifier que les versions suivantes les lisent encore (`tests/rules/record_compatibility_test.gd`). Ils ne se régénèrent pas : un format qui change garde ses anciens fichiers, et on en ajoute de nouveaux à côté.

- `entries-1.7.1.json` : une entrée par sorte de choix (41 entrées, les 31 types), écrites par `CombatRecord.encode` de la 1.7.1 dans le combat du groupe (`goblin_band`, Guerrier et Roublard, graine 42). Chaque entrée note la case de celui qui joue le choix.
- `goblin_ambush-42-1.7.1.json` : un combat complet de l'embuscade, graine 42, le joueur conduit par l'IA (`tests/helpers/recorded_games.gd`), avec son résultat.

Produits le 2 décembre 2026 depuis un worktree du tag `v1.7.1`, avec ce script jetable placé dans `scripts/` :

```sh
godot --headless --path . -s scripts/make_record_references.gd -- /chemin/de/sortie
```

```gdscript
## Jetable : écrit les enregistrements de référence de la 1.7.1 pour les tests
## de compatibilité de la 1.7.3 (une entrée par type d'action, un combat).
extends SceneTree

const RecordedGames := preload("res://tests/helpers/recorded_games.gd")


func _initialize() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0]
	var registry := DataRegistry.load_from()
	var defs: Array[CharacterDef] = [registry.character(&"fighter_lvl1"), registry.character(&"rogue_lvl1")]
	var state := CombatState.create_party(registry.encounter(&"goblin_band"), defs)
	state.start(Dice.seeded(42))
	var fighter: Combatant = state.party()[0]
	var rogue: Combatant = state.party()[1]
	var goblin: Combatant = state.living_enemies_of(fighter)[0]
	var other_goblin: Combatant = state.living_enemies_of(fighter)[1]
	var greatsword: WeaponDef = fighter.definition.weapons[0]
	var javelin: WeaponDef = fighter.definition.weapons[2]
	var shortsword: WeaponDef = rogue.definition.weapons[0]
	var dagger: WeaponDef = rogue.definition.weapons[2]
	var wand := registry.item(&"wand_of_magic_missiles") as MagicItemDef
	var off_hand := AttackAction.new(rogue, goblin, dagger)
	off_hand.off_hand = true
	var darts: Array[Combatant] = [goblin, goblin, other_goblin]
	var cases: Array = [
		[fighter, MoveAction.new(fighter, Vector2i(1, 0))],
		[fighter, MoveAction.readied_move(fighter, Vector2i(2, 1), true)],
		[fighter, AttackAction.new(fighter, goblin, javelin)],
		[fighter, AttackAction.at_cell(fighter, Vector2i(5, 2), javelin)],
		[rogue, off_hand],
		[fighter, StandardAction.new(fighter, StandardAction.DODGE)],
		[rogue, StandardAction.new(rogue, StandardAction.DISENGAGE, true)],
		[rogue, HideAction.new(rogue, true)],
		[fighter, SecondWindAction.new(fighter)],
		[fighter, SearchAction.new(fighter)],
		[fighter, StandUpAction.new(fighter)],
		[fighter, EndTurnAction.new(fighter)],
		[fighter, OpportunityAttackAction.new(fighter, greatsword)],
		[fighter, DeclineReactionAction.new(fighter)],
		[fighter, UseInspirationAction.new(fighter)],
		[fighter, DeclineInspirationAction.new(fighter)],
		[fighter, SwapInitiativeAction.new(fighter, rogue)],
		[fighter, DeclineSwapAction.new(fighter)],
		[rogue, MagicAction.new(rogue, wand, 2, darts)],
		[fighter, InfluenceAction.new(fighter, goblin, &"intimidation")],
		[rogue, StudyAction.new(rogue, goblin)],
		[fighter, HelpAction.new(fighter, goblin)],
		[fighter, HelpAction.assist(fighter, rogue, &"athletics")],
		[fighter, UseLuckAction.new(fighter)],
		[fighter, DeclineLuckAction.new(fighter)],
		[fighter, KeepDamageRollAction.new(fighter, 1)],
		[fighter, SetLethalAction.new(fighter, false)],
		[fighter, InteractAction.draw(fighter, javelin)],
		[rogue, InteractAction.stow(rogue, shortsword)],
		[fighter, InteractAction.pick_up(fighter, &"dagger", Vector2i(2, 2))],
		[fighter, UnarmedStrikeAction.new(fighter, goblin, UnarmedStrikeAction.Mode.GRAPPLE)],
		[fighter, UnarmedStrikeAction.reaction(fighter, UnarmedStrikeAction.Mode.SHOVE)],
		[fighter, ChooseShoveAction.new(fighter, true)],
		[goblin, EscapeGrappleAction.new(goblin)],
		[fighter, ReleaseGrappleAction.new(fighter, goblin)],
		[fighter, OrderInitiativeAction.new(fighter, rogue)],
		[fighter, ReadyAction.new(fighter, ReadyAction.ATTACK, ReadyAction.ADJACENT, greatsword)],
		[rogue, ReadyAction.new(rogue, MagicAction.ID, ReadyAction.APPEARS, null, &"", 2)],
		[fighter, ReadyAction.new(fighter, ReadyAction.MOVE, ReadyAction.IN_RANGE)],
		[fighter, TriggerReadiedAction.new(fighter, AttackAction.new(fighter, goblin, greatsword))],
		[fighter, DeclineReadiedAction.new(fighter)],
	]
	var entries: Array = []
	for case: Array in cases:
		var actor: Combatant = case[0]
		var entry := CombatRecord.encode(case[1] as Action)
		if entry.is_empty():
			push_error("Non encodée : %s" % (case[1] as Action).get_script().resource_path)
		entries.append({"actor": str(actor.definition.id), "actor_cell": [actor.position.x, actor.position.y], "entry": entry})
	_write(out_dir.path_join("entries-1.7.1.json"), JSON.stringify(entries, "  "))
	var game := RecordedGames.record(42)
	_write(out_dir.path_join("goblin_ambush-42-1.7.1.json"), game.to_json())
	quit()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text + "\n")
	print("Écrit : ", path)
```

## Fichier de la 1.7.3

- `goblin_band-42-1.7.3.json` : un combat complet de la bande, graine 42, le joueur conduit par l'IA, avec le groupe de la sauvegarde de référence `tests/fixtures/saves/save-v5-1.7.3.json` : le Roublard porte la baguette (7 charges) et 19 flèches. Le fichier 1.7.1 n'a ni arme gardée ni charge : celui-ci sert aux migrations du format du groupe (plan socle 1.8).

Produit le 3 décembre 2026 depuis `main` (1.7.3), avec ce script jetable placé dans `scripts/` :

```sh
godot --headless --path . -s scripts/make_band_record.gd -- /chemin/goblin_band-42-1.7.3.json
```

```gdscript
## Jetable : écrit l'enregistrement de référence de la 1.7.3 (combat de la
## bande, graine 42, groupe de la sauvegarde de référence 1.7.3).
extends SceneTree

const RecordedGames := preload("res://tests/helpers/recorded_games.gd")


func _initialize() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0]
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/save-v5-1.7.3.json"))
	var game := RecordedGames.record(42, &"goblin_band", PartyMember.from_dict_list(save["party"]))
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(game.to_json() + "\n")
	file.close()
	print("Écrit : ", out_path, " (", game.entries.size(), " choix, résultat ", game.outcome, ")")
	quit()
```


## Fichier de la 1.8.0

- `goblin_band-42-1.8.0.json` : le même combat que `goblin_band-42-1.7.3.json` (bande, graine 42, le joueur conduit par l'IA), au format 7 : chaque personnage range ses capacités par id dans `resources` et ses objets gardés dans `extra_items`.

Produit le 4 décembre 2026 (plan socle 1.8, jalon M7), avec la sauvegarde `tests/fixtures/saves/save-v6-1.8.0.json`, par ce script jetable placé dans `scripts/` :

```sh
godot --headless --path . -s scripts/make_references_v6.gd -- /chemin/de/sortie
```

```gdscript
## Jetable : écrit les fichiers de référence de la 1.8.0 (sauvegarde v6,
## enregistrement v7) en reprenant la sauvegarde de référence de la 1.7.3.
## Les autoloads (SaveManager, GameState) ne sont prêts qu'à la première
## image : on les prend alors par leur chemin.
extends SceneTree

const RecordedGames := preload("res://tests/helpers/recorded_games.gd")


func _process(_delta: float) -> bool:
	var out_dir: String = OS.get_cmdline_user_args()[0]
	var saves := root.get_node("SaveManager")
	var game := root.get_node("GameState")
	saves.set("path", "res://tests/fixtures/saves/save-v5-1.7.3.json")
	saves.call("reload")
	if not saves.call("restore_into", game):
		push_error("Sauvegarde 1.7.3 illisible")
		return true
	var party: Array[PartyMember] = []
	party.assign(game.get("party"))
	var save_path := out_dir.path_join("save-v6-1.8.0.json")
	saves.call("write_text", save_path, JSON.stringify(saves.call("snapshot", game), "  "))
	print("Écrit : ", save_path)
	var record := RecordedGames.record(42, &"goblin_band", party)
	var record_path := out_dir.path_join("goblin_band-42-1.8.0.json")
	saves.call("write_text", record_path, record.to_json() + "\n")
	print("Écrit : ", record_path, " (", record.entries.size(), " choix, résultat ", record.outcome, ")")
	return true
```
