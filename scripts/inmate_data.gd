class_name InmateData
extends Resource

## One prisoner as the simulation sees him. No scene nodes in here.
@export var index := 0
@export var cell := -1 ## -1 means he is not in custody.
@export var bed := 0
@export var seconds_left := 0.0
@export var term_seconds := 0.0
@export var category := "short" ## short, medium, long or life.
@export var is_lifer := false
@export var away_seconds := 0.0 ## Time since release, before he can be caught again.
