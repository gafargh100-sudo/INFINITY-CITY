class_name CellData
extends Resource

@export var index := 0
@export var capacity := 2
## The door stays open this long after a release while the man is processed out.
@export var transfer_left := 0.0
## Seconds until each newly caught man for this cell arrives.
@export var intake_waits: Array[float] = []
