class_name GameController
extends Node
## A Zsírozás játékmenetének vezérlője. A GameModel-t módosítja a
## pagat.com-i szabályok szerint, és signalokkal értesíti a View réteget
## a történtekről. A View sosem módosítja közvetlenül a Modelt - mindig
## a Controller publikus metódusain (try_play_card, decide_continue) keresztül.

signal hand_changed(player_index: int)
signal card_played(player_index: int, card: CardData, is_continuation: bool)
signal trick_ended(winner_index: int, collected_cards: Array)
signal talon_changed(count: int)
signal scores_changed
signal turn_changed(player_index: int, phase: int)
signal game_over(result: Dictionary)

var model: GameModel
var _last_trick_winner_index: int = -1
var _operation_in_progress: bool = false

func start_new_game() -> void:
	if _operation_in_progress:
		return
	_operation_in_progress = true
	model = GameModel.new()
	var starting_dealer := randi() % 2
	model.setup_new_hand(starting_dealer)
	_last_trick_winner_index = -1
	hand_changed.emit(0)
	hand_changed.emit(1)
	talon_changed.emit(model.deck.count())
	scores_changed.emit()
	turn_changed.emit(model.active_player_index, model.phase)
	_operation_in_progress = false

## Megpróbál lapot játszani. Visszaadja, hogy sikerült-e (szabályos volt-e).
func try_play_card(player_index: int, card: CardData) -> bool:
	if _operation_in_progress or model == null or model.phase == GameModel.Phase.GAME_OVER:
		return false
	if player_index < 0 or player_index > 1:
		return false
	if player_index != model.active_player_index:
		return false
	var player: PlayerModel = model.players[player_index]
	if not player.has_card(card):
		return false

	_operation_in_progress = true
	var played := false
	match model.phase:
		GameModel.Phase.LEAD:
			played = _play_lead(player, card)
		GameModel.Phase.FOLLOW:
			played = _play_follow(player, card)
	_operation_in_progress = false
	return played

## A vezető dönt: folytatja-e a több körös ütést, vagy elengedi.
func decide_continue(leader_index: int, wants_continue: bool) -> void:
	if _operation_in_progress or model == null or model.phase != GameModel.Phase.CONTINUE_DECISION:
		return
	if leader_index != model.trick.leader_index:
		return
	_operation_in_progress = true
	if wants_continue:
		model.active_player_index = leader_index
		model.phase = GameModel.Phase.LEAD
		turn_changed.emit(leader_index, model.phase)
	else:
		_end_trick(model.trick.current_winner_index())
	_operation_in_progress = false

func _play_lead(player: PlayerModel, card: CardData) -> bool:
	var is_continuation := model.trick.is_active
	if is_continuation:
		if not card.matches_rank(model.trick.original_rank):
			return false
		player.remove_card(card)
		model.trick.add_play(player.index, card)
	else:
		player.remove_card(card)
		model.trick.start(player.index, card)

	card_played.emit(player.index, card, is_continuation)
	hand_changed.emit(player.index)

	var follower_index := model.opponent_index(player.index)
	model.active_player_index = follower_index
	model.phase = GameModel.Phase.FOLLOW
	turn_changed.emit(follower_index, model.phase)
	return true

func _play_follow(player: PlayerModel, card: CardData) -> bool:
	player.remove_card(card)
	model.trick.add_play(player.index, card)
	card_played.emit(player.index, card, false)
	hand_changed.emit(player.index)

	_resolve_round()
	return true

func _resolve_round() -> void:
	var leader_index := model.trick.leader_index
	var winner_index := model.trick.current_winner_index()

	if winner_index == leader_index:
		# A vezető oldala nyer -> az ütés lezárul, nem folytathatja tovább.
		_end_trick(leader_index)
		return

	var leader: PlayerModel = model.players[leader_index]
	var follower: PlayerModel = model.players[model.opponent_index(leader_index)]
	var can_continue := leader.has_matching_card(model.trick.original_rank)
	var hands_exhausted := leader.hand.is_empty() or follower.hand.is_empty()

	if not can_continue or hands_exhausted:
		_end_trick(winner_index)
		return

	model.active_player_index = leader_index
	model.phase = GameModel.Phase.CONTINUE_DECISION
	turn_changed.emit(leader_index, model.phase)

func _end_trick(winner_index: int) -> void:
	var collected: Array[CardData] = model.trick.all_cards()
	model.players[winner_index].add_captured(collected)
	_last_trick_winner_index = winner_index
	model.trick.reset()
	trick_ended.emit(winner_index, collected)
	scores_changed.emit()
	_draw_phase(winner_index)

func _draw_phase(winner_index: int) -> void:
	model.phase = GameModel.Phase.DRAWING
	# A DRAWING fázisban sem lapkijátszás, sem párbajfolytatás nem engedélyezett.
	# Érvénytelen kézméretnél ebben a fázisban marad a játék.
	var hand_0 := model.players[0].hand
	var hand_1 := model.players[1].hand
	if hand_0.size() != hand_1.size():
		return

	var order := [winner_index, model.opponent_index(winner_index)]

	# FONTOS: a szabály szerint a győztessel kezdve KÖRBEN, egyesével
	# húznak, nem pedig úgy, hogy az egyik fél egyszerre felhúzza az összes
	# neki járó lapot (ez utóbbi méltánytalanul kiüríthetné a talont,
	# mielőtt a másik félhez sorra kerülne - pontosan ez okozott korábban
	# egy 4 vs 2 lapos, aránytalan végállást). "When there are insufficient
	# cards left in the talon..., the remaining talon cards are
	# distributed equally to the players." (pagat.com)
	var drew_any := true
	while drew_any and not model.deck.is_empty():
		drew_any = false
		for idx in order:
			if model.deck.is_empty():
				break
			var player: PlayerModel = model.players[idx]
			if player.hand.size() < 4:
				player.hand.append(model.deck.draw_one())
				drew_any = true

	hand_changed.emit(order[0])
	hand_changed.emit(order[1])
	talon_changed.emit(model.deck.count())

	if hand_0.size() != hand_1.size():
		return
	if hand_0.is_empty() and hand_1.is_empty():
		_finish_hand()
		return

	model.active_player_index = winner_index
	model.phase = GameModel.Phase.LEAD
	turn_changed.emit(winner_index, model.phase)

func _has_full_captured_deck() -> bool:
	var missing_cards := {}
	for card in Deck.new().cards:
		missing_cards[Vector2i(card.suit, card.rank)] = true
	for player in model.players:
		for card in player.captured:
			if card == null or not missing_cards.erase(Vector2i(card.suit, card.rank)):
				return false
	return missing_cards.is_empty()

func _finish_hand() -> void:
	var p0 := model.players[0]
	var p1 := model.players[1]
	if not model.deck.is_empty() or not p0.hand.is_empty() or not p1.hand.is_empty():
		return
	if model.trick.is_active or not model.trick.plays.is_empty() or not _has_full_captured_deck():
		return

	var s0 := p0.score()
	var s1 := p1.score()
	if s0 + s1 != 80:
		return

	model.phase = GameModel.Phase.GAME_OVER
	var winner_index := -1
	if s0 > s1:
		winner_index = 0
	elif s1 > s0:
		winner_index = 1
	else:
		winner_index = _last_trick_winner_index

	var result := {
		"scores": [s0, s1],
		"winner_index": winner_index,
		"csupasz": p0.captured.size() == 32 or p1.captured.size() == 32,
		"kopasz": (s0 == 80 or s1 == 80) and not (p0.captured.size() == 32 or p1.captured.size() == 32),
	}
	game_over.emit(result)
