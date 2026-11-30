class_name GameSession
extends RefCounted
## One play-through of one level: wraps the authoritative BoardState and adds
## undo history, restart, and the PLAYING/WON/FAILED status machine.
## Emits signals; never touches UI or storage.

signal moved(result: Dictionary)
signal undone
signal restarted
signal won
signal failed

enum Status { PLAYING, WON, FAILED }

const MAX_HISTORY := 400
## Undo is free for fixing a mistake: this many undos per level cost nothing. Each further undo adds one move to the
## count used for stars (the board and the move limit are unaffected), so trial-and-error is not a free way to 3 stars.
const UNDO_GRACE := 2

var level: Dictionary
var board: BoardState
var status: int = Status.PLAYING
var history: Array = []  # snapshots taken BEFORE each applied move
var undo_count := 0  # undos used in this attempt (reset by restart)
var undo_grace := UNDO_GRACE  # free undos; the screen raises it for the teaching levels
var _initial: Dictionary
var _terminal_emitted := false


func _init(level_dict: Dictionary) -> void:
	level = level_dict
	board = BoardState.from_level(level_dict)
	_initial = board.snapshot()


func has_progress() -> bool:
	return board.moves > 0


## Attempts a move. Illegal moves return {ok:false, reason} and change nothing.
func try_move(from: int, to: int) -> Dictionary:
	if status != Status.PLAYING:
		return {"ok": false, "reason": BoardState.Reason.GAME_OVER}
	var snap := board.snapshot()
	var result := board.apply_move(from, to)
	if not result["ok"]:
		return result
	history.append(snap)
	if history.size() > MAX_HISTORY:
		history.pop_front()
	moved.emit(result)
	_update_status()
	return result


func _update_status() -> void:
	if board.is_won():
		status = Status.WON
		if not _terminal_emitted:
			_terminal_emitted = true
			won.emit()
	elif board.is_failed():
		status = Status.FAILED
		if not _terminal_emitted:
			_terminal_emitted = true
			failed.emit()


func can_undo() -> bool:
	return status != Status.WON and not history.is_empty()


## Restores the exact previous state (tray contents, moves, cleared set).
func undo() -> bool:
	if not can_undo():
		return false
	board.restore(history.pop_back())
	undo_count += 1
	status = Status.PLAYING
	_terminal_emitted = false
	undone.emit()
	return true


## Goes back `n` moves in one step without counting as undos (used by hints that rescue a position that can't be finished).
func rewind(n: int) -> bool:
	if status == Status.WON or n <= 0 or n > history.size():
		return false
	for i in n - 1:
		history.pop_back()
	board.restore(history.pop_back())
	status = Status.PLAYING
	_terminal_emitted = false
	undone.emit()
	return true


## Moves counted for stars: net moves plus every undo beyond the free ones.
func effort() -> int:
	return board.moves + extra_for_undos()


func extra_for_undos() -> int:
	return maxi(0, undo_count - undo_grace)


func restart() -> void:
	board.restore(_initial)
	history.clear()
	undo_count = 0
	status = Status.PLAYING
	_terminal_emitted = false
	restarted.emit()


# ------------------------------------------------------------- persistence

func to_dict() -> Dictionary:
	return {"level": int(level["id"]), "state": board.snapshot(), "history": history.duplicate(true), "undos": undo_count}


## Restores from a saved dict; returns false (leaving the session untouched)
## if the data does not fit this level.
func restore_from(d: Variant) -> bool:
	if not (d is Dictionary) or int(d.get("level", -1)) != int(level["id"]):
		return false
	if not board.snapshot_is_valid(d.get("state")):
		return false
	var hist = d.get("history", [])
	if not (hist is Array) or hist.size() > MAX_HISTORY:
		return false
	for h in hist:
		if not board.snapshot_is_valid(h):
			return false
	board.restore(d["state"])
	history.clear()
	for h in hist:
		var s := {"stacks": h["stacks"], "moves": int(h["moves"]), "cleared": int(h["cleared"])}
		history.append(s)
	var u = d.get("undos", 0)
	undo_count = clampi(int(u), 0, 100000) if (u is float or u is int) else 0
	status = Status.PLAYING
	_terminal_emitted = true  # restoring never re-fires win/fail signals
	_update_status()
	return true
