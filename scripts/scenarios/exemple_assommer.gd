extends RefCounted
# Le banc `r` n'a pas de type (voir scenario_runner.gd) : ses appels ne
# sont pas vérifiés.
@warning_ignore_start("unsafe_method_access", "unsafe_property_access")
# Z3, vérification 1 : choisir « Assommer » dans la page Attaquer et frapper
# un gobelin presque mort. Il est assommé, reste couché, sa bulle dit
# « assommé ».


func configure(r: Variant) -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2)]
	r.make_encounter(
		Vector2i(10, 6), starts, [[&"goblin_warrior", Vector2i(3, 2)], [&"goblin_warrior", Vector2i(9, 5)]]
	)
	r.set_party([&"fighter_lvl1"])
	# Le jeu décide pour le joueur : Savage Attacker garde le meilleur jet.
	r.set_automatic_choices(true)
	# Initiative : Guerrier 20, gobelins 1 et 1. Attaque 15 ; dégâts 2d6
	# deux fois (Savage Attacker) : 4 4 / 1 1.
	r.dice([20, 1, 1, 15, 4, 4, 1, 1])


func run(r: Variant) -> void:
	await r.begin()
	var goblin: Combatant = r.enemies()[0]
	goblin.hp = 2
	r.refresh()
	r.check(not r.knock_out_button().button_pressed, "« Assommer » désactivé par défaut")
	await r.open_attack_menu()
	await r.click_control(r.knock_out_button())
	r.check(not r.player().lethal, "« Assommer » choisi : le Guerrier n'attaque plus pour tuer")
	var detail := r.command_menu().attack_button.get_node("Right/KeyBadgeLabel") as Label
	r.check(detail.text.contains(Texts.KNOCK_OUT.to_upper()), "la ligne Attaquer le rappelle")
	await r.shot("1_assommer")
	await r.click(goblin.cell)
	r.check(not goblin.dead, "le gobelin n'est pas mort")
	r.check(goblin.knocked_out and goblin.hp == 1, "le gobelin est assommé, à 1 PV")
	r.check(Effects.has_effect(r.state(), goblin, Effect.PRONE), "le gobelin est à terre")
	r.check(not r.state().over, "le combat continue (un autre gobelin debout)")
	r.check_log("est assommé")
	await r.hover(goblin.cell)
	await r.shot("2_bulle_assomme")
	r.check(r.tooltip().visible, "une bulle s'affiche au survol")
	await r.right_click(goblin.cell)
	await r.shot("3_fiche_assomme")
