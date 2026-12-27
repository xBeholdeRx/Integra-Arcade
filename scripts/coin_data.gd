class_name CoinData
extends RefCounted

## Данные одной монеты на доске: клетка и фигура, за которую даётся бонус +30.

var cell: Vector2i
var target_piece: ChessRules.PieceType


func _init(p_cell: Vector2i, p_target_piece: ChessRules.PieceType) -> void:
	cell = p_cell
	target_piece = p_target_piece
