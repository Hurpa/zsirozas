extends SceneTree

const Phase = GameModel.Phase
const Rank = CardData.Rank
const Suit = CardData.Suit


class ErrorLog extends Logger:
	var _mutex := Mutex.new()
	var _count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING:
			_mutex.lock()
			_count += 1
			_mutex.unlock()

	func count() -> int:
		_mutex.lock()
		var result := _count
		_mutex.unlock()
		return result


var _error_log := ErrorLog.new()
var _failures: Array[String] = []
var _controllers: Array[GameController] = []


func _initialize() -> void:
	OS.add_logger(_error_log)
	create_timer(10.0).timeout.connect(_on_timeout)
	_run.call_deferred()


func _on_timeout() -> void:
	printerr("SIKERTELEN – A tesztfutás nem fejeződött be.")
	quit(1)


func _run() -> void:
	var groups := {
		"T001 – Pakli és osztás": _test_deal,
		"T002 – Lapkijátszás és egyszerű ütés": _test_simple_trick,
		"T003 – Hetes és párbaj": _test_sevens_and_duel,
		"T004 – Húzási sorrend": _test_draw_order,
		"T005 – Szabályos befejezés": _test_full_game,
		"T006 – Hibás játékállapot és automatikus lapjóváírás": _test_invalid_end_state,
		"T007 – Inicializálás előtti függvényhívás": _test_continue_before_initialization,
		"T008 – Kopasz és csupasz győzelem": _test_victory_types,
		"T009 – Érvénytelen osztó- és játékosindex": _test_invalid_player_indices,
		"T010 – Újrabelépés jelzésből": _test_signal_reentry,
		"T011 – Sérült végpakli": _test_corrupt_final_deck,
	}
	var passed := 0
	for title: String in groups:
		var errors_before := _error_log.count()
		_failures.clear()
		var test: Callable = groups[title]
		var completed: Variant = test.call()
		for controller in _controllers:
			controller.free()
		_controllers.clear()
		if completed != true and _failures.is_empty():
			_failures.append("A tesztcsoport nem futott végig.")
		if _error_log.count() != errors_before:
			_failures.append("Futásidejű hiba történt. A Godot naplója tartalmazza a részleteket.")
		if _failures.is_empty():
			print("SIKERES – ", title)
			passed += 1
		else:
			printerr("SIKERTELEN – ", title)
			for failure in _failures:
				printerr("  ", failure)

	print("%d/%d sikeres tesztcsoport." % [passed, groups.size()])
	var error_count := _error_log.count()
	if error_count > 0:
		printerr("A Godot %d futásidejű hibát jelzett." % error_count)
	quit(0 if passed == groups.size() and error_count == 0 else 1)


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		_failures.append(message)
	return condition


func _controller() -> GameController:
	var controller := GameController.new()
	_controllers.append(controller)
	return controller


func _card(rank: CardData.Rank, suit: CardData.Suit = Suit.ACORN) -> CardData:
	return CardData.new(suit, rank)


func _fixture(hand_0: Array[CardData], hand_1: Array[CardData],
		draw_order: Array[CardData]) -> GameController:
	var controller := _controller()
	var model := GameModel.new()
	model.players[0].hand.assign(hand_0)
	model.players[1].hand.assign(hand_1)
	model.deck.cards.assign(draw_order)
	model.deck.cards.reverse() # A pakli a tömb végéről húz.
	model.phase = Phase.LEAD
	model.dealer_index = 1
	model.active_player_index = 0
	controller.model = model
	return controller


func _play(controller: GameController, player: int, card: CardData) -> bool:
	return _expect(controller.try_play_card(player, card),
		"A(z) %d. játékos szabályos lapját elutasította: %s." % [player + 1, card.id()])


func _card_ids(cards: Array[CardData]) -> Array[String]:
	var ids: Array[String] = []
	for card in cards:
		ids.append(card.id())
	ids.sort()
	return ids


func _test_deal() -> bool:
	var deck := Deck.new()
	var unique_cards := {}
	var points := 0
	for card in deck.cards:
		unique_cards[Vector2i(card.suit, card.rank)] = true
		var value := card.value()
		var expected_value := 10 if card.rank in [Rank.ACE, Rank.TEN] else 0
		_expect(value == expected_value, "%s pontértéke %d, az elvárt érték %d."
			% [card.to_display_string(), value, expected_value])
		points += value
	_expect(deck.count() == 32 and unique_cards.size() == 32, "A pakliban 32 egyedi lap kell.")
	_expect(points == 80, "A pakli pontértéke 80 kell legyen.")

	var controller := _controller()
	seed(1001)
	controller.start_new_game()
	var model := controller.model
	_expect(model.players[0].hand.size() == 4 and model.players[1].hand.size() == 4,
		"Mindkét játékosnak négy lapot kell kapnia.")
	_expect(model.deck.count() == 24, "Osztás után 24 lapnak kell a talonban maradnia.")
	var dealt_cards: Array[CardData] = model.players[0].hand + model.players[1].hand + model.deck.cards
	_expect(_card_ids(dealt_cards) == _card_ids(deck.cards), "Az osztásnak meg kell őriznie a pakli összes lapját.")
	_expect(model.dealer_index in [0, 1] and model.phase == Phase.LEAD
		and model.active_player_index == 1 - model.dealer_index, "Az osztó ellenfelének kell kezdenie.")
	for dealer_index in [0, 1]:
		model.setup_new_hand(dealer_index)
		_expect(model.dealer_index == dealer_index and model.phase == Phase.LEAD
			and model.active_player_index == 1 - dealer_index,
			"Ha a(z) %d. játékos oszt, a(z) %d. játékosnak kell kezdenie."
			% [dealer_index + 1, 2 - dealer_index])
	return true


func _test_simple_trick() -> bool:
	var lead := _card(Rank.ACE)
	var reply := _card(Rank.EIGHT)
	var available_catch := _card(Rank.ACE, Suit.HEART)
	var controller := _fixture([lead, _card(Rank.NINE)], [reply, available_catch], [])
	var model := controller.model
	_expect(not controller.try_play_card(1, reply), "A soron kívüli lapot el kell utasítani.")
	_expect(not controller.try_play_card(0, reply), "Az ellenfél kezében lévő lapot el kell utasítani.")
	_expect(model.phase == Phase.LEAD and model.active_player_index == 0 and not model.trick.is_active
		and model.players[0].hand.has(lead) and model.players[1].hand.has(reply),
		"A visszautasított kijátszások nem változtathatják meg a játékállapotot.")
	if not _play(controller, 0, lead) or not _play(controller, 1, reply):
		return false
	_expect(model.players[0].captured == [lead, reply] and model.players[1].captured.is_empty()
		and not model.trick.is_active, "A nem fogó válasz után a hívónak kell vinnie mindkét lapot.")
	return true


func _test_sevens_and_duel() -> bool:
	var seven := _card(Rank.SEVEN)
	var other_seven := _card(Rank.SEVEN, Suit.HEART)
	var king := _card(Rank.KING)
	for rank in Rank.values():
		if rank == Rank.SEVEN:
			continue
		var reply := _card(rank)
		var seven_lead := _fixture([seven], [reply], [])
		if not _play(seven_lead, 0, seven) or not _play(seven_lead, 1, reply):
			return false
		_expect(seven_lead.model.players[0].captured == [seven, reply],
			"Hetes hívását nem foghatja ez a lap: %s." % reply.id())

	var controller := _fixture([seven], [other_seven], [])
	if not _play(controller, 0, seven) or not _play(controller, 1, other_seven):
		return false
	_expect(controller.model.players[1].captured == [seven, other_seven], "A hetesnek fognia kell a hetest.")

	var second_king := _card(Rank.KING, Suit.HEART)
	var third_king := _card(Rank.KING, Suit.LEAF)
	var fourth_king := _card(Rank.KING, Suit.BELL)
	var spare := _card(Rank.SEVEN, Suit.LEAF)
	var draw := _card(Rank.TEN)
	controller = _fixture([king, other_seven, third_king, spare],
		[seven, second_king, fourth_king, _card(Rank.NINE)], [draw, _card(Rank.ACE)])
	var model := controller.model
	var original_talon := model.deck.cards.duplicate()
	var leads := [king, other_seven, third_king]
	var replies := [seven, second_king, fourth_king]
	var table: Array[CardData] = []
	for round_index in range(3):
		if not _play(controller, 0, leads[round_index]):
			return false
		if round_index < 2:
			_expect_required_reply(controller, leads[round_index + 1], round_index + 1)
		if not _play(controller, 1, replies[round_index]):
			return false
		table.append(leads[round_index])
		table.append(replies[round_index])
		_expect(model.phase == Phase.CONTINUE_DECISION and model.trick.current_winner_index() == 1,
			"A válaszolónak kell nyerésre állnia a(z) %d. lapváltás után." % (round_index + 1))
		_expect(model.trick.original_rank == Rank.KING, "A hívott rangnak királynak kell maradnia.")
		_expect(model.trick.all_cards() == table and model.deck.cards == original_talon
			and model.players[0].hand.size() == 3 - round_index
			and model.players[1].hand.size() == 3 - round_index
			and model.players[0].captured.is_empty() and model.players[1].captured.is_empty(),
			"A párbaj közben minden kijátszott lap az asztalon marad, húzás és elvitel nélkül.")
		if round_index < 2:
			controller.decide_continue(0, true)
	# A hívó még folytathatna, ha a kezében marad fogó lap.
	return _finish_duel(controller, table)


func _duel_snapshot(model: GameModel) -> Array:
	return [
		model.phase, model.dealer_index, model.active_player_index, model.trick.is_active, model.trick.leader_index,
		model.trick.original_rank, model.trick.plays.duplicate(true), model.deck.cards.duplicate(),
		model.players[0].hand.duplicate(), model.players[1].hand.duplicate(),
		model.players[0].captured.duplicate(), model.players[1].captured.duplicate(),
	]


func _expect_required_reply(controller: GameController, next_lead: CardData, exchange: int) -> void:
	var model := controller.model
	var context := "A(z) %d. lapváltásban" % exchange
	_expect(model.phase == Phase.FOLLOW and model.active_player_index == 1 and model.trick.is_active,
		"%s az ütés nyitva marad, és a válaszoló van soron." % context)
	var before := _duel_snapshot(model)
	_expect(not controller.try_play_card(0, next_lead),
		"%s a hívó újabb kijátszását el kell utasítani." % context)
	_expect(_duel_snapshot(model) == before,
		"%s az elutasított kijátszásnak változatlanul kell hagynia a játékállapotot." % context)
	controller.decide_continue(0, false)
	_expect(_duel_snapshot(model) == before,
		"%s a korai átengedésnek változatlanul kell hagynia a játékállapotot." % context)


func _finish_duel(controller: GameController, table: Array[CardData]) -> bool:
	controller.decide_continue(0, false)
	var model := controller.model
	return _expect(not model.trick.is_active and model.players[1].captured == table
		and model.players[0].captured.is_empty(),
		"Átengedéskor a válaszolónak az összes asztali lapot meg kell kapnia.")


func _test_draw_order() -> bool:
	var king := _card(Rank.KING)
	var seven := _card(Rank.SEVEN)
	var spare_0: Array[CardData] = [_card(Rank.EIGHT), _card(Rank.NINE)]
	var spare_1: Array[CardData] = [_card(Rank.EIGHT, Suit.HEART), _card(Rank.NINE, Suit.HEART)]
	var hand_0: Array[CardData] = [king, _card(Rank.KING, Suit.BELL)]
	hand_0.append_array(spare_0)
	var hand_1: Array[CardData] = [seven, _card(Rank.SEVEN, Suit.BELL)]
	hand_1.append_array(spare_1)
	var draw_order: Array[CardData] = [_card(Rank.TEN), _card(Rank.ACE),
		_card(Rank.TEN, Suit.HEART), _card(Rank.ACE, Suit.HEART), _card(Rank.OBER), _card(Rank.UNTER)]
	# Két húzásnál csak részben tölthetők vissza a kezek; hatnál két lap megmarad.
	for talon_size in [2, 4, 6]:
		var controller := _fixture(hand_0, hand_1, draw_order.slice(0, talon_size))
		var model := controller.model
		if not _play(controller, 0, hand_0[0]) or not _play(controller, 1, hand_1[0]):
			return false
		controller.decide_continue(0, true)
		if not _play(controller, 0, hand_0[1]) or not _play(controller, 1, hand_1[1]):
			return false

		# A két lapváltás után a válaszoló viszi az ütést és ő húz először.
		var expected_0 := spare_0.duplicate()
		var expected_1 := spare_1.duplicate()
		expected_0.append(draw_order[1])
		expected_1.append(draw_order[0])
		if talon_size >= 4:
			expected_0.append(draw_order[3])
			expected_1.append(draw_order[2])
		_expect(_card_ids(model.players[0].hand) == _card_ids(expected_0) and
			_card_ids(model.players[1].hand) == _card_ids(expected_1),
			"%d lapos talonnál a nyertesnek kell kezdenie a felváltva, egyesével történő húzást." % talon_size)
		_expect(model.players[0].hand.size() == model.players[1].hand.size(),
			"Húzás után egyenlő kézméret kell.")
		_expect(model.deck.count() == talon_size - mini(talon_size, 4),
			"A húzásnak üres talonnál vagy két négyes kéznél kell megállnia.")
		_expect(model.phase == Phase.LEAD and model.active_player_index == 1 and not model.trick.is_active,
			"A következő ütést az előző nyertesének kell kezdenie.")
	return true


func _expect_full_deck_in_state(model: GameModel, context: String) -> void:
	var cards: Array[CardData] = model.deck.cards + model.trick.all_cards()
	for player in model.players:
		cards.append_array(player.hand)
		cards.append_array(player.captured)
	_expect(cards.size() == 32, "%s – 32 lapnak kell lennie, ténylegesen %d van." % [context, cards.size()])

	var counts := {}
	for card in cards:
		if not _expect(card != null, "%s – üres laphivatkozás." % context):
			continue
		var id := Vector2i(card.suit, card.rank)
		if _expect(id.x in Suit.values() and id.y in Rank.values(),
				"%s – érvénytelen lapazonosító %s." % [context, id]):
			counts[id] = counts.get(id, 0) + 1
	for suit in Suit.values():
		for rank in Rank.values():
			var count: int = counts.get(Vector2i(suit, rank), 0)
			if count != 1:
				_expect(false, "%s – %s előfordulásainak száma %d, az elvárt érték 1."
					% [context, _card(rank, suit).to_display_string(), count])


func _test_full_game() -> bool:
	# A két tömb a játékosok előre rögzített lapjait tartalmazza, ütésenként.
	var first: Array[CardData] = []
	var second: Array[CardData] = []
	for suit in Suit.values():
		first.append(_card(Rank.ACE, suit))
		second.append(_card(Rank.EIGHT, suit))
	first.append(_card(Rank.KING))
	second.append(_card(Rank.SEVEN))
	for suit in Suit.values():
		first.append(_card(Rank.NINE, suit))
		second.append(_card(Rank.TEN, suit))
	for suit in [Suit.BELL, Suit.HEART, Suit.LEAF]:
		first.append(_card(Rank.KING, suit))
		second.append(_card(Rank.SEVEN, suit))
	for suit in Suit.values():
		first.append(_card(Rank.UNTER, suit))
		second.append(_card(Rank.OBER, suit))

	# Az első négy ütést a kezdő viszi. Az ötödiktől a másik játékos húz elsőként.
	var draw_order: Array[CardData] = []
	for i in range(4, first.size()):
		if i < 8:
			draw_order.append_array([first[i], second[i]])
		else:
			draw_order.append_array([second[i], first[i]])

	var controller := _fixture(first.slice(0, 4), second.slice(0, 4), draw_order)
	var model := controller.model
	var played: Array[CardData] = []
	var winners: Array[int] = []
	var score_updates: Array[int] = []
	var results: Array[Dictionary] = []
	_expect_full_deck_in_state(model, "Osztás után")
	controller.card_played.connect(func(_player: int, card: CardData, _continuation: bool) -> void:
		played.append(card)
		_expect_full_deck_in_state(model, "A(z) %d. kijátszás után" % played.size()))
	controller.trick_ended.connect(func(winner: int, _cards: Array) -> void:
		winners.append(winner)
		_expect_full_deck_in_state(model, "trick_ended, %d. ütés" % winners.size())
		_expect(model.players[0].hand.size() == model.players[1].hand.size(),
			"A(z) %d. ütés lezárásakor, húzás előtt egyeznie kell a kézméreteknek." % winners.size()))
	controller.scores_changed.connect(func() -> void:
		score_updates.append(winners.size())
		_expect_full_deck_in_state(model, "scores_changed, %d. ütés" % winners.size()))
	controller.game_over.connect(func(result: Dictionary) -> void: results.append(result))

	for i in range(first.size()):
		if i <= 4:
			if not _play(controller, 0, first[i]) or not _play(controller, 1, second[i]):
				return false
		else:
			if not _play(controller, 1, second[i]) or not _play(controller, 0, first[i]):
				return false
		_expect(model.players[0].hand.size() == model.players[1].hand.size(),
			"Egyeznie kell a kézméreteknek a(z) %d. ütés után." % (i + 1))
		_expect_full_deck_in_state(model, "A(z) %d. ütés lezárása után" % (i + 1))
		if i < first.size() - 1:
			_expect(results.is_empty() and model.phase == Phase.LEAD,
				"A mérkőzés túl korán ért véget, vagy az ütés nyitva maradt.")

	_expect(model.phase == Phase.GAME_OVER and model.deck.is_empty() and not model.trick.is_active
		and model.trick.all_cards().is_empty() and model.players[0].hand.is_empty()
		and model.players[1].hand.is_empty(),
		"A mérkőzés végén a talonnak, a kezeknek és az asztalnak üresnek kell lennie.")
	var full_deck_ids := _card_ids(Deck.new().cards)
	_expect(played.size() == 32 and _card_ids(played) == full_deck_ids,
		"A kijátszási eseményekben a pakli mind a 32 lapjának pontosan egyszer kell szerepelnie.")
	var captured: Array[CardData] = model.players[0].captured + model.players[1].captured
	_expect(captured.size() == 32 and _card_ids(captured) == full_deck_ids,
		"A vitt lapok között a pakli mind a 32 lapjának pontosan egyszer kell szerepelnie.")
	_expect(model.players[0].score() + model.players[1].score() == 80,
		"Az összpontszámnak 80-nak kell lennie.")
	_expect(score_updates == range(1, 17), "Minden ütéshez pontosan egy pontszámfrissítés szükséges.")
	if not _expect(results.size() == 1 and winners.size() == 16,
			"Pontosan 16 ütésnek és egy eredményközlésnek kell történnie."):
		return false
	_expect(results[0].get("scores") == [40, 40], "A rögzített leosztás eredménye 40–40 kell legyen.")
	_expect(winners.back() == 1 and results[0].get("winner_index") == winners.back(),
		"40–40-nél az utolsó ütés nyertesének kell győznie.")
	return true


func _test_invalid_end_state() -> bool:
	var lead := _card(Rank.KING)
	var reply := _card(Rank.EIGHT)
	var unplayed := _card(Rank.ACE)
	# Egy teljes lapváltás után csak a válaszoló kezében marad lap.
	var controller := _fixture([lead], [reply, unplayed], [])
	var model := controller.model
	var results: Array[Dictionary] = []
	controller.game_over.connect(func(result: Dictionary) -> void: results.append(result))

	if not _play(controller, 0, lead) or not _play(controller, 1, reply):
		return false
	_expect(model.deck.is_empty() and not model.trick.is_active and model.players[0].hand.is_empty(),
		"Az ütésnek le kell zárulnia üres talon és kiürült hívói kéz mellett.")
	_expect(model.players[1].hand.has(unplayed)
		and not model.players[0].captured.has(unplayed) and not model.players[1].captured.has(unplayed),
		"A kijátszatlan ásznak a kézben kell maradnia, és nem kerülhet a vitt lapok közé.")
	_expect(model.players[0].score() == 0 and model.players[1].score() == 0,
		"A kijátszatlan ászért nem jár pont.")
	_expect(model.phase != Phase.GAME_OVER and results.is_empty(),
		"Hibás játékállapotból nem következhet szabályos mérkőzésbefejezés.")
	for result in results:
		_expect(result.get("winner_index", -1) == -1,
			"Hibás játékállapotban nem hirdethető győztes. Kihirdetett játékosindex: %s."
			% result.get("winner_index"))
	var before := _duel_snapshot(model)
	var events := _gameplay_events(controller)
	_expect(not controller.try_play_card(1, unplayed),
		"Hibás állapotban a további lapkijátszást el kell utasítani.")
	controller.decide_continue(0, true)
	_expect(_duel_snapshot(model) == before and events.is_empty(),
		"Hibás állapotban a további műveletek nem módosíthatnak állapotot és nem küldhetnek jelzést.")
	return true


func _gameplay_events(controller: GameController) -> Array[String]:
	var events: Array[String] = []
	var record_event := func() -> void: events.append("játékmeneti esemény")
	controller.hand_changed.connect(record_event.unbind(1))
	controller.card_played.connect(record_event.unbind(3))
	controller.trick_ended.connect(record_event.unbind(2))
	controller.talon_changed.connect(record_event.unbind(1))
	controller.scores_changed.connect(record_event)
	controller.turn_changed.connect(record_event.unbind(2))
	controller.game_over.connect(record_event.unbind(1))
	return events


func _test_continue_before_initialization() -> bool:
	var controller := _controller()
	var events := _gameplay_events(controller)
	# A futtató a hívás közben naplózott futásidejű hibát is a csoporthoz rendeli.
	controller.decide_continue(0, true)
	_expect(not controller.try_play_card(0, _card(Rank.ACE)),
		"Az inicializálás előtti kijátszást el kell utasítani.")
	_expect(controller.model == null and events.is_empty(),
		"Az inicializálás előtti folytatás nem hozhat létre modellt és nem indíthat játékmeneti eseményt.")
	return true


func _test_victory_types() -> bool:
	var kopasz_completed := _play_victory_case(false)
	var csupasz_completed := _play_victory_case(true)
	return kopasz_completed and csupasz_completed


func _play_victory_case(csupasz: bool) -> bool:
	var context := "Csupasz győzelem" if csupasz else "Kopasz győzelem"
	var leads: Array[CardData] = []
	var replies: Array[CardData] = []
	for suit in Suit.values():
		leads.append_array([_card(Rank.SEVEN, suit), _card(Rank.ACE, suit),
			_card(Rank.TEN, suit), _card(Rank.KING, suit)])
		replies.append_array([_card(Rank.EIGHT, suit), _card(Rank.NINE, suit),
			_card(Rank.UNTER, suit), _card(Rank.OBER, suit)])
	if not csupasz:
		# Az utolsó, pont nélküli ütést a válaszoló a hetessel viszi el.
		var seven_index := leads.size() - 4
		var last_index := replies.size() - 1
		var seven := leads[seven_index]
		leads[seven_index] = replies[last_index]
		replies[last_index] = seven

	var draw_order: Array[CardData] = []
	for i in range(4, leads.size()):
		draw_order.append_array([leads[i], replies[i]])
	var controller := _fixture(leads.slice(0, 4), replies.slice(0, 4), draw_order)
	var model := controller.model
	var results: Array[Dictionary] = []
	controller.game_over.connect(func(result: Dictionary) -> void: results.append(result))

	for i in range(leads.size()):
		if not _play(controller, 0, leads[i]) or not _play(controller, 1, replies[i]):
			return false
		if i < leads.size() - 1:
			_expect(model.phase == Phase.LEAD and results.is_empty(),
				"%s – a következő ütésnek a mérkőzés lezárása előtt el kell indulnia." % context)

	_expect(model.phase == Phase.GAME_OVER and model.deck.is_empty() and not model.trick.is_active
		and model.trick.all_cards().is_empty() and model.players[0].hand.is_empty()
		and model.players[1].hand.is_empty(), "%s – szabályos mérkőzésbefejezés szükséges." % context)
	_expect_full_deck_in_state(model, context)
	_expect(model.players[0].score() == 80 and model.players[1].score() == 0,
		"%s – az első játékosnak 80, a másodiknak 0 pontja kell legyen." % context)
	if csupasz:
		_expect(model.players[0].captured.size() == 32 and model.players[1].captured.is_empty(),
			"Csupasz győzelemnél a győztesnek mind a 32 lapot el kell vinnie.")
	else:
		_expect(not model.players[1].captured.is_empty(),
			"Kopasz győzelemnél a vesztesnek is kell lapot vinnie.")
	if not _expect(results.size() == 1, "%s – pontosan egy eredményközlés szükséges." % context):
		return false
	var result := results[0]
	_expect(result.get("winner_index") == 0 and result.get("scores") == [80, 0],
		"%s – az első játékost kell győztesként kihirdetni 80–0-s eredménnyel." % context)
	_expect(result.get("csupasz") == csupasz and result.get("kopasz") == not csupasz,
		"%s – csak a leosztásnak megfelelő győzelmi jelző lehet igaz." % context)
	return true


func _test_invalid_player_indices() -> bool:
	for invalid_index in [-1, 2]:
		var fresh := GameModel.new()
		var before := _duel_snapshot(fresh)
		fresh.setup_new_hand(invalid_index)
		_expect(_duel_snapshot(fresh) == before,
			"Érvénytelen osztóindex (%d) nem inicializálhat leosztást." % invalid_index)

		var lead := _card(Rank.KING)
		var reply := _card(Rank.EIGHT)
		var controller := _fixture([lead, _card(Rank.ACE)], [reply, _card(Rank.NINE)],
			[_card(Rank.TEN), _card(Rank.TEN, Suit.HEART)])
		if not _play(controller, 0, lead) or not _play(controller, 1, reply):
			return false
		if not _play(controller, 0, controller.model.players[0].hand[0]):
			return false
		var model := controller.model
		before = _duel_snapshot(model)
		model.setup_new_hand(invalid_index)
		_expect(_duel_snapshot(model) == before,
			"Érvénytelen osztóindex (%d) nem írhatja felül a folyamatban lévő leosztást." % invalid_index)

		var hand_card := _card(Rank.TEN)
		controller = _fixture([_card(Rank.ACE)], [hand_card], [])
		model = controller.model
		var events := _gameplay_events(controller)
		model.active_player_index = invalid_index
		before = _duel_snapshot(model)
		_expect(not controller.try_play_card(invalid_index, hand_card),
			"Érvénytelen játékosindex (%d) aktív indexként sem használható kijátszásra." % invalid_index)
		_expect(_duel_snapshot(model) == before and events.is_empty(),
			"Az elutasított kijátszásnak hatástalannak kell lennie.")
	return true


func _expect_blocked_reentry(controller: GameController, events: Array[String], context: String) -> void:
	var model := controller.model
	var before := _duel_snapshot(model)
	var event_count := events.size()
	var active_player := model.active_player_index
	var card: CardData = model.players[active_player].hand.front()
	controller.decide_continue(0, false)
	_expect(controller.model == model and _duel_snapshot(model) == before and events.size() == event_count,
		"%s – a beágyazott párbajdöntés megváltoztatta az állapotot vagy jelzést küldött." % context)
	before = _duel_snapshot(model)
	event_count = events.size()
	_expect(not controller.try_play_card(active_player, card), "%s – a beágyazott kijátszás tiltott." % context)
	_expect(controller.model == model and _duel_snapshot(model) == before and events.size() == event_count,
		"%s – a beágyazott kijátszás megváltoztatta az állapotot vagy jelzést küldött." % context)
	before = _duel_snapshot(model)
	event_count = events.size()
	controller.start_new_game()
	_expect(controller.model == model and _duel_snapshot(model) == before and events.size() == event_count,
		"%s – a beágyazott újrakezdés megváltoztatta az állapotot vagy jelzést küldött." % context)


func _test_signal_reentry() -> bool:
	var start := _controller()
	var start_events := _gameplay_events(start)
	var start_probe := [false]
	start.turn_changed.connect(func(_player: int, _phase: int) -> void:
		if not start_probe[0]:
			start_probe[0] = true
			_expect_blocked_reentry(start, start_events, "Osztás jelzése"))
	seed(1010)
	start.start_new_game()
	var starter := start.model.active_player_index
	_expect(start_probe[0], "Az osztás jelzésének futnia kell.")
	_play(start, starter, start.model.players[starter].hand[0])

	var lead := _card(Rank.KING)
	var continuation := _card(Rank.KING, Suit.HEART)
	var spare := _card(Rank.NINE)
	var catch_1 := _card(Rank.SEVEN)
	var catch_2 := _card(Rank.SEVEN, Suit.HEART)
	for source: String in ["hívás", "válasz", "folytatás", "átengedés"]:
		var wants_continue := source != "átengedés"
		var controller := _fixture([lead, continuation, spare],
			[catch_1, catch_2, _card(Rank.EIGHT)], [])
		var events := _gameplay_events(controller)
		var probe := [false]
		controller.card_played.connect(func(player: int, _card_data: CardData, _extra: bool) -> void:
			if source == "hívás" and player == 0 and not probe[0]:
				probe[0] = true
				_expect_blocked_reentry(controller, events, "Hívás jelzése"))
		controller.turn_changed.connect(func(player: int, phase: int) -> void:
			if source == "válasz" and phase == Phase.CONTINUE_DECISION and not probe[0]:
				probe[0] = true
				_expect_blocked_reentry(controller, events, "Válasz jelzése")
			elif source == "folytatás" and player == 0 and phase == Phase.LEAD and not probe[0]:
				probe[0] = true
				_expect_blocked_reentry(controller, events, "Folytatás jelzése"))
		controller.trick_ended.connect(func(_winner: int, _cards: Array) -> void:
			if source == "átengedés" and not probe[0]:
				probe[0] = true
				_expect_blocked_reentry(controller, events, "Átengedés jelzése"))

		if not _play(controller, 0, lead) or not _play(controller, 1, catch_1):
			continue
		_expect(not controller.try_play_card(0, spare),
			"Párbajdöntés előtt a kijátszás tiltott.")
		controller.decide_continue(0, wants_continue)
		_expect(probe[0], "A vizsgált jelzésnek meg kell érkeznie: %s." % source)
		if wants_continue:
			_expect(not controller.try_play_card(0, spare),
				"A folytatásban a nem fogó lap kijátszása tiltott.")
			_play(controller, 0, continuation)
			_play(controller, 1, catch_2)
		else:
			_play(controller, 1, catch_2)

	var previous := start.model
	start.start_new_game()
	_expect(start.model != previous, "A következő önálló újrakezdést el kell fogadni.")
	return true


func _test_corrupt_final_deck() -> bool:
	var deck := Deck.new()
	var lead: CardData = deck.cards.pop_back()
	var reply: CardData = deck.cards.pop_back()
	var controller := _fixture([lead], [reply], [])
	var model := controller.model
	# A makk nyolcast egy második tök nyolcas helyettesíti. A darabszám és a pontszám egyezik.
	deck.cards[1] = _card(Rank.EIGHT, Suit.BELL)
	model.players[0].captured.assign(deck.cards)
	var results: Array[Dictionary] = []
	controller.game_over.connect(func(result: Dictionary) -> void: results.append(result))

	if not _play(controller, 0, lead) or not _play(controller, 1, reply):
		return false
	_expect(model.players[0].captured.size() == 32 and model.players[0].score() == 80,
		"A hibás végpakli darabszáma és összpontszáma egyezzen a szabályossal.")
	_expect(model.phase != Phase.GAME_OVER and results.is_empty(),
		"Hiányzó és duplikált lap esetén nem lehet szabályosan befejezni a mérkőzést.")
	return true
