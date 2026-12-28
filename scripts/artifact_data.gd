class_name ArtifactData
extends RefCounted

## Модель редкого рунного артефакта подземелья на доске.
## Подбирается любой фигурой, исчезает по истечении moves_left ходов.

enum ArtifactType {
	SHIELD,
	HOURGLASS,
	QUEEN_CROWN,
	TELEPORT,
}

const ALL_TYPES: Array[ArtifactType] = [
	ArtifactType.SHIELD,
	ArtifactType.HOURGLASS,
	ArtifactType.QUEEN_CROWN,
	ArtifactType.TELEPORT,
]

var cell: Vector2i
var artifact_type: ArtifactType
var moves_left: int


func _init(p_cell: Vector2i, p_type: ArtifactType, p_moves_left: int = 6) -> void:
	cell = p_cell
	artifact_type = p_type
	moves_left = p_moves_left


static func get_artifact_name(t: ArtifactType) -> String:
	match t:
		ArtifactType.SHIELD:
			return "Щит Эгиды"
		ArtifactType.HOURGLASS:
			return "Песочные часы"
		ArtifactType.QUEEN_CROWN:
			return "Корона Ферзя"
		ArtifactType.TELEPORT:
			return "Руна телепортации"
	return "Артефакт"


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
	return Color.WHITE
