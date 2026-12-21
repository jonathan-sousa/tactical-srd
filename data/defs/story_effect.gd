## Effet joué à l'arrivée dans un passage du récit (PassageDef) : lever ou
## baisser un drapeau, donner un objet à un personnage, faire prendre un
## repos court ou long au groupe (SRD « Short Rest », « Long Rest », voir
## ShortRest et LongRest), remplir ou vider la bourse du groupe, exposer le
## groupe ou un personnage à un danger (un jet de sauvegarde, des dégâts en
## cas d'échec, voir StoryRun.save), lui donner une aide de jeu, faire
## monter un personnage de niveau (il change de fiche).
##
## Les valeurs de `Kind` sont écrites dans les `.tres` : une nouvelle sorte
## s'ajoute à la fin.
class_name StoryEffect
extends Resource

enum Kind {
	SET_FLAG, CLEAR_FLAG, GIVE_ITEM, SHORT_REST, LONG_REST, GAIN_GOLD, PAY_GOLD, SAVING_THROW, GIVE_HANDOUT, LEVEL_UP
}

@export var kind: StoryEffect.Kind = StoryEffect.Kind.SET_FLAG
## Le drapeau, pour SET_FLAG et CLEAR_FLAG.
@export var flag: StringName
## L'objet donné, pour GIVE_ITEM, et le personnage qui le reçoit (id de
## fiche). Pour SAVING_THROW, le seul personnage exposé au danger ; vide :
## tout le groupe. Pour LEVEL_UP, le personnage qui monte de niveau (id de
## sa fiche actuelle).
@export var item: ItemDef
## Ou, pour GIVE_ITEM, le bouclier donné, que le personnage porte aussitôt
## à la place du sien (PartyMember.shield).
@export var armor: ArmorDef
@export var to: StringName
## Sa fiche du niveau suivant, pour LEVEL_UP (SRD « Level Advancement » :
## une fiche par niveau et par prétiré, pas de compteur d'expérience).
@export var character: CharacterDef
## L'aide de jeu donnée au groupe, pour GIVE_HANDOUT.
@export var handout: HandoutDef
## Pièces d'or gagnées (GAIN_GOLD) ou payées (PAY_GOLD) ; on ne paie
## jamais plus que la bourse n'en contient.
@export var gold: int = 0
## Le jet de sauvegarde d'un danger (SAVING_THROW) : la caractéristique et
## le DD.
@export var ability: Abilities.Ability = Abilities.Ability.DEXTERITY
@export var dc: int = 10
## Les dégâts d'un jet raté (« 1d6 »), et leur type. Vide : aucun.
@export var damage: String = ""
@export var damage_type: DamageType.Type = DamageType.Type.BLUDGEONING
