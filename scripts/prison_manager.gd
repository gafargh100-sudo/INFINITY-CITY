extends Node
## Who is in which cell, for how much longer, and who comes next. This is pure
## data on a one second timer, so sentences run while you are across town.
## Cells 0-24 are ordinary; 25 is the holding cell used when all are full.

signal inmate_released(inmate: InmateData, cell: int)
signal intake_assigned(inmate: InmateData, cell: int)
signal player_cell_changed(cell: int)
signal cell_transfer_changed(cell: int, open: bool)
signal log_changed

const DATA = preload("res://scripts/prison_data.gd")
const CELL_COUNT := 25
const HOLDING := 25
const NO_CELL := -1
const START_INMATES := 44
## Real seconds. The player's own sentence is 1200.
const TERMS := {"short": [150.0, 420.0], "medium": [600.0, 1500.0], "long": [1800.0, 4200.0]}
const TRANSFER := [30.0, 60.0]
const INTAKE_AFTER := [20.0, 90.0]
const AWAY_AT_LEAST := 60.0
const LOG_LENGTH := 8

var cells: Array[CellData] = []
var inmates: Array[InmateData] = [] ## One per name in PrisonData, by index.
var player_cell := NO_CELL
var player_bed := 0
var activity_log: Array[String] = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	if inmates.is_empty():
		reset()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(tick.bind(1.0))
	add_child(timer)


func capacity_of(cell: int) -> int:
	return 4 if cell < DATA.CROWDED_CELLS else 2


func _blank() -> void:
	cells.clear()
	inmates.clear()
	activity_log.clear()
	player_cell = NO_CELL
	player_bed = 0
	for cell in CELL_COUNT:
		var data := CellData.new()
		data.index = cell
		data.capacity = capacity_of(cell)
		cells.append(data)
	for index in DATA.PRISONERS.size():
		var inmate := InmateData.new()
		inmate.index = index
		inmate.is_lifer = DATA.is_lifer(index)
		inmate.category = "life" if inmate.is_lifer else "short"
		inmates.append(inmate)


## A fresh block: somebody in every cell on both sides, and a few names spare.
func reset() -> void:
	_blank()
	var order: Array = range(inmates.size())
	_shuffle(order)
	# Lifers first, so every one of them is inside.
	order.sort_custom(func(a, b): return int(inmates[a].is_lifer) > int(inmates[b].is_lifer))
	var spread: Array = range(CELL_COUNT)
	_shuffle(spread)
	for i in START_INMATES:
		var inmate := inmates[order[i]]
		var cell: int = spread[i] if i < CELL_COUNT else NO_CELL
		if cell == NO_CELL:
			var open: Array = range(CELL_COUNT).filter(func(c): return free_beds(c) > 0)
			cell = open[rng.randi() % open.size()]
		_house(inmate, cell)
		if not inmate.is_lifer:
			# Part way through, so they do not all leave together.
			inmate.seconds_left = maxf(45.0, inmate.term_seconds * rng.randf_range(0.1, 1.0))
	for inmate in inmates:
		inmate.away_seconds = AWAY_AT_LEAST


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: Variant = list[i]
		list[i] = list[j]
		list[j] = held


func _house(inmate: InmateData, cell: int) -> void:
	inmate.cell = cell
	inmate.bed = _spare_bed(cell, inmate)
	if inmate.is_lifer:
		inmate.category = "life"
		inmate.term_seconds = 0.0
		inmate.seconds_left = 0.0
		return
	var roll := rng.randf()
	inmate.category = "short" if roll < 0.45 else ("medium" if roll < 0.8 else "long")
	var span: Array = TERMS[inmate.category]
	inmate.term_seconds = rng.randf_range(span[0], span[1])
	inmate.seconds_left = inmate.term_seconds


func _spare_bed(cell: int, skip: InmateData = null) -> int:
	var taken: Array = []
	for other in inmates:
		if other != skip and other.cell == cell:
			taken.append(other.bed)
	if player_cell == cell:
		taken.append(player_bed)
	var bed := 0
	while bed in taken:
		bed += 1
	return mini(bed, 3)


func occupants(cell: int) -> Array[InmateData]:
	var found: Array[InmateData] = []
	for inmate in inmates:
		if inmate.cell == cell:
			found.append(inmate)
	return found


func free_beds(cell: int) -> int:
	return capacity_of(cell) - occupants(cell).size() - (1 if player_cell == cell else 0)


## Cells that can take somebody now; ones mid-transfer only if nothing else is free.
func valid_cells() -> Array:
	var free: Array = range(CELL_COUNT).filter(func(c): return free_beds(c) > 0)
	var settled: Array = free.filter(func(c): return cells[c].transfer_left <= 0.0)
	return settled if not settled.is_empty() else free


func cellmates() -> Array[InmateData]:
	if player_cell < 0 or player_cell >= CELL_COUNT:
		var none: Array[InmateData] = []
		return none
	return occupants(player_cell)


func assign_player() -> int:
	player_cell = NO_CELL
	var open := valid_cells()
	var cell: int = HOLDING if open.is_empty() else open[rng.randi() % open.size()]
	_put_player(cell)
	return cell


## For saves made before cells were assigned at random.
func ensure_player_cell() -> void:
	if player_cell == NO_CELL:
		assign_player()


func _put_player(cell: int) -> void:
	player_cell = NO_CELL
	player_bed = 0 if cell == HOLDING else _spare_bed(cell)
	player_cell = cell
	var mates := cellmates()
	if cell == HOLDING:
		_log("Every cell is full. You are held in the holding cell.")
	elif mates.is_empty():
		_log("You were put in cell %d. You have it to yourself." % (cell + 1))
	else:
		_log("You were put in cell %d with %s." % [cell + 1, ", ".join(mates.map(func(m): return name_of(m)))])
	player_cell_changed.emit(player_cell)


func release_player() -> void:
	if player_cell == NO_CELL:
		return
	player_cell = NO_CELL
	player_cell_changed.emit(player_cell)


func name_of(inmate: InmateData) -> String:
	return str(DATA.PRISONERS[inmate.index][0])


func cell_name(cell: int) -> String:
	if cell == HOLDING:
		return "the holding cell, upstairs, east side"
	if cell < 0:
		return "your cell"
	var side := "west" if (cell < 7 or (cell >= 14 and cell < 21)) else "east"
	return "cell %d, %s, %s side" % [cell + 1, "upstairs" if cell >= 14 else "ground floor", side]


func time_text(seconds: float) -> String:
	var whole := int(ceil(maxf(seconds, 0.0)))
	return "%d:%02d" % [whole / 60, whole % 60]


## What a man says about his own sentence.
func term_text(index: int) -> String:
	var inmate := inmates[index]
	if inmate.is_lifer:
		return "Life. There is no release date for me."
	if inmate.cell < 0:
		return "Done. I am on my way out."
	var start: String = {"short": "A short stretch.", "medium": "A fair while.", "long": "A long one."}[inmate.category]
	return "%s %s still to go." % [start, time_text(inmate.seconds_left)]


func _log(text: String) -> void:
	activity_log.push_front(text)
	if activity_log.size() > LOG_LENGTH:
		activity_log.resize(LOG_LENGTH)
	log_changed.emit()


func tick(seconds: float) -> void:
	for inmate in inmates:
		if inmate.cell < 0:
			inmate.away_seconds += seconds
		elif not inmate.is_lifer:
			inmate.seconds_left -= seconds
			if inmate.seconds_left <= 0.0:
				_release(inmate)
	for cell in cells:
		if cell.transfer_left > 0.0:
			cell.transfer_left -= seconds
			if cell.transfer_left <= 0.0:
				cell.transfer_left = 0.0
				cell_transfer_changed.emit(cell.index, false)
		for i in range(cell.intake_waits.size() - 1, -1, -1):
			cell.intake_waits[i] -= seconds
			if cell.intake_waits[i] <= 0.0:
				cell.intake_waits.remove_at(i)
				_intake(cell)
	if player_cell == HOLDING and not valid_cells().is_empty():
		_put_player(valid_cells()[rng.randi() % valid_cells().size()])


func _release(inmate: InmateData) -> void:
	var cell := cells[inmate.cell]
	var shared := inmate.cell == player_cell
	inmate.cell = NO_CELL
	inmate.seconds_left = 0.0
	inmate.away_seconds = 0.0
	cell.transfer_left = rng.randf_range(TRANSFER[0], TRANSFER[1])
	cell.intake_waits.append(cell.transfer_left + rng.randf_range(INTAKE_AFTER[0], INTAKE_AFTER[1]))
	if shared:
		_log("Your cellmate %s has been released.%s" % [name_of(inmate), " You have the cell to yourself." if cellmates().is_empty() else ""])
	else:
		_log("%s has been released from cell %d." % [name_of(inmate), cell.index + 1])
	inmate_released.emit(inmate, cell.index)
	cell_transfer_changed.emit(cell.index, true)


func _intake(cell: CellData) -> void:
	if free_beds(cell.index) <= 0:
		return
	var waiting: Array = inmates.filter(func(m): return m.cell < 0 and m.away_seconds >= AWAY_AT_LEAST)
	if waiting.is_empty():
		cell.intake_waits.append(20.0)
		return
	var inmate: InmateData = waiting[rng.randi() % waiting.size()]
	_house(inmate, cell.index)
	if cell.index == player_cell:
		_log("%s has been brought in. He is your new cellmate." % name_of(inmate))
	else:
		_log("%s has been brought in to cell %d." % [name_of(inmate), cell.index + 1])
	intake_assigned.emit(inmate, cell.index)


func to_dict() -> Dictionary:
	var people: Array = []
	for m in inmates:
		people.append({"cell": m.cell, "bed": m.bed, "left": m.seconds_left, "term": m.term_seconds, "category": m.category, "is_lifer": m.is_lifer, "away": m.away_seconds})
	var block: Array = []
	for c in cells:
		block.append({"transfer": c.transfer_left, "intakes": c.intake_waits.duplicate()})
	return {"inmates": people, "cells": block, "player_cell": player_cell, "player_bed": player_bed, "log": activity_log.duplicate()}


func from_dict(state: Dictionary) -> void:
	var people: Array = state.get("inmates", [])
	var block: Array = state.get("cells", [])
	if people.size() != DATA.PRISONERS.size() or block.size() != CELL_COUNT:
		reset()
		return
	_blank()
	for i in people.size():
		var m := inmates[i]
		var record: Dictionary = people[i]
		m.cell = clampi(int(record.get("cell", NO_CELL)), NO_CELL, CELL_COUNT - 1)
		m.bed = int(record.get("bed", 0))
		m.seconds_left = float(record.get("left", 0.0))
		m.term_seconds = float(record.get("term", 0.0))
		m.is_lifer = bool(record.get("is_lifer", m.is_lifer))
		m.category = str(record.get("category", m.category))
		m.away_seconds = float(record.get("away", AWAY_AT_LEAST))
	for i in CELL_COUNT:
		cells[i].transfer_left = float(block[i].get("transfer", 0.0))
		for wait in block[i].get("intakes", []):
			cells[i].intake_waits.append(float(wait))
	player_cell = int(state.get("player_cell", NO_CELL))
	player_bed = int(state.get("player_bed", 0))
	for line in state.get("log", []):
		activity_log.append(str(line))
