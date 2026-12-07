## Ce que montre la carte de jet : qui lance quoi, contre quelle difficulté,
## les dés, le détail du bonus, le total et le tampon. Préparé par
## RollCardTexts à partir d'un événement ; la carte (RollCard) ne fait que
## l'afficher et l'animer.
class_name RollCardContent
extends RefCounted

## Le jet arrange-t-il le joueur ? Il se lit de son côté : un ennemi qui
## rate est une bonne nouvelle.
enum Mood { GOOD, BAD, CRITICAL }

## « Guerrier attaque (Épée à deux mains) ».
var headline := ""
## Les d20 lancés : un seul, ou deux avec l'avantage ou le désavantage.
## Vide pour un jet sans d20 (soins, projectiles magiques).
var dice: Array[int] = []
## Le dé retenu parmi `dice`.
var kept := 0
## « CA » ou « DD », le nombre à atteindre et ce qu'il désigne (la cible,
## l'agrippeur). Pas de difficulté : `against_number` vaut 0.
var against_label := ""
var against_number := 0
var against_name := ""
## Le détail du bonus, une ligne par part : « + 3 Force ».
var bonus_lines: PackedStringArray = []
var total := 0
## « TOUCHÉ », « RÉUSSI »… vide pour un jet sans issue.
var stamp := ""
var mood := Mood.GOOD
## Ce qui suit le jet (dégâts, avantage, Chance), une ligne par élément.
var detail_lines: PackedStringArray = []


func has_d20() -> bool:
	return not dice.is_empty()


func detail() -> String:
	return "\n".join(detail_lines)


static func mood_of(good_for_player: bool, critical: bool = false) -> Mood:
	if not good_for_player:
		return Mood.BAD
	return Mood.CRITICAL if critical else Mood.GOOD
