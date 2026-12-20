## Don d'origine Magic Initiate (SRD « Feats ») : deux sorts mineurs et un
## sort de niveau 1 d'une liste de sorts (Clerc, Druide ou Magicien). Le
## sort de niveau 1 est toujours préparé ; on le lance une fois sans
## emplacement, et cet usage revient au repos long (`uses`, 1). On peut aussi
## le lancer avec un emplacement.
##
## Les trois sorts sont sur la fiche (CharacterDef.spells), lancés avec la
## caractéristique d'incantation de la fiche : le prétiré a choisi celle de
## sa classe. Ce script ne dit que lequel se lance sans emplacement.
## CastSpellAction prend d'abord cet usage, puis un emplacement : l'un et
## l'autre reviennent au repos long, rien ne se perd.
class_name MagicInitiateFeature
extends Feature

@export var spell: SpellDef
