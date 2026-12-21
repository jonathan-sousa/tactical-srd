## Lecture des événements du moteur : chaque événement (CombatEvent) est
## rejoué à l'écran (journal, carte de jet, pions animés, textes flottants,
## sons). Nœud enfant de la scène de combat : le contrôleur lui donne les
## vues et l'état (« appeler vers le bas »), et il remonte par signaux ce
## qui change (« signaler vers le haut »). Deux événements changent aussi le
## déroulé du combat (début de tour, fin) : il les rejoue, puis les signale
## au contrôleur.
class_name EventPlayer
extends Node

## Les vues ont changé : panneaux et pions à rafraîchir.
signal view_changed
## Un tour commence : il est annoncé, le contrôleur donne la main.
signal turn_started(event: TurnStartedEvent)
## Le combat est fini : le contrôleur le clôt, puis le journal l'annonce.
signal combat_ended(event: CombatEndedEvent)
## Un type de monstre vient d'être étudié (son id de fiche).
signal monster_studied(id: StringName)

const LOG_TURN_COLOR := Palette.GOLD
const LOG_MUTED_COLOR := Palette.MUTED
const LOG_DOWN_COLOR := Palette.DANGER
const LOG_HEAL_COLOR := Palette.HEAL
const FLOAT_DAMAGE_COLOR := Color(1.0, 0.45, 0.35)
const FLOAT_HEAL_COLOR := Color(0.5, 1.0, 0.55)
const FLOAT_MISS_COLOR := Color(0.85, 0.85, 0.9)
const FLOAT_CRITICAL_COLOR := Palette.GOLD
## Secousse du plateau sur un coup critique : amplitude en pixels, durée.
const SHAKE_STRENGTH := 6.0
const SHAKE_DURATION := 0.25
## Durée d'affichage d'une zone de sort où personne n'est pris.
const AREA_EMPTY_SECONDS := 0.6

## Aiguillage : type d'événement → méthode qui le rejoue.
var handlers: Dictionary[Script, Callable] = {}
## Position de repos du plateau, que la secousse retrouve (le contrôleur la
## met à jour quand il place le plateau).
var board_origin: Vector2

var state: CombatState
## Pions par combattant, partagés avec le contrôleur (même dictionnaire).
var _tokens: Dictionary[Combatant, TokenView] = {}
## Dernier round annoncé dans le journal.
var _logged_round := 0
var _log: CombatLog
var _roll_card: RollCard
var _initiative_bar: InitiativeBar
var _board: BoardView
var _tokens_root: Node2D


func _init() -> void:
	_register_handlers()


## Les vues à animer.
func bind_views(
	log: CombatLog, roll_card: RollCard, initiative_bar: InitiativeBar, board: BoardView, tokens_root: Node2D
) -> void:
	_log = log
	_roll_card = roll_card
	_initiative_bar = initiative_bar
	_board = board
	_tokens_root = tokens_root


## L'état du combat qui commence, et les pions (dictionnaire partagé).
func setup(p_state: CombatState, tokens: Dictionary[Combatant, TokenView]) -> void:
	state = p_state
	_tokens = tokens


func play(events: Array[CombatEvent]) -> void:
	for event in events:
		await _play_event(event)


func _play_event(event: CombatEvent) -> void:
	var handler: Callable = handlers.get(event.get_script(), Callable())
	if not handler.is_valid():
		push_error("Combat : aucun affichage pour l'événement %s." % (event.get_script() as Script).get_global_name())
		return
	# Note GDScript : `await` sur un appel qui n'attend rien rend la main
	# aussitôt ; on peut donc traiter tous les gestionnaires de la même façon.
	await handler.call(event)


# Note Godot : un nom de classe (`class_name`) désigne aussi son script, qui
# sert ici de clé. `event.get_script()` renvoie le script exact de l'objet.
func _register_handlers() -> void:
	(
		handlers
		. merge(
			{
				TurnStartedEvent: _on_turn_started,
				CombatEndedEvent: _on_combat_ended,
				ActionReadiedEvent: _on_action_readied,
				ReadyTriggerOccurredEvent: _on_ready_trigger_occurred,
				ReadiedActionTakenEvent: _on_readied_action_taken,
				InitiativeRolledEvent: _on_initiative_rolled,
				CombatantMovedEvent: _on_combatant_moved,
				AttackRolledEvent: _on_attack_rolled,
				DamageDealtEvent: _on_damage_dealt,
				CombatantDownedEvent: _on_combatant_downed,
				ActionTakenEvent: _on_action_taken,
				EffectEndedEvent: _on_effect_ended,
				ReactionTriggeredEvent: _on_reaction_triggered,
				ReactionDeclinedEvent: _on_reaction_declined,
				EffectAppliedEvent: _on_effect_applied,
				CombatantHealedEvent: _on_combatant_healed,
				InspirationUsedEvent: _on_inspiration_used,
				HideAttemptedEvent: _on_hide_attempted,
				CombatantRevealedEvent: _on_combatant_revealed,
				SearchAttemptedEvent: _on_search_attempted,
				EmptyCellAttackedEvent: _on_empty_cell_attacked,
				DeathSaveRolledEvent: _on_death_save_rolled,
				CombatantStabilizedEvent: _on_combatant_stabilized,
				CombatantRecoveredEvent: _on_combatant_recovered,
				CombatantKnockedOutEvent: _on_combatant_knocked_out,
				CombatantFellAsleepEvent: _on_combatant_fell_asleep,
				CombatantWokenEvent: _on_combatant_woken,
				AftermathStartedEvent: _on_aftermath_started,
				EnemiesFledEvent: _on_enemies_fled,
				ActionSurgedEvent: _on_action_surged,
				TacticalMindUsedEvent: _on_tactical_mind_used,
				CombatantDiedEvent: _on_combatant_died,
				StabilizeAttemptedEvent: _on_stabilize_attempted,
				InitiativeSwappedEvent: _on_initiative_swapped,
				HandsChangedEvent: _on_hands_changed,
				ItemsDroppedEvent: _on_items_dropped,
				SavingThrowRolledEvent: _on_saving_throw_rolled,
				EscapeAttemptedEvent: _on_escape_attempted,
				GrappleEndedEvent: _on_grapple_ended,
				AssistGivenEvent: _on_assist_given,
				StudyAttemptedEvent: _on_study_attempted,
				InfluenceAttemptedEvent: _on_influence_attempted,
				MagicMissileCastEvent: _on_magic_missile_cast,
				AreaSpellCastEvent: _on_area_spell_cast,
				SaveSpellCastEvent: _on_save_spell_cast,
				SpellDamageRolledEvent: _on_spell_damage_rolled,
				SpellHealedEvent: _on_spell_healed,
				DivineSparkUsedEvent: _on_divine_spark_used,
				TurnUndeadUsedEvent: _on_turn_undead_used,
				FontOfMagicUsedEvent: _on_font_of_magic_used,
				MetamagicUsedEvent: _on_metamagic_used,
				PotionDrunkEvent: _on_potion_drunk,
				ShieldCastEvent: _on_shield_cast,
				EffectSpellCastEvent: _on_effect_spell_cast,
				SpellStabilizedEvent: _on_spell_stabilized,
				ChargesSpentEvent: _on_charges_spent,
				SpellSlotSpentEvent: _on_spell_slot_spent,
				ConcentrationLostEvent: _on_concentration_lost,
				CheckAssistedEvent: _on_check_assisted,
			}
		)
	)


## Début d'un tour : l'en-tête du round s'il change, l'annonce du tour, et le
## pion de celui qui joue est mis en avant.
func _on_turn_started(event: TurnStartedEvent) -> void:
	if event.round != _logged_round:
		_logged_round = event.round
		_log.add_header(LogTexts.round_header(event.round))
	_log.add_line(LogTexts.turn_line(event), LOG_TURN_COLOR)
	for combatant: Combatant in _tokens:
		_tokens[combatant].active = combatant == event.combatant
	turn_started.emit(event)


## Fin du combat : le contrôleur le clôt d'abord (résumé du mode démo,
## enregistrement), puis le journal l'annonce.
func _on_combat_ended(event: CombatEndedEvent) -> void:
	combat_ended.emit(event)
	_log.add_line(LogTexts.end_line(event.winner), LOG_TURN_COLOR)
	AudioManager.play_jingle(
		AudioManager.VICTORY_JINGLE if event.winner == Combatant.Side.PLAYER else AudioManager.DEFEAT_JINGLE
	)


func _on_action_readied(event: ActionReadiedEvent) -> void:
	_log.add_line(LogTexts.action_readied_line(event))
	view_changed.emit()


func _on_ready_trigger_occurred(event: ReadyTriggerOccurredEvent) -> void:
	_log.add_line(LogTexts.ready_trigger_occurred_line(event), LOG_MUTED_COLOR)


func _on_readied_action_taken(event: ReadiedActionTakenEvent) -> void:
	_log.add_line(LogTexts.readied_action_taken_line(event))


## Magie préparée : les charges partent, le sort est gardé.
func _on_charges_spent(event: ChargesSpentEvent) -> void:
	_log.add_line(LogTexts.charges_spent_line(event))
	view_changed.emit()


func _on_spell_slot_spent(event: SpellSlotSpentEvent) -> void:
	_log.add_line(LogTexts.spell_slot_spent_line(event))
	view_changed.emit()


func _on_concentration_lost(event: ConcentrationLostEvent) -> void:
	_log.add_line(LogTexts.concentration_lost_line(event), LOG_MUTED_COLOR)
	view_changed.emit()


## Projectile magique : le journal donne chaque fléchette ; les dégâts
## s'affichent ensuite, cible par cible (DamageDealtEvent).
func _on_magic_missile_cast(event: MagicMissileCastEvent) -> void:
	_log.add_line(LogTexts.magic_missile_cast_line(event))
	_roll_card.show_roll(RollCardTexts.line_only(LogTexts.magic_missile_cast_line(event), _is_ours(event.combatant)))
	AudioManager.play(AudioManager.SWING)
	if event.destroyed:
		_log.add_line(LogTexts.wand_crumbled_line(event), LOG_MUTED_COLOR)
	view_changed.emit()


## Sort de zone : la zone s'allume sur le plateau jusqu'aux dégâts (les
## sauvegardes, et les décisions qu'elles attendent, se jouent dessous).
## Une zone vide s'éteint tout de suite après.
func _on_area_spell_cast(event: AreaSpellCastEvent) -> void:
	_log.add_line(LogTexts.area_spell_cast_line(event))
	_roll_card.show_roll(RollCardTexts.line_only(LogTexts.area_spell_cast_line(event), _is_ours(event.combatant)))
	AudioManager.play(AudioManager.SWING)
	_board.area_cells = event.cells
	# Sommeil ne lance pas de dégâts : la zone s'éteint seule.
	if event.targets.is_empty() or event.spell.has_area_effect():
		get_tree().create_timer(AREA_EMPTY_SECONDS).timeout.connect(_clear_area)
	view_changed.emit()


## Sort à sauvegarde sur une créature : sa ligne et sa carte ; la
## sauvegarde et les dégâts suivent.
func _on_save_spell_cast(event: SaveSpellCastEvent) -> void:
	_log.add_line(LogTexts.save_spell_cast_line(event))
	_roll_card.show_roll(RollCardTexts.line_only(LogTexts.save_spell_cast_line(event), _is_ours(event.combatant)))
	AudioManager.play(AudioManager.SWING)
	view_changed.emit()


func _clear_area() -> void:
	_board.area_cells = []


## Les dégâts du sort de zone, une fois pour tous ; la zone s'éteint.
func _on_spell_damage_rolled(event: SpellDamageRolledEvent) -> void:
	_log.add_line(LogTexts.spell_damage_rolled_line(event))
	_roll_card.show_roll(RollCardTexts.line_only(LogTexts.spell_damage_rolled_line(event), _is_ours(event.combatant)))
	_board.area_cells = []
	view_changed.emit()


## Influencer : réussi, l'ennemi quitte le combat ; son pion et sa pastille
## disparaissent.
func _on_influence_attempted(event: InfluenceAttemptedEvent) -> void:
	_log.add_line(LogTexts.influence_attempted_line(event))
	_roll_card.show_roll(RollCardTexts.influence(event))
	if event.success and _tokens.has(event.target):
		var token: TokenView = _tokens[event.target]
		_float(
			token.position,
			Texts.FLOAT_FLED if event.skill == CharacterDef.INTIMIDATION else Texts.FLOAT_SURRENDERED,
			FLOAT_HEAL_COLOR
		)
		_tokens.erase(event.target)
		# Note Godot : queue_free libère le nœud à la fin de l'image en cours.
		token.queue_free()
		_initiative_bar.set_order(state.initiative)
	view_changed.emit()


## Étudier : réussi, ce type de monstre est connu (PV exacts, fiche
## complète), et le reste pour toute l'histoire.
func _on_study_attempted(event: StudyAttemptedEvent) -> void:
	_log.add_line(LogTexts.study_attempted_line(event))
	_roll_card.show_roll(RollCardTexts.study(event))
	AudioManager.play(AudioManager.SEARCH)
	if event.success:
		monster_studied.emit(event.target.definition.id)
	view_changed.emit()


## Aider à un test : l'allié est aidé (pastille sur son pion).
func _on_assist_given(event: AssistGivenEvent) -> void:
	_log.add_line(LogTexts.assist_given_line(event))
	view_changed.emit()


## L'aide sert : le test qui suit se lance avec l'avantage.
func _on_check_assisted(event: CheckAssistedEvent) -> void:
	_log.add_line(LogTexts.check_assisted_line(event), LOG_MUTED_COLOR)
	view_changed.emit()


func _on_hands_changed(event: HandsChangedEvent) -> void:
	_log.add_line(LogTexts.hands_changed_line(event), LOG_MUTED_COLOR)


func _on_items_dropped(event: ItemsDroppedEvent) -> void:
	_log.add_line(LogTexts.items_dropped_line(event), LOG_MUTED_COLOR)


## Agripper ou Pousser : l'attaquant s'élance, la cible fait son jet. La
## sauvegarde de Concentration n'a que sa ligne et sa carte ; celle contre
## une zone d'effet, Sommeil, le Renvoi ou la condition d'une touche, sa
## ligne, sa carte, et « Réussi ! » sur le pion.
func _on_saving_throw_rolled(event: SavingThrowRolledEvent) -> void:
	if event.reason == Concentration.REASON:
		_log.add_line(LogTexts.concentration_save_rolled_line(event))
		_roll_card.show_roll(RollCardTexts.concentration(event))
		view_changed.emit()
		return
	if (
		event.reason in [AreaSpells.REASON, SleepSpell.REASON, TurnUndeadAction.REASON]
		or Conditions.ON_HIT.has(event.reason)
	):
		_log.add_line(LogTexts.saving_throw_rolled_line(event))
		_roll_card.show_roll(RollCardTexts.saving_throw(event))
		if event.success:
			_float(_tokens[event.combatant].position, Texts.FLOAT_SAVED, FLOAT_MISS_COLOR)
		view_changed.emit()
		return
	_log.add_line(LogTexts.saving_throw_rolled_line(event))
	_roll_card.show_roll(RollCardTexts.saving_throw(event))
	AudioManager.play(AudioManager.SWING)
	await _tokens[event.source].lunge(_tokens[event.combatant].position)
	if event.success:
		AudioManager.play(AudioManager.MISS)
		_float(_tokens[event.combatant].position, Texts.FLOAT_MISS, FLOAT_MISS_COLOR)
	view_changed.emit()


func _on_escape_attempted(event: EscapeAttemptedEvent) -> void:
	_log.add_line(LogTexts.escape_line(event))
	_roll_card.show_roll(RollCardTexts.escape(event))
	view_changed.emit()


func _on_grapple_ended(event: GrappleEndedEvent) -> void:
	var line := LogTexts.grapple_ended_line(event)
	if not line.is_empty():
		_log.add_line(line, LOG_MUTED_COLOR)
	view_changed.emit()


func _on_initiative_rolled(event: InitiativeRolledEvent) -> void:
	_initiative_bar.set_order(event.entries)
	_log.add_line(LogTexts.initiative_line(event.entries), LOG_MUTED_COLOR)


func _on_stabilize_attempted(event: StabilizeAttemptedEvent) -> void:
	_log.add_line(LogTexts.stabilize_line(event), LOG_HEAL_COLOR if event.success else LOG_MUTED_COLOR)
	_roll_card.show_roll(RollCardTexts.stabilize(event))
	if event.success:
		AudioManager.play(AudioManager.HEAL)
	_tokens[event.patient].refresh()
	view_changed.emit()


func _on_initiative_swapped(event: InitiativeSwappedEvent) -> void:
	_log.add_line(LogTexts.initiative_swapped_line(event), LOG_MUTED_COLOR)


func _on_combatant_moved(event: CombatantMovedEvent) -> void:
	# Un ennemi caché se déplace sans être vu : son pion reste à sa
	# dernière position connue.
	if event.unseen and event.combatant.side != Combatant.Side.PLAYER:
		return
	_log.add_line(LogTexts.combatant_moved_line(event))
	var points: Array[Vector2] = []
	for cell in event.path:
		points.append(_board.cell_center(cell))
	var token := _tokens[event.combatant]
	token.cell = event.path.back()
	await token.move_along(points)


func _on_attack_rolled(event: AttackRolledEvent) -> void:
	var result := event.result
	_log.add_line(LogTexts.attack_summary(result))
	_log.add_detail(LogTexts.attack_detail(result))
	_roll_card.show_roll(RollCardTexts.attack(result))
	var target_token := _tokens[result.target]
	AudioManager.play(AudioManager.THROW if result.ranged else AudioManager.SWING)
	await _tokens[result.attacker].lunge(target_token.position)
	if not result.hit:
		AudioManager.play(AudioManager.MISS)
		_float(target_token.position, Texts.FLOAT_MISS, FLOAT_MISS_COLOR)
		return
	if result.critical:
		AudioManager.play(AudioManager.CRITICAL)
		_float(target_token.position + Vector2(0, -26), Texts.FLOAT_CRITICAL, FLOAT_CRITICAL_COLOR, 28)
		_shake()
	else:
		AudioManager.play(AudioManager.HIT)
	await target_token.flash()


func _on_damage_dealt(event: DamageDealtEvent) -> void:
	if event.graze:
		_log.add_line(LogTexts.graze_line(event))
		AudioManager.play(AudioManager.GRAZE)
		await _tokens[event.target].flash()
	if event.defense != DamageDefenses.Defense.NONE:
		_log.add_line(LogTexts.damage_defense_line(event))
	_float(_tokens[event.target].position, "−%d" % event.amount, FLOAT_DAMAGE_COLOR)
	_tokens[event.target].refresh()
	view_changed.emit()


func _on_effect_applied(event: EffectAppliedEvent) -> void:
	_log.add_line(LogTexts.effect_applied_line(event))
	view_changed.emit()


func _on_combatant_healed(event: CombatantHealedEvent) -> void:
	_log.add_line(LogTexts.combatant_healed_line(event), LOG_HEAL_COLOR)
	_roll_card.show_roll(RollCardTexts.line_only(LogTexts.combatant_healed_line(event), _is_ours(event.combatant)))
	_float(_tokens[event.combatant].position, "+%d" % event.amount, FLOAT_HEAL_COLOR)
	AudioManager.play(AudioManager.HEAL)
	_tokens[event.combatant].refresh()
	view_changed.emit()


## Un sort de soins : les PV remontent ; à 0 PV, le pion se relève (la
## créature reste à terre : son effet le dit).
func _on_spell_healed(event: SpellHealedEvent) -> void:
	var line := LogTexts.spell_healed_line(event)
	_log.add_line(line, LOG_HEAL_COLOR)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	_float(_tokens[event.target].position, "+%d" % event.amount, FLOAT_HEAL_COLOR)
	AudioManager.play(AudioManager.HEAL)
	if event.woke():
		await _tokens[event.target].rise()
	_tokens[event.target].refresh()
	view_changed.emit()


func _on_font_of_magic_used(event: FontOfMagicUsedEvent) -> void:
	var line := FeatureLogTexts.font_of_magic_used_line(event)
	_log.add_line(line)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	AudioManager.play(AudioManager.INSPIRATION)
	_tokens[event.combatant].refresh()
	view_changed.emit()


## Métamagie : la ligne, la carte ; Sort prudent marque les alliés
## épargnés, avant que la zone ne s'abatte.
func _on_metamagic_used(event: MetamagicUsedEvent) -> void:
	var line := FeatureLogTexts.metamagic_used_line(event)
	_log.add_line(line)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	AudioManager.play(AudioManager.INSPIRATION)
	for spared in event.protected:
		_float(_tokens[spared].position, Texts.FLOAT_SPARED, FLOAT_HEAL_COLOR)
	_tokens[event.combatant].refresh()
	view_changed.emit()


## Étincelle divine : des soins, comme un sort de soins ; contre un ennemi,
## la ligne annonce les dégâts, que la sauvegarde puis les dégâts suivent.
func _on_divine_spark_used(event: DivineSparkUsedEvent) -> void:
	var line := FeatureLogTexts.divine_spark_used_line(event)
	if not event.healing:
		_log.add_line(line)
		_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
		AudioManager.play(AudioManager.SWING)
		view_changed.emit()
		return
	_log.add_line(line, LOG_HEAL_COLOR)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	_float(_tokens[event.target].position, "+%d" % event.amount, FLOAT_HEAL_COLOR)
	AudioManager.play(AudioManager.HEAL)
	if event.woke():
		await _tokens[event.target].rise()
	_tokens[event.target].refresh()
	view_changed.emit()


## Renvoi des morts-vivants : la ligne annonce les sauvegardes, qui suivent.
func _on_turn_undead_used(event: TurnUndeadUsedEvent) -> void:
	var line := FeatureLogTexts.turn_undead_used_line(event)
	_log.add_line(line)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	view_changed.emit()


## Potion de soins : comme un sort de soins, la créature regagne des PV et
## se relève si elle était à 0 PV.
func _on_potion_drunk(event: PotionDrunkEvent) -> void:
	var line := LogTexts.potion_drunk_line(event)
	_log.add_line(line, LOG_HEAL_COLOR)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	_float(_tokens[event.target].position, "+%d" % event.amount, FLOAT_HEAL_COLOR)
	AudioManager.play(AudioManager.HEAL)
	if event.woke():
		await _tokens[event.target].rise()
	_tokens[event.target].refresh()
	view_changed.emit()


## Bouclier : la CA monte avant que l'attaque ne se termine.
## Bénédiction, Bouclier de la foi : la ligne du journal, et l'effet (« Béni ! »,
## « +2 CA ») sur chaque cible.
func _on_effect_spell_cast(event: EffectSpellCastEvent) -> void:
	var line := LogTexts.effect_spell_cast_line(event)
	_log.add_line(line, LOG_TURN_COLOR)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	AudioManager.play(AudioManager.INSPIRATION)
	for target in event.targets:
		_float(_tokens[target].position, Texts.FLOAT_EFFECT_SPELLS[event.spell.target_effect], FLOAT_CRITICAL_COLOR)
		_tokens[target].refresh()
	_tokens[event.combatant].refresh()
	view_changed.emit()


func _on_shield_cast(event: ShieldCastEvent) -> void:
	var line := LogTexts.shield_cast_line(event)
	_log.add_line(line, LOG_TURN_COLOR)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	_float(_tokens[event.combatant].position, Texts.FLOAT_SHIELD, FLOAT_CRITICAL_COLOR)
	AudioManager.play(AudioManager.INSPIRATION)
	_tokens[event.combatant].refresh()
	view_changed.emit()


func _on_spell_stabilized(event: SpellStabilizedEvent) -> void:
	var line := LogTexts.spell_stabilized_line(event)
	_log.add_line(line, LOG_HEAL_COLOR)
	_roll_card.show_roll(RollCardTexts.line_only(line, _is_ours(event.combatant)))
	AudioManager.play(AudioManager.HEAL)
	_tokens[event.target].refresh()
	view_changed.emit()


func _on_inspiration_used(event: InspirationUsedEvent) -> void:
	AudioManager.play(AudioManager.INSPIRATION)
	_log.add_line(LogTexts.inspiration_used_line(event), LOG_TURN_COLOR)


func _on_combatant_downed(event: CombatantDownedEvent) -> void:
	_log.add_line(LogTexts.downed_line(event.combatant), LOG_DOWN_COLOR)
	AudioManager.play(AudioManager.DOWN)
	_tokens[event.combatant].ghost = false
	await _tokens[event.combatant].fall()
	view_changed.emit()


func _on_combatant_died(event: CombatantDiedEvent) -> void:
	_log.add_line(LogTexts.died_line(event), LOG_DOWN_COLOR)
	AudioManager.play(AudioManager.DEATH)
	_tokens[event.combatant].ghost = false
	await _tokens[event.combatant].die()
	view_changed.emit()


func _on_combatant_stabilized(event: CombatantStabilizedEvent) -> void:
	_log.add_line(LogTexts.stabilized_line(event), LOG_MUTED_COLOR)
	view_changed.emit()


func _on_combatant_fell_asleep(event: CombatantFellAsleepEvent) -> void:
	_log.add_line(LogTexts.fell_asleep_line(event), LOG_DOWN_COLOR)
	_tokens[event.combatant].refresh()
	await _tokens[event.combatant].fall()


func _on_combatant_woken(event: CombatantWokenEvent) -> void:
	_log.add_line(LogTexts.woken_line(event))
	view_changed.emit()


func _on_combatant_knocked_out(event: CombatantKnockedOutEvent) -> void:
	_log.add_line(LogTexts.knocked_out_line(event), LOG_DOWN_COLOR)
	_tokens[event.combatant].refresh()
	await _tokens[event.combatant].fall()


## Les ennemis encore debout s'enfuient (EncounterDef.flee_threshold) : leurs
## pions quittent le plateau, comme après Influencer.
func _on_enemies_fled(event: EnemiesFledEvent) -> void:
	_log.add_line(LogTexts.enemies_fled_line(event), LOG_TURN_COLOR)
	for combatant in event.combatants:
		if not _tokens.has(combatant):
			continue
		var token: TokenView = _tokens[combatant]
		_float(token.position, Texts.FLOAT_FLED, FLOAT_HEAL_COLOR)
		_tokens.erase(combatant)
		token.queue_free()
	_initiative_bar.set_order(state.initiative)
	view_changed.emit()


func _on_action_surged(event: ActionSurgedEvent) -> void:
	_log.add_line(FeatureLogTexts.action_surged_line(event))
	_roll_card.show_roll(RollCardTexts.line_only(FeatureLogTexts.action_surged_line(event), _is_ours(event.combatant)))
	_float(_tokens[event.combatant].position, Texts.FLOAT_SURGE, FLOAT_HEAL_COLOR)
	view_changed.emit()


func _on_tactical_mind_used(event: TacticalMindUsedEvent) -> void:
	_log.add_line(FeatureLogTexts.tactical_mind_used_line(event))
	_float(_tokens[event.combatant].position, "+%d" % event.roll, FLOAT_HEAL_COLOR)
	view_changed.emit()


func _on_aftermath_started(event: AftermathStartedEvent) -> void:
	_log.add_line(LogTexts.aftermath_line(event), LOG_TURN_COLOR)


func _on_combatant_recovered(event: CombatantRecoveredEvent) -> void:
	_log.add_line(LogTexts.recovered_line(event), LOG_HEAL_COLOR)
	AudioManager.play(AudioManager.HEAL)
	await _tokens[event.combatant].rise()
	_tokens[event.combatant].refresh()
	view_changed.emit()


func _on_death_save_rolled(event: DeathSaveRolledEvent) -> void:
	var revived := event.revived
	_log.add_line(LogTexts.death_save_rolled_line(event), LOG_HEAL_COLOR if revived else LOG_DOWN_COLOR)
	# Un jet lancé, pas un échec dû à des dégâts reçus à 0 PV.
	if event.roll != null:
		_roll_card.show_roll(RollCardTexts.death_save(event))
	AudioManager.play(AudioManager.HEAL if revived else AudioManager.DEATH_SAVE)
	if revived:
		await _tokens[event.combatant].rise()
	_tokens[event.combatant].refresh()
	view_changed.emit()


func _on_hide_attempted(event: HideAttemptedEvent) -> void:
	_log.add_line(LogTexts.hide_line(event), LOG_MUTED_COLOR)
	_roll_card.show_roll(RollCardTexts.hide(event))
	if event.success:
		AudioManager.play(AudioManager.HIDE)
		_tokens[event.combatant].ghost = true
	view_changed.emit()


## Révélé : le pion quitte sa dernière position connue pour sa vraie case.
func _on_combatant_revealed(event: CombatantRevealedEvent) -> void:
	_log.add_line(LogTexts.combatant_revealed_line(event), LOG_TURN_COLOR)
	AudioManager.play(AudioManager.REVEAL)
	var token := _tokens[event.combatant]
	token.cell = event.cell
	token.position = _board.cell_center(event.cell)
	token.ghost = false
	view_changed.emit()


func _on_search_attempted(event: SearchAttemptedEvent) -> void:
	_log.add_line(LogTexts.search_attempted_line(event))
	_roll_card.show_roll(RollCardTexts.search(event))
	AudioManager.play(AudioManager.SEARCH)
	view_changed.emit()


func _on_empty_cell_attacked(event: EmptyCellAttackedEvent) -> void:
	_log.add_line(LogTexts.empty_cell_attacked_line(event))
	AudioManager.play(AudioManager.SWING)
	await _tokens[event.attacker].lunge(_board.cell_center(event.cell))
	_float(_board.cell_center(event.cell), Texts.FLOAT_MISS, FLOAT_MISS_COLOR)
	view_changed.emit()


func _on_action_taken(event: ActionTakenEvent) -> void:
	_log.add_line(LogTexts.action_line(event))
	view_changed.emit()


func _on_effect_ended(event: EffectEndedEvent) -> void:
	_log.add_line(LogTexts.effect_ended_line(event), LOG_MUTED_COLOR)
	view_changed.emit()
	# Réveillé (Sommeil) : le pion se rallume, toujours à terre.
	if event.effect_id == Effect.ASLEEP and _tokens.has(event.combatant):
		_tokens[event.combatant].refresh()
		await _tokens[event.combatant].rise()


func _on_reaction_triggered(event: ReactionTriggeredEvent) -> void:
	_log.add_line(LogTexts.reaction_triggered_line(event), LOG_MUTED_COLOR)


func _on_reaction_declined(event: ReactionDeclinedEvent) -> void:
	_log.add_line(LogTexts.reaction_declined_line(event), LOG_MUTED_COLOR)


## Texte flottant au-dessus d'un point du plateau.
func _float(at: Vector2, text: String, color: Color, font_size: int = 24) -> void:
	FloatingText.spawn(_tokens_root, at, text, color, font_size)


## Petite secousse du plateau (coup critique). Ne bloque pas le jeu.
func _shake() -> void:
	var tween := create_tween()
	for i in 4:
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE_STRENGTH
		tween.tween_property(_board, "position", board_origin + offset, SHAKE_DURATION / 5.0)
	tween.tween_property(_board, "position", board_origin, SHAKE_DURATION / 5.0)


## Du camp du joueur ? (couleur de la carte de jet)
static func _is_ours(combatant: Combatant) -> bool:
	return combatant.side == Combatant.Side.PLAYER
