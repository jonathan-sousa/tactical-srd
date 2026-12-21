## Ce que Milos (Mort à Freeport, scène 18) apporte au moteur : ses sorts et sa
## lame, et les capacités qui les portent, construits dans le code et
## conformes à leurs fiches (ce que vérifie fixtures_parity_test). Sans
## dépendance aux autres aides : Fixtures.feature s'en sert.
extends RefCounted


## Capacité de Milos, conforme à data/features/<id>.tres.
static func feature(id: StringName) -> Feature:
	var built: Feature
	match id:
		&"hold_person_per_day":
			var hold := MagicInitiateFeature.new()
			hold.uses = 1
			hold.spell = hold_person()
			built = hold
		&"command_per_day":
			var command_feature := MagicInitiateFeature.new()
			command_feature.uses = 2
			command_feature.spell = command()
			built = command_feature
		&"pact_blade":
			var rider := WeaponRiderFeature.new()
			rider.weapon = pact_blade()
			rider.dice = "2d6"
			built = rider
		_:
			assert(false, "Capacité inconnue de Milos : %s" % id)
	built.id = id
	built.display_name = str(id)
	return built


## Immobilisation de personne, conforme à data/spells/hold_person.tres :
## niveau 2, 60 ft, un humanoïde, sauvegarde de Sagesse ou paralysé,
## Concentration une minute.
static func hold_person() -> SpellDef:
	var spell := SpellDef.new()
	spell.id = &"hold_person"
	spell.display_name = "Immobilisation de personne"
	spell.level = 2
	spell.range_feet = 60
	spell.darts = 1
	spell.darts_per_level = 0
	spell.damage_dice = ""
	spell.targeted = true
	spell.save_ability = Abilities.Ability.WISDOM
	spell.save_effect = Effect.PARALYZED
	spell.target_creature_type = CharacterDef.HUMANOID
	spell.concentration_rounds = 10
	return spell


## Injonction, conforme à data/spells/command.tres : niveau 1, 60 ft,
## verbale, sauvegarde de Sagesse ou l'ordre « à plat ventre ».
static func command() -> SpellDef:
	var spell := SpellDef.new()
	spell.id = &"command"
	spell.display_name = "Injonction"
	spell.somatic = false
	spell.level = 1
	spell.range_feet = 60
	spell.darts = 1
	spell.darts_per_level = 0
	spell.damage_dice = ""
	spell.targeted = true
	spell.save_ability = Abilities.Ability.WISDOM
	spell.save_effect = Effect.COMMANDED
	return spell


## Lame du pacte de Milos (Cultist Fanatic), conforme à
## data/natural_weapons/pact_blade.tres : 1d8 tranchants, Finesse.
static func pact_blade() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"pact_blade"
	weapon.display_name = "Lame du pacte"
	weapon.damage_dice = "1d8"
	weapon.damage_type = DamageType.Type.SLASHING
	weapon.properties = [WeaponDef.FINESSE]
	weapon.natural = true
	return weapon
