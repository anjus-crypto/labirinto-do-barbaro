extends Node2D
## Outros exploradores perdidos dentro do Labirinto.

var main: Node
var kind := "ferido"      # ferido, mercador, parceiro, andarilho
var who := ""
var race := "humano"


func _ready() -> void:
	add_to_group("explorers")
