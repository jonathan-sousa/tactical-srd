# Règles du SRD et tests

Chaque règle du SRD 5.2.1 implémentée dans le jeu, avec la partie du SRD d'où elle vient et les tests qui la vérifient (fichiers de `tests/rules/`, sauf mention). Les écarts et les décisions de MJ sont dans `docs/rules-deviations.md` ; leurs tests sont cités ici avec la règle concernée.

Les rubriques suivent le SRD : « Playing the Game », « Combat », « Rules Glossary », les classes, les origines, l'équipement, les monstres. Un test cité par son nom se trouve dans le fichier indiqué (`fichier` › `nom du test`).

## Jouer : tests d20 et dés (« Playing the Game »)

| Règle | Tests |
|---|---|
| Dés et expressions de dés (2d6+3), jets reproductibles avec une graine | `dice_test`, `roll_results_test` |
| Modificateur de caractéristique, arrondi à l'inférieur | `abilities_test` |
| Test d20 : avantage (meilleur des deux), désavantage (moins bon) | `dice_test` › `d20_advantage_keeps_highest`, `d20_disadvantage_keeps_lowest` |
| Avantage et désavantage s'annulent, sans se cumuler | `standard_actions_test` › `advantage_and_disadvantage_cancel_out` ; `goblin_features_test` › `no_bonus_die_when_advantage_is_cancelled` |
| Bonus de maîtrise aux tests de compétence, Expertise | `character_values_test` › `fighter_has_every_level_1_feature`, `goblin_has_its_full_stat_block` ; `goblin_features_test` › `an_unlisted_skill_uses_its_ability_modifier` ; `help_check_test` › `sheets_list_their_skill_proficiencies` |
| Jets de sauvegarde : maîtrises de classe, meilleure sauvegarde choisie par la cible | `unarmed_strike_test` › `saving_throw_bonus_adds_proficiency`, `the_target_picks_its_best_save` |
| Jets de sauvegarde des six caractéristiques ; inconscient : échec d'office en Force et Dextérité seulement | `saving_throws_test` |
| Perception passive (10 + bonus) | `hide_test` › `passive_perception_is_10_plus_the_perception_bonus` |
| Inspiration héroïque : relancer un dé | `fighter_features_test` ; `player_choices_test` ; `death_saves_test` › `failed_death_save_offers_heroic_inspiration` |

## Combat : ordre et tour (« Combat »)

| Règle | Tests |
|---|---|
| Initiative : jet de Dextérité, ordre décroissant, égalités | `initiative_test` ; `combat_state_test` › `start_rolls_initiative_and_starts_first_turn` ; `player_choices_test` › `tied_characters_let_the_player_choose_the_order` |
| Surprise : désavantage à l'initiative | `hide_test` (embuscade et surprise) ; `line_of_sight_test` › `ambush_starts_out_of_sight` |
| Tour : déplacement fractionnable, une action, une action bonus, une réaction entre deux tours | `combat_state_test` ; `standard_actions_test` › `only_one_action_per_turn` ; `opportunity_attack_test` › `reaction_comes_back_at_the_start_of_the_reactor_turn` ; `invariants_test` |
| Fin du combat : plus d'ennemi debout, ou plus de personnage conscient | `combat_state_test` › `combat_ends_when_last_enemy_falls` ; `party_test` |
| Groupe : chacun à son tour, le combat continue tant qu'un personnage tient | `party_test` › `fight_goes_on_while_one_party_member_stands` |

## Combat : déplacement et position

| Règle | Tests |
|---|---|
| Déplacement sur la grille : 5 ft par case, diagonales, pas de coin coupé | `grid_pathfinder_test` ; `combat_state_test` › `movement_can_be_split_up_to_speed` |
| Terrain difficile : chaque case coûte le double | `difficult_terrain_test` ; `grid_pathfinder_test` › `entering_difficult_terrain_costs_two_squares` |
| Traverser la case d'un allié ou d'une créature neutralisée, sans s'y arrêter ; l'espace d'une autre créature est un terrain difficile | `party_test` › `can_move_through_an_ally`, `cannot_end_a_move_on_an_ally` ; `difficult_terrain_test` › `an_enemy_crosses_an_incapacitated_creature_as_difficult_terrain` |
| Finir son tour dans l'espace d'une autre créature : à terre | `party_test` › `ending_a_turn_in_an_ally_space_knocks_prone` |
| À terre : ramper (une case de plus par case), se relever (moitié de la vitesse) | `difficult_terrain_test` › `a_prone_creature_crawls_at_double_cost`, `standing_up_ends_crawling` |
| Ligne de vue : un obstacle la coupe | `line_of_sight_test` |

## Combat : actions

| Règle | Tests |
|---|---|
| Foncer, Se désengager, Esquiver | `standard_actions_test` |
| Aider : distraire un ennemi, aider un allié à un test, stabiliser un mourant (Médecine DD 10) | `help_test` ; `help_check_test` |
| Se cacher (Discrétion DD 15, hors de vue), condition Invisible, Chercher | `hide_test` ; `board_info_test` › `hiding_cells_are_out_of_sight_of_every_enemy` |
| Préparer : une action et un déclencheur, joués avec la réaction | `ready_test` ; `readied_plan_test` |
| Étudier (Intelligence, Arcanes pour les Fées) | `study_test` |
| Influencer (Charisme, Intimidation ou Persuasion, contre un hostile) | `influence_test` |
| Magie : lancer un sort d'un objet magique | `magic_test` |
| Magie : lancer un sort avec un emplacement, composantes V et S | `spellcasting_test` |
| Utiliser un objet : interaction gratuite, puis l'action Utiliser | `hands_test` › `picking_up_takes_the_free_interaction_then_the_utilize_action` ; `weapon_pickup_test` |
| Actions proposées seulement quand la situation s'y prête | `situational_actions_test` |

## Combat : attaques

| Règle | Tests |
|---|---|
| Jet d'attaque contre la CA, 20 naturel critique, 1 naturel raté | `attack_resolver_test` |
| Dégâts : dés de l'arme + modificateur ; critique : dés doublés | `attack_resolver_test` › `critical_doubles_dice_but_not_modifier` |
| Attaque au corps à corps : allonge ; à distance : portées normale et longue | `combat_state_test` › `attack_needs_an_adjacent_target` ; `goblin_features_test` › `shortbow_shoots_80_ft_normally_and_up_to_320_ft_with_disadvantage` |
| Désavantage à distance avec un ennemi au contact | `goblin_features_test` › `shortbow_cannot_strike_in_melee_but_shoots_with_disadvantage` |
| Abri partiel (+2 CA) ; abri total derrière un obstacle | `cover_test` ; `board_info_test` › `cover_cells_name_the_low_wall_in_the_way` |
| Attaque d'opportunité en quittant l'allonge ; Se désengager l'évite | `opportunity_attack_test` ; `attack_estimate_test` › `path_leaving_reach_lists_the_opportunity_attacker` |
| Armes lancées et munitions | `hands_test` › `a_javelin_is_drawn_and_thrown_with_the_free_hand` ; `fighter_features_test` › `throwing_a_javelin_uses_one_but_stabbing_does_not` ; `goblin_band_test` |
| Frappe à mains nues, Agripper, Pousser | `unarmed_strike_test` |
| Combat à deux armes (attaque de la main libre en action bonus) | `rogue_test` ; `hands_test` › `off_hand_attack_can_only_use_the_free_interaction` ; `pregenerated_test` › `without_nick_the_off_hand_attack_takes_the_bonus_action` |
| Two-Weapon Fighting : le modificateur s'ajoute aux dégâts de la main libre | `pregenerated_test` › `two_weapon_fighting_adds_the_modifier_to_the_off_hand_damage`, `the_estimate_counts_two_weapon_fighting` |
| Botte Nick : l'attaque de la main libre sans action bonus, une fois par tour | `pregenerated_test` › `nick_makes_the_off_hand_attack_without_the_bonus_action`, `nick_still_works_after_the_bonus_action`, `only_one_extra_attack_per_turn_even_with_nick` |
| Attaquer une créature invisible : à l'aveugle, sur une case | `hide_test` |
| Prévision de l'attaque (chances, dégâts) calculée par le moteur | `attack_estimate_test` |

## Combat : dégâts, 0 PV et repos

| Règle | Tests |
|---|---|
| Monstre à 0 PV : mort ; personnage : inconscient et à terre | `death_saves_test` › `monster_dies_at_zero_hp`, `character_at_zero_hp_falls_unconscious_and_prone` |
| Dégâts massifs | `death_saves_test` › `massive_damage_kills_outright` |
| Jets contre la mort : 1 naturel, 20 naturel, trois réussites ou trois échecs, dégâts à 0 PV | `death_saves_test` |
| Attaque à 5 ft d'un inconscient : avantage et critique | `attack_sequence_test` › `a_hit_on_an_unconscious_target_within_5_feet_is_critical` ; `death_saves_test` |
| Assommer plutôt que tuer (attaque au corps à corps) | `knock_out_test` ; `attack_sequence_test` › `a_non_lethal_melee_attack_knocks_out` |
| Résistance (moitié, arrondie en bas), vulnérabilité (double), immunité (rien) ; la résistance avant la vulnérabilité ; seuls les dégâts subis comptent | `damage_defenses_test` › `resistance_halves_rounding_down`, `vulnerability_doubles`, `resistance_comes_before_vulnerability`, `immunity_ignores_the_damage`, `only_the_damage_taken_counts`, `thorgrim_resists_poison` |
| Empoisonné : désavantage aux attaques et aux tests ; Effrayé : de même avec la source en vue, et pas un pas vers elle ; Charmé : ni attaque, ni sort, ni attaque d'opportunité contre le charmeur, qui l'influence sans désavantage ; condition d'une touche contre une sauvegarde ; Résistance naine et Ascendance féerique | `conditions_test` › `poisoned_attacks_and_checks_have_disadvantage`, `frightened_only_while_the_source_is_in_sight`, `frightened_never_moves_closer_to_the_source`, `charmed_cannot_harm_the_charmer`, `charmed_makes_no_opportunity_attack_against_the_charmer`, `a_charmed_monster_leaves_its_charmer_alone`, `a_hit_poisons_on_a_failed_save`, `a_successful_save_avoids_the_condition`, `a_miss_inflicts_nothing`, `dwarven_resilience_and_fey_ancestry_give_advantage` ; `influence_test` › `the_charmer_influences_without_disadvantage` |
| La presse frappe pour assommer, et laisse en paix un personnage à terre ; tout le groupe assommé, c'est la défaite | `press_gang_test` › `the_press_gang_strikes_to_knock_out`, `other_encounters_still_strike_to_kill`, `the_press_gang_leaves_a_knocked_out_character_alone`, `everyone_knocked_out_is_a_defeat` |
| Fuite des ennemis (décision de MJ) : au seuil de la rencontre, les ennemis debout quittent le combat | `press_gang_test` › `the_rest_flee_once_three_are_down`, `without_a_threshold_they_fight_to_the_last`, `a_ganger_fleeing_during_its_turn_hands_the_turn_over` |
| Pack Tactics : avantage si un allié debout est à 5 ft de la cible | `press_gang_test` › `the_boss_has_pack_tactics` |
| Stabilisé : reprend connaissance plus tard | `party_test` › `victory_wakes_a_stable_party_member_after_hours` |
| Repos court : dés de vie, Second Wind | `short_rest_test` |
| Concentration : sauvegarde de Constitution sur dégâts, brisée à 0 PV | `concentration_test` |

## Conditions (« Rules Glossary »)

| Règle | Tests |
|---|---|
| À terre (Prone) | `difficult_terrain_test` ; `unarmed_strike_test` (Pousser) ; `death_saves_test` |
| Agrippé (Grappled) : vitesse 0, désavantage contre les autres | `unarmed_strike_test` |
| Inconscient (Unconscious) : échec d'office en Force et Dextérité | `unarmed_strike_test` › `an_unconscious_creature_fails_strength_and_dexterity_saves` ; `death_saves_test` |
| Invisible (caché) | `hide_test` |
| En sang (Bloodied) | `health_status_test` ; `influence_test` › `a_bloodied_goblin_hesitates` |

## Guerrier (classe)

| Règle | Tests |
|---|---|
| Great Weapon Fighting | `fighter_features_test` › `great_weapon_fighting_turns_ones_and_twos_into_threes` ; `attack_sequence_test` |
| Second Wind | `fighter_features_test` ; `short_rest_test` › `second_wind_regains_one_use` |
| Fougue (Action Surge) : une action de plus, sauf l'action Magie, une fois entre deux repos | `action_surge_test` |
| Source de magie (Font of Magic) : 2 points de sorcellerie, un repos long les rend ; 2 points font un emplacement de niveau 1 par l'action bonus ; un emplacement devient un point sans action, jamais au-delà du maximum | `font_of_magic_test` |
| Métamagie (Metamagic) : Sort prudent (1 point) épargne autant d'alliés pris dans la zone que le modificateur de Charisme, sans sauvegarde ni dégâts, ni poussée ; Sort accéléré (2 points) lance un sort d'une action par l'action bonus, jamais après un sort de niveau 1 ou plus du même tour, et aucun sort de niveau 1 ou plus ne le suit | `metamagic_test` |
| Sommeil (Sleep) : sphère de 5 ft de rayon, les ennemis seulement, sauvegarde de Sagesse ; ratée, Incapacitated (seul le déplacement reste) jusqu'à la fin de son prochain tour, puis une nouvelle sauvegarde ; ratée, endormi (Unconscious, à terre) ; des dégâts, la fin de la Concentration ou sa minute le réveillent ; une créature au contact le secoue d'une action (Réveiller), et l'IA va réveiller ses alliés | `sleep_test`, `area_test`, `wake_test` |
| Étincelle divine (Divine Spark, Conduit divin) : 1d8 + Sagesse à 30 ft, soins pour un allié, sauvegarde de Constitution et dégâts (la moitié sur une réussite) pour un ennemi, deux utilisations | `divine_spark_test` |
| Immobilisation de personne (Hold Person) et condition Paralysé (Paralyzed) : un humanoïde seulement, sauvegarde de Sagesse, paralysé tant que dure la Concentration, sauvegarde refaite à la fin de chacun de ses tours ; vitesse 0, échec automatique en Force et en Dextérité, avantage contre lui, critique au contact ; bloc du Cultist Fanatic (Milos : Lame du pacte, sort une fois par jour) | `hold_person_test` |
| Injonction (Command), l'ordre « Grovel » : sauvegarde de Sagesse, puis, au prochain tour de la cible, à terre et fin du tour ; l'ordre se perd si elle tombe à 0 PV ; deux fois par jour pour Milos (Cultist Fanatic), après Immobilisation de personne pour son IA | `command_test` |
| Renvoi des morts-vivants (Turn Undead, Conduit divin) : morts-vivants ennemis à 30 ft, sauvegarde de Sagesse, effrayé et neutralisé une minute, fuite ; fin sur des dégâts, un Clerc neutralisé ou mort ; immunités du squelette (Empoisonné, Épuisement) | `turn_undead_test` |
| Esprit tactique (Tactical Mind) : 1d10 sur un test de caractéristique raté, Second souffle dépensé seulement s'il réussit alors, en combat et dans le récit | `tactical_mind_test` |
| Ruse (Cunning Action) : Foncer, Se désengager ou Se cacher par une action bonus | `cunning_action_test` ; `combat_scene_actions_test` › `cunning_action_dashes_with_the_bonus_action_first` |
| Weapon Mastery : Graze, Sap, Slow | `fighter_features_test` |
| Maîtrise des armes selon leur catégorie | `weapon_pickup_test` › `fighter_is_proficient_with_a_dagger_but_has_not_its_mastery` |

## Roublard (classe)

| Règle | Tests |
|---|---|
| Attaque sournoise | `rogue_test` › `sneak_attack_when_an_ally_is_next_to_the_target` ; `attack_sequence_test` |
| Expertise (Discrétion, Perception) | `rogue_test` |
| Weapon Mastery : Vex | `rogue_test` › `vex_gives_advantage_on_the_next_attack_against_that_target` |
| Maîtrise des armes (courantes, de guerre Finesse ou Légères) | `weapon_pickup_test` › `rogue_is_proficient_with_martial_finesse_or_light_weapons` |

## Ensorceleur (classe)

| Règle | Tests |
|---|---|
| Incantation : emplacements de sort de niveau 1, rendus au repos long | `spellcasting_test` |
| Emplacements selon le niveau (3 au niveau 2) ; montée de niveau par changement de fiche : PV, dé de vie, emplacement en plus, capacité nouvelle complète, relue par la sauvegarde | `level_up_test` |
| Sorts mineurs : à volonté, sans emplacement | `cantrips_test` › `cantrips_need_no_slot`, `a_readied_cantrip_needs_no_slot_and_uses_the_spell_range` |
| Jet d'attaque de sort : Charisme + maîtrise, règles d'une attaque, sans capacités d'arme | `cantrips_test` › `the_spell_attack_bonus_is_charisma_and_proficiency`, `a_ranged_spell_attack_next_to_an_enemy_has_disadvantage`, `a_critical_hit_doubles_the_spell_dice`, `weapon_features_do_not_apply_to_spells` |
| Trait de feu, Rayon de givre, Poigne électrique | `cantrips_test` › `fire_bolt_hits_without_spending_a_slot`, `ray_of_frost_slows_until_the_casters_next_turn`, `a_shocked_enemy_makes_no_opportunity_attack` |
| DD des sorts : 8 + Charisme + maîtrise | `area_spells_test` › `the_sorcerers_spell_save_dc_is_twelve` |
| Zones d'effet : cône et cube sur la grille, sans la case d'origine | `area_test` › `cone_straight_ahead_covers_five_cells`, `cone_on_the_diagonal_covers_six_cells`, `cube_straight_ahead_has_the_caster_at_the_middle_of_a_face`, `area_never_includes_the_casters_cell` |
| Zone arrêtée par l'abri total, abri partiel en Dextérité | `area_spells_test` › `an_obstacle_shelters_the_cells_behind_it`, `the_chance_to_fail_counts_half_cover_against_dexterity` |
| Mains brûlantes : sauvegarde de Dextérité, moitié sur une réussite, alliés compris | `area_spells_test` › `burning_hands_saves_in_initiative_order_then_rolls_damage_once`, `burning_hands_hits_allies_in_the_cone_too` |
| Vague tonnante : sauvegarde de Constitution, poussée de 10 ft | `area_spells_test` › `thunderwave_pushes_the_farthest_first`, `thunderwave_pushes_diagonally_and_stops_at_an_obstacle` |
| Bouclier : réaction quand une attaque touche, +5 à la CA contre elle aussi, un 20 naturel touche quand même | `shield_test` › `a_hit_offers_shield_to_the_target`, `shield_raises_the_armor_class_against_the_triggering_attack`, `a_hit_that_beats_the_new_armor_class_still_hits`, `a_natural_twenty_still_hits` |
| Bouclier : jusqu'au début du prochain tour du lanceur ; aucun dégât de Projectile magique | `shield_test` › `shield_lasts_until_the_start_of_the_casters_next_turn`, `a_shielded_creature_takes_no_damage_from_magic_missile` |
| Bouclier demande la réaction et un emplacement ; il compte pour le tour où il est lancé | `shield_test` › `no_shield_without_a_reaction_or_a_slot`, `a_slot_spent_on_the_enemys_turn_leaves_the_casters_own_turn_free` |
| Un seul emplacement de sort par tour ; un sort mineur reste possible | `healing_spells_test` › `only_one_spell_slot_per_turn`, `a_cantrip_still_follows_a_spell_slot`, `the_slot_comes_back_on_the_next_turn` |

## Clerc (classe)

| Règle | Tests |
|---|---|
| Incantation par la Sagesse : Épargner les mourants, Flamme sacrée, Soins, Mot de guérison, Éclair traçant, Bénédiction | `healing_spells_test` › `the_cleric_knows_two_cantrips_and_four_level_one_spells` |
| Soins : 2d8 + Sagesse au contact, sans dépasser le maximum, soi-même compris | `healing_spells_test` › `cure_wounds_heals_two_d8_plus_wisdom_and_spends_a_slot`, `healing_never_goes_past_the_maximum`, `cure_wounds_needs_a_touch`, `the_cleric_can_cure_their_own_wounds` |
| Mot de guérison : action bonus, 60 ft, 2d4 + Sagesse, sans composante somatique | `healing_spells_test` › `healing_word_is_a_bonus_action_at_sixty_feet`, `healing_word_reaches_no_farther_than_sixty_feet`, `healing_word_needs_the_bonus_action`, `healing_word_needs_no_free_hand` |
| Regagner des PV à 0 PV fait reprendre connaissance ; on reste à terre | `healing_spells_test` › `healing_wakes_a_dying_creature_who_stays_prone` |
| Flamme sacrée : 60 ft, sauvegarde de Dextérité sans abri, 1d8 radiants sur un échec, rien sur une réussite | `cleric_spells_test` › `sacred_flame_deals_one_d8_radiant_on_a_failed_save`, `sacred_flame_does_nothing_on_a_successful_save`, `sacred_flame_ignores_cover`, `sacred_flame_reaches_sixty_feet_and_spends_no_slot`, `sacred_flame_needs_to_see_the_target` |
| Éclair traçant : attaque de sort à distance, 4d6 radiants ; la prochaine attaque contre la cible a l'avantage, avant la fin du prochain tour du lanceur | `cleric_spells_test` › `guiding_bolt_deals_four_d6_and_spends_a_slot`, `a_miss_leaves_the_target_unlit`, `the_next_attack_against_the_lit_target_has_advantage_whoever_makes_it`, `the_light_fades_at_the_end_of_the_casters_next_turn` |
| Sorcellerie innée : action bonus, deux utilisations, une minute ; avantage aux attaques de sort, +1 au DD des sorts | `innate_sorcery_test` › `innate_sorcery_takes_the_bonus_action_and_a_use`, `two_uses_only`, `only_a_sorcerer_has_it`, `spell_attacks_have_advantage_but_not_weapons`, `the_spell_save_dc_rises_by_one`, `it_lasts_one_minute` |
| Épargner les mourants : 15 ft, une créature mourante devient stable | `healing_spells_test` › `spare_the_dying_stabilizes_without_a_slot`, `spare_the_dying_reaches_fifteen_feet`, `spare_the_dying_needs_a_dying_creature` |

## Origines : espèces, historiques, dons

| Règle | Tests |
|---|---|
| Humain : Inspiration héroïque, Skillful, Versatile | `fighter_features_test` ; `help_check_test` › `sheets_list_their_skill_proficiencies` |
| Halfelin : Chance, Discrétion naturelle | `rogue_test` › `a_one_on_an_attack_asks_for_luck`, `rogue_can_hide_behind_a_larger_ally` |
| Savage Attacker | `fighter_features_test` › `savage_attacker_lets_the_attacker_pick_a_roll` |
| Alert : échange d'initiative avec un allié | `rogue_test` › `swapping_exchanges_the_two_initiatives` |
| Gnome : Ruse gnome (avantage aux sauvegardes d'Intelligence, de Sagesse et de Charisme) | `pregenerated_test` › `gnomish_cunning_gives_advantage_on_mental_saving_throws` |
| Nain : Robustesse naine ; Elfe : Sens aiguisés ; historiques Acolyte, Soldat, Criminel, Sage | `fixtures_parity_test` (les fiches des quatre prétirés) |
| Magic Initiate : un sort de niveau 1 lancé une fois sans emplacement, rendu par le repos long ; il se lance aussi avec un emplacement | `healing_spells_test` › `magic_initiate_casts_cure_wounds_once_without_a_slot`, `the_free_cast_is_not_the_spell_slot_of_the_turn`, `once_the_free_cast_is_used_cure_wounds_takes_a_slot`, `the_free_cast_only_works_for_its_spell`, `a_long_rest_restores_the_free_cast` ; `shield_test` › `magic_initiate_casts_shield_once_without_a_slot` |
| Bénédiction : jusqu'à trois créatures à 30 ft, +1d4 aux jets d'attaque et de sauvegarde, Concentration jusqu'à une minute ; une nouvelle Concentration, une sauvegarde ratée ou la chute y mettent fin | `bless_test` › `bless_blesses_up_to_three_creatures_under_concentration`, `targets_are_distinct_within_range_and_at_most_three`, `a_blessed_attack_adds_a_d4`, `a_blessed_saving_throw_adds_a_d4`, `a_blessed_death_save_adds_a_d4_but_a_natural_1_still_fails_twice`, `losing_concentration_ends_the_blessing`, `the_blessing_ends_when_the_caster_drops`, `the_blessing_lasts_one_minute`, `readying_a_spell_ends_the_blessing`, `a_blessed_attacker_hits_more_often`, `the_ai_blesses_itself_and_its_nearest_allies` |
| Bouclier de la foi : action bonus, une créature à 60 ft, +2 à la CA, Concentration jusqu'à 10 minutes ; le cinquième sort préparé de Thorgrim au niveau 2 | `shield_of_faith_test` |

## Équipement : armes, armures, objets

| Règle | Tests |
|---|---|
| Propriété Polyvalente : le dé entre parenthèses à deux mains, au corps à corps | `pregenerated_test` › `a_versatile_weapon_deals_its_two_handed_die_with_a_free_hand`, `a_versatile_weapon_with_the_other_hand_busy_deals_its_one_handed_die` |
| Propriétés des armes : Finesse, Lourde, Deux mains, Lancer, Munitions, Légère | `weapon_pickup_test` › `finesse_keeps_dexterity_when_it_is_better`, `a_heavy_weapon_under_strength_13_has_disadvantage` ; `hands_test` |
| Mains : tenir, sortir et ranger une arme | `hands_test` |
| Ramasser n'importe quelle arme ; une arme trouvée est gardée | `weapon_pickup_test` |
| Armure : CA de base, plus la Dextérité selon la catégorie (légère, intermédiaire, lourde) ; sans armure, 10 + Dextérité | `combatant_test` › `armor_class_comes_from_the_armor_or_the_stat_block`, `armor_categories_add_dexterity_differently` |
| Armure : désavantage en Discrétion (cotte de mailles) | `help_check_test` › `help_cancels_the_armor_disadvantage_on_stealth` |
| Bouclier : +2 à la CA (le sort Bouclier s'y ajoute), une main occupée : une arme Polyvalente d'une main, pas d'arme à Deux mains ; agripper range l'arme, jamais le bouclier ; le symbole sacré sur le bouclier fait les gestes des sorts | `shields_test` › `a_shield_adds_two_to_armor_class`, `the_shield_spell_adds_to_the_shield`, `a_shield_takes_a_hand`, `a_versatile_weapon_stays_one_handed_with_a_shield`, `no_two_handed_weapon_with_a_shield`, `the_holy_symbol_on_the_shield_performs_the_gestures`, `grappling_stows_the_weapon_never_the_shield` ; `texts_test` › `the_hands_line_shows_the_shield` |
| Arme +1 : bonus aux jets d'attaque et de dégâts (main libre comprise) ; bouclier +1 : bonus à la CA | `magic_bonus_test` › `a_magic_weapon_adds_its_bonus_to_the_attack_roll`, `a_magic_weapon_adds_its_bonus_to_the_damage`, `a_magic_weapon_hits_and_deals_its_bonus`, `a_magic_shield_adds_its_bonus_to_armor_class` ; `roll_card_texts_test` › `a_magic_weapon_shows_its_bonus` |
| Potion de soins : action bonus, la boire ou la faire boire à une créature à 5 ft, 2d4 + 2 PV ; un mourant reprend connaissance ; bue, elle ne revient pas | `potion_test` › `drinking_a_potion_heals_two_d4_plus_two_as_a_bonus_action`, `a_potion_given_to_a_dying_ally_wakes_it`, `a_potion_reaches_no_farther_than_five_feet`, `a_potion_needs_the_bonus_action`, `the_last_potion_is_gone`, `a_drunk_potion_does_not_come_back`, `potions_found_in_the_story_add_up`, `a_potion_is_recorded` ; `texts_test` › `potion_lines` |
| Baguette de projectiles magiques : charges, dernière charge | `magic_test` ; `concentration_test` |

## Monstres

| Règle | Tests |
|---|---|
| Gobelin guerrier : +1d4 avec l'avantage, Nimble Escape, arc court | `goblin_features_test` |
| Sbire gobelin : dagues au contact ou lancées | `goblin_band_test` |
| Les monstres n'ont pas de Weapon Mastery | `goblin_features_test` › `goblin_has_no_weapon_mastery` |
| Types de créatures (les gobelins sont des Fées) | `study_test` › `goblins_are_fey_known_through_arcana` |

## Décisions de MJ (voir `docs/rules-deviations.md`)

| Décision | Tests |
|---|---|
| Trouver un caché : vue dégagée, Perception passive, heurt | `hide_test` |
| Foncer et Se désengager préparés | `ready_test` ; `readied_plan_test` › `dash_and_disengage_are_moves_with_or_without_disengaging` |
| Influencer : qui hésite, refus annoncé d'avance | `influence_test` |
| Étudier : DD 10, connaissance gardée toute la partie | `study_test` |
| IA des ennemis | `enemy_ai_test` ; `goblin_band_test` |

## Tests transversaux

| Ce qui est vérifié | Tests |
|---|---|
| Après chaque action de 300 combats simulés, les règles tiennent (PV, budget d'actions, réactions…) | `invariants_test` |
| Une graine par comportement attendu (embuscade, Nimble Escape, Second souffle…) | `reference_combats_test` |
| Enregistrement et rejeu d'un combat | `combat_record_test` |
| Un combat terminé est libéré de la mémoire | `memory_test` |
| Aucun script de règles n'est un nœud | `architecture_test` |
| La scène de combat joue le même combat que le simulateur | `tests/scenes/combat_scene_actions_test.gd` › `demo_mode_plays_the_same_fight_as_the_simulator` |
