extends RefCounted
# Le banc `r` n'a pas de type (voir scenario_runner.gd) : ses appels ne
# sont pas vérifiés.
@warning_ignore_start("unsafe_method_access", "unsafe_property_access")
# Le récit piloté jusqu'au combat : après l'embuscade, le Guerrier blessé
# garde son dé de vie ; la fouille réussie trouve la baguette et le registre
# de la caravane ; la crête ratée fait tomber des pierres, et le Guerrier
# entre dans le combat contre la bande avec les PV qui lui restent.


func configure(r: Variant) -> void:
	var run: StoryRun = r.story(&"after_ambush")
	run.party[0].hp = 9
	# Le jeu décide pour le joueur : l'Inspiration relance un jet raté.
	r.set_automatic_choices(true)
	# Fouille du Roublard, aidé : 12 et 3. Crête, aidé : 2 et 2. Éboulement :
	# le Guerrier 3, relancé 4 (Inspiration) ; le Roublard 15 ; 5 dégâts.
	r.dice([12, 3, 2, 2, 3, 4, 15, 5])


func run(r: Variant) -> void:
	await r.until_choices()
	r.check(r.question().contains("dé de vie"), "le repos court propose son dé de vie au Guerrier")
	await r.answer(false)
	await r.until_choices()
	r.check(r.story_choices()[0].begins_with("Fouiller les caisses"), "premier choix : fouiller les caisses")
	await r.choose_option(0)
	await r.choose_option(1)
	r.check(r.roll_card() == "Roublard : Perception : " + RollCardTexts.SUCCESS, "la fouille réussit")
	await r.until_choices()
	r.check(r.handouts_open(), "le registre de la caravane s'ouvre d'office")
	r.check(r.line() == "Narrateur : Nouveau document : Registre de la caravane.", "le narrateur l'annonce")
	await r.shot("1_registre")
	await r.key(KEY_D)
	r.check(not r.handouts_open(), "D referme le registre")
	await r.choose_option(1)
	await r.choose_option(1)
	r.check(r.story_run().passage_id == &"ridge_seen", "la crête est ratée")
	await r.until_choices()
	r.check(r.opened.back() == r.COMBAT_SCENE, "le combat contre la bande s'ouvre")
	await r.begin()
	r.check(r.combatant("Guerrier").hp == 4, "le Guerrier entre au combat à 4 PV")
	await r.shot("2_combat")
