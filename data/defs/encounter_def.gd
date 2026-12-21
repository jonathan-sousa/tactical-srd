## Une rencontre : la carte (taille et cases bloquées) et qui commence où.
##
## La carte est décrite par des données plutôt que par une scène : le moteur
## de règles peut ainsi calculer déplacements et combat sans rien afficher.
## La grille visible du J3 est construite à partir de ces champs.
##
## Ajouter un ennemi = ajouter une ligne à `enemies`, sans code.
class_name EncounterDef
extends Resource

## Décors du plateau, dans l'ordre des rangées de la planche de tuiles : le
## sol, les obstacles, le terrain difficile et les murets changent de dessin,
## pas de règle.
const FOREST := &"forest"
const DOCKS := &"docks"
const STREET := &"street"
const DUNGEON := &"dungeon"
const SCENERIES: Array[StringName] = [FOREST, DOCKS, STREET, DUNGEON]

@export var id: StringName
## Largeur et hauteur en cases.
@export var grid_size: Vector2i = Vector2i(12, 8)
## Obstacles : cases infranchissables, qui bloquent aussi la vue (abri
## total).
@export var blocked_cells: Array[Vector2i] = []
## Murets : infranchissables, mais on voit par-dessus. Un muret entre
## l'attaquant et sa cible lui donne un abri partiel (+2 CA).
@export var low_walls: Array[Vector2i] = []
## Terrain difficile (broussailles) : on y passe, mais chaque case coûte 2
## cases de déplacement (SRD « Difficult Terrain »). Ne gêne pas la vue.
@export var difficult_cells: Array[Vector2i] = []
## Décor du plateau (SCENERIES) : la forêt, les quais, la rue, un souterrain.
@export var scenery: StringName = FOREST
## Cases de départ des personnages joueurs, dans l'ordre du groupe : la
## première pour le premier personnage, etc.
@export var player_starts: Array[Vector2i] = []
## Embuscade : au début du combat, chaque ennemi hors de vue du joueur tente
## de se cacher. S'il y parvient, le joueur est surpris (SRD « Surprise »).
@export var ambush: bool = false
## Faux : les ennemis frappent pour assommer, au corps à corps (SRD
## « Knocking Out a Creature ») ; un personnage qu'ils font tomber reste à
## 1 PV, inconscient. La presse veut des recrues vivantes.
@export var lethal: bool = true
## Les ennemis encore debout s'enfuient dès que ce nombre d'entre eux est
## hors de combat (mort, assommé) : le combat est gagné. 0 : ils se battent
## jusqu'au dernier. Décision de MJ (le SRD laisse le moral au MJ).
@export var flee_threshold: int = 0
## Le chef : dès qu'un ennemi de cette fiche est hors de combat (mort,
## assommé), ceux qui tiennent encore debout s'enfuient. Aucun : pas de
## chef. Les Boucliers jaunes tiennent jusqu'à la chute de Rittoro.
@export var leader: CharacterDef
@export var enemies: Array[EnemyPlacement] = []
