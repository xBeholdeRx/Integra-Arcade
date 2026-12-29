class_name ArtifactData
extends RefCounted

## Модель редкого рунного артефакта подземелья на доске.
## Подбирается любой фигурой, исчезает по истечении moves_left ходов.

enum ArtifactType {
	SHIELD,
	HOURGLASS,
	QUEEN_CROWN,
	TELEPORT,
	FIRE_CURSE,
}

const ALL_TYPES: Array[ArtifactType] = [
	ArtifactType.SHIELD,
	ArtifactType.HOURGLASS,
	ArtifactType.QUEEN_CROWN,
	ArtifactType.TELEPORT,
]

const DUEL_TYPES: Array[ArtifactType] = [
	ArtifactType.SHIELD,
	ArtifactType.HOURGLASS,
	ArtifactType.QUEEN_CROWN,
	ArtifactType.TELEPORT,
	ArtifactType.FIRE_CURSE,
]

var cell: Vector2i
var artifact_type: ArtifactType
var moves_left: int
var shared_id: int = -1


func _init(p_cell: Vector2i, p_type: ArtifactType, p_moves_left: int = 6, p_shared_id: int = -1) -> void:
	cell = p_cell
	artifact_type = p_type
	moves_left = p_moves_left
	shared_id = p_shared_id


static func get_artifact_name(t: ArtifactType) -> String:
	match t:
		ArtifactType.SHIELD:
			return Loc.tr_pair("Щит Эгиды", "Aegis Shield")
		ArtifactType.HOURGLASS:
			return Loc.tr_pair("Песочные часы", "Hourglass")
		ArtifactType.QUEEN_CROWN:
			return Loc.tr_pair("Корона Ферзя", "Queen's Crown")
		ArtifactType.TELEPORT:
			return Loc.tr_pair("Руна телепортации", "Teleport Rune")
		ArtifactType.FIRE_CURSE:
			return Loc.tr_pair("Руна Огня", "Fire Rune")
	return Loc.tr_pair("Артефакт", "Artifact")


static func get_artifact_color(t: ArtifactType) -> Color:
	match t:
		ArtifactType.SHIELD:
			return Color(0.28, 0.78, 1.0, 1.0)
		ArtifactType.HOURGLASS:
			return Color(0.24, 0.92, 0.84, 1.0)
		ArtifactType.QUEEN_CROWN:
			return Color(1.0, 0.84, 0.28, 1.0)
		ArtifactType.TELEPORT:
			return Color(0.78, 0.42, 1.0, 1.0)
		ArtifactType.FIRE_CURSE:
			return Color(1.0, 0.34, 0.16, 1.0)
	return Color.WHITE
