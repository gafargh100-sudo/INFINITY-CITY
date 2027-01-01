extends PanelContainer

signal map_requested

const BG := Color(0.025, 0.045, 0.075, 0.98)
const CARD := Color(0.065, 0.095, 0.135, 1.0)
const CARD_ALT := Color(0.085, 0.135, 0.17, 1.0)
const ACCENT := Color(0.20, 0.82, 0.72, 1.0)
const GOLD := Color(0.96, 0.72, 0.32, 1.0)
const MUTED := Color(0.62, 0.70, 0.78, 1.0)
const WHITE := Color(0.94, 0.97, 0.99, 1.0)

var page_root: VBoxContainer
var page_title: Label
var clock_label: Label
var balance_label: Label
var current_page := "home"
var city_node: Node
const TOUCH := preload("res://scripts/touch_scroll.gd")
var page_scroll: ScrollContainer
var _state_hash := 0
## Fingers currently on the screen; the page is never rebuilt under them.
var _fingers: Dictionary = {}
## A save action waiting for a yes: [what, slot].
var _asking: Array = []

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = true
		else:
			_fingers.erase(event.index)

func _ready() -> void:
	custom_minimum_size = Vector2(370, 590)
	size = Vector2(370, 590)
	add_theme_stylebox_override("panel", _panel_style(BG, 24, Color(0.18, 0.34, 0.40, 0.95), 2))
	_build_shell()
	_open_page("home")
	refresh()

func _process(_delta: float) -> void:
	if is_instance_valid(clock_label):
		clock_label.text = "%02d:%02d  •  DAY %d" % [GameState.game_hour, GameState.game_minute, GameState.world_day]

func _build_shell() -> void:
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	add_child(outer)
	var status := HBoxContainer.new()
	outer.add_child(status)
	var brand := Label.new()
	brand.text = "◈  INFINITY"
	brand.add_theme_font_size_override("font_size", 16)
	brand.add_theme_color_override("font_color", ACCENT)
	status.add_child(brand)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_child(spacer)
	clock_label = Label.new()
	clock_label.add_theme_color_override("font_color", MUTED)
	status.add_child(clock_label)
	var header := HBoxContainer.new()
	outer.add_child(header)
	var heading_column := VBoxContainer.new()
	heading_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_column)
	page_title = Label.new()
	page_title.text = "Good day, " + GameState.active_protagonist_name()
	page_title.add_theme_font_size_override("font_size", 23)
	page_title.add_theme_color_override("font_color", WHITE)
	page_title.clip_text = true
	heading_column.add_child(page_title)
	var subtitle := Label.new()
	subtitle.text = "YOUR CITY. YOUR LIFE. YOUR MOVE."
	subtitle.add_theme_font_size_override("font_size", 9)
	subtitle.add_theme_color_override("font_color", MUTED)
	heading_column.add_child(subtitle)
	var close := Button.new()
	close.text = "✕ CLOSE"
	close.custom_minimum_size = Vector2(110, 56)
	close.pressed.connect(func(): visible = false)
	_style_button(close, CARD_ALT, WHITE)
	header.add_child(close)
	var rule := ColorRect.new()
	rule.color = Color(0.18, 0.30, 0.36, 1)
	rule.custom_minimum_size.y = 1
	outer.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 12
	scroll.follow_focus = true
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	outer.add_child(scroll)
	page_scroll = scroll
	page_root = VBoxContainer.new()
	page_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_root.add_theme_constant_override("separation", 10)
	scroll.add_child(page_root)
	var dock_rule := ColorRect.new()
	dock_rule.color = Color(0.18, 0.30, 0.36, 1)
	dock_rule.custom_minimum_size.y = 1
	outer.add_child(dock_rule)
	var dock := GridContainer.new()
	dock.columns = 4
	dock.add_theme_constant_override("h_separation", 5)
	outer.add_child(dock)
	for item in [{"id":"home","icon":"⌂","name":"HOME"},{"id":"wallet","icon":"$","name":"MONEY"},{"id":"jobs","icon":"✦","name":"WORK"},{"id":"social","icon":"◎","name":"PEOPLE"}]:
		var button := Button.new()
		button.text = "%s  %s" % [item.icon, item.name]
		button.custom_minimum_size = Vector2(76, 56)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_open_page.bind(str(item.id)))
		_style_button(button, CARD_ALT, ACCENT)
		dock.add_child(button)

func _open_page(page: String) -> void:
	var offset := page_scroll.scroll_vertical if page == current_page else 0
	if page != current_page:
		_asking = []
	current_page = page
	for child in page_root.get_children():
		page_root.remove_child(child)
		child.queue_free()
	match page:
		"home": _build_home()
		"wallet": _build_wallet()
		"jobs": _build_jobs()
		"social": _build_social()
		"properties": _build_properties()
		"garage": _build_garage()
		"lifestyle": _build_lifestyle()
		"justice": _build_justice()
		"transport": _build_transport()
		"gigs": _build_gigs()
		"progress": _build_progress()
		"settings": _build_settings()
		"places": _build_places()
		"saves": _build_saves()
	TOUCH.pass_drags_through(page_root)
	_wrap_long_text(page_root)
	_state_hash = _current_state_hash()
	page_scroll.set_deferred("scroll_vertical", offset)

func _build_prison_record() -> void:
	var card := _card()
	var body := VBoxContainer.new()
	card.add_child(body)
	_kicker(body, "PRISON RECORD")
	var lines: Array = ["You are in %s." % PrisonManager.cell_name(PrisonManager.player_cell)]
	var mates := PrisonManager.cellmates()
	if mates.is_empty():
		lines.append("No cellmate at the moment.")
	for mate in mates:
		lines.append("%s: %s" % [PrisonManager.name_of(mate), PrisonManager.term_text(mate.index)])
	lines.append("")
	lines.append_array(PrisonManager.activity_log.slice(0, 4))
	var text := Label.new()
	text.text = "\n".join(lines)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(text)


func _build_home() -> void:
	page_title.text = "Good day, " + GameState.active_protagonist_name()
	var hero := _card()
	var hero_body := VBoxContainer.new()
	hero.add_child(hero_body)
	var greeting := Label.new()
	greeting.text = GameState.active_protagonist_name().to_upper() + "'S CITY OVERVIEW"
	greeting.add_theme_font_size_override("font_size", 10)
	greeting.add_theme_color_override("font_color", ACCENT)
	hero_body.add_child(greeting)
	balance_label = Label.new()
	balance_label.add_theme_font_size_override("font_size", 27)
	balance_label.add_theme_color_override("font_color", WHITE)
	hero_body.add_child(balance_label)
	var bank := Label.new()
	bank.text = "BANK BALANCE  $%s" % _money(GameState.bank_balance)
	bank.add_theme_color_override("font_color", MUTED)
	hero_body.add_child(bank)
	var stats := GridContainer.new()
	stats.columns = 3
	hero_body.add_child(stats)
	_stat_tile(stats, "HEALTH", GameState.health, Color(0.32,0.83,0.57))
	_stat_tile(stats, "ENERGY", GameState.energy, Color(0.34,0.72,0.96))
	_stat_tile(stats, "MOOD", GameState.mood, Color(0.91,0.69,0.36))
	_stat_tile(stats, "HUNGER", GameState.hunger, Color(0.91,0.69,0.36))
	if GameState.is_in_prison:
		_build_prison_record()
	var apps_title := Label.new()
	apps_title.text = "ALL FEATURES  •  SCROLL, THEN TAP"
	apps_title.add_theme_color_override("font_color", ACCENT)
	apps_title.add_theme_font_size_override("font_size", 12)
	page_root.add_child(apps_title)
	var apps := VBoxContainer.new()
	apps.add_theme_constant_override("separation", 7)
	apps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_root.add_child(apps)
	for item in [
		{"id":"saves","icon":"▤","name":"SAVE & LOAD","detail":"Save, load or delete a game, or start a new one","color":Color(0.16,0.36,0.30)},
		{"id":"places","icon":"◉","name":"PLACES & GPS","detail":"Every location in the city. Tap one to be guided there","color":Color(0.12,0.38,0.55)},
		{"id":"jobs","icon":"✦","name":"CAREERS & WORK","detail":"Jobs, shifts and paid contracts","color":Color(0.15,0.42,0.47)},
		{"id":"social","icon":"◎","name":"CONTACTS & MESSAGES","detail":"Talk to contacts, chat and request money","color":Color(0.35,0.25,0.49)},
		{"id":"wallet","icon":"$","name":"MONEY & BANKING","detail":"Cash, bank balance and transfers","color":Color(0.13,0.40,0.32)},
		{"id":"garage","icon":"▰","name":"GARAGE & VEHICLES","detail":"Owned cars, showroom and vehicle security","color":Color(0.20,0.34,0.52)},
		{"id":"transport","icon":"TAXI","name":"CITY TAXI","detail":"Request a nearby taxi to your current location","color":Color(0.48,0.36,0.12)},
		{"id":"properties","icon":"⌂","name":"PROPERTIES","detail":"Homes and property ownership","color":Color(0.40,0.32,0.18)},
		{"id":"lifestyle","icon":"♡","name":"LIFESTYLE","detail":"Personal needs and everyday services","color":Color(0.48,0.22,0.32)},
		{"id":"justice","icon":"⚖","name":"POLICE & JUSTICE","detail":"Legal status, fines and prison information","color":Color(0.30,0.34,0.39)},
		{"id":"gigs","icon":"▣","name":"COURIER GIGS","detail":"Quick paid deliveries across the city","color":Color(0.45,0.27,0.13)},
		{"id":"progress","icon":"★","name":"CITY PROGRESS","detail":"Places found, tokens and records","color":Color(0.42,0.36,0.12)},
		{"id":"settings","icon":"⚙","name":"SETTINGS","detail":"Camera, sound and navigation options","color":Color(0.22,0.27,0.34)}
	]:
		_app_tile(apps, str(item.id), str(item.icon), str(item.name), str(item.detail), item.color)
	var intel := _card()
	var intel_body := VBoxContainer.new()
	intel.add_child(intel_body)
	var intel_title := Label.new()
	intel_title.text = "✦  CITY INTELLIGENCE"
	intel_title.add_theme_color_override("font_color", GOLD)
	intel_title.add_theme_font_size_override("font_size", 13)
	intel_body.add_child(intel_title)
	var insight := Label.new()
	insight.text = _city_insight()
	insight.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	insight.add_theme_color_override("font_color", WHITE)
	intel_body.add_child(insight)
	var feed := _card()
	var feed_body := VBoxContainer.new()
	feed.add_child(feed_body)
	_kicker(feed_body, "LIVE CITY FEED  •  DAY %d" % GameState.world_day)
	var mission_feed := Label.new()
	mission_feed.text = GameState.get_mission_text()
	mission_feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_feed.add_theme_color_override("font_color", WHITE)
	feed_body.add_child(mission_feed)
	var replay := Button.new()
	replay.text = "▶  WATCH THE CHAPTER MOVIE"
	replay.custom_minimum_size = Vector2(0, 52)
	replay.pressed.connect(func() -> void:
		if is_instance_valid(city_node):
			city_node.call("replay_chapter_movie"))
	feed_body.add_child(replay)
	if not GameState.bank_notifications.is_empty():
		var latest_payment: Dictionary = GameState.bank_notifications[0]
		var payment_alert := Label.new()
		payment_alert.text = "BANK CREDIT  •  +$%s from %s" % [_money(latest_payment.get("amount", 0)), str(latest_payment.get("payer", "Unknown"))]
		payment_alert.add_theme_color_override("font_color", ACCENT)
		payment_alert.add_theme_font_size_override("font_size", 11)
		feed_body.add_child(payment_alert)
	var notice_feed := Label.new()
	notice_feed.text = "LATEST UPDATE  •  " + GameState.notice
	notice_feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_feed.add_theme_font_size_override("font_size", 11)
	notice_feed.add_theme_color_override("font_color", MUTED)
	feed_body.add_child(notice_feed)
	_kicker(feed_body, "PLAYER PROGRESS  •  LEVEL %d" % GameState.player_level)
	var xp_bar := ProgressBar.new()
	xp_bar.min_value = 0
	xp_bar.max_value = maxi(100, GameState.player_level * 100)
	xp_bar.value = GameState.experience
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size.y = 12
	feed_body.add_child(xp_bar)
	_action("SWITCH CHARACTER  •  PLAY AS " + ("MUSTY" if GameState.active_protagonist_id == "brad" else "BRAD"), GameState.switch_protagonist.bind("franklin" if GameState.active_protagonist_id == "brad" else "brad"))
	var map_button := Button.new()
	map_button.text = "⌖  OPEN CITY MAP & GPS"
	map_button.custom_minimum_size.y = 44
	map_button.pressed.connect(func(): map_requested.emit())
	_style_button(map_button, Color(0.10,0.32,0.34), ACCENT)
	page_root.add_child(map_button)

func _build_wallet() -> void:
	page_title.text = "Infinity Wallet"
	var card := _card()
	var body := VBoxContainer.new()
	card.add_child(body)
	_kicker(body, "AVAILABLE CASH")
	var cash := Label.new()
	cash.text = "$" + _money(GameState.wallet)
	cash.add_theme_font_size_override("font_size", 31)
	cash.add_theme_color_override("font_color", ACCENT)
	body.add_child(cash)
	_kicker(body, "BANK SAVINGS")
	var bank := Label.new()
	bank.text = "$" + _money(GameState.bank_balance)
	bank.add_theme_font_size_override("font_size", 24)
	body.add_child(bank)
	_kicker(body, "FINANCIAL SNAPSHOT")
	var snapshot := Label.new()
	snapshot.text = "Owned properties: %d\nCompleted jobs: %d\nCareer salary: $%d per shift\nLevel %d  •  %d XP" % [GameState.owned_properties.size(), GameState.completed_jobs, GameState.daily_salary, GameState.player_level, GameState.experience]
	snapshot.add_theme_color_override("font_color", MUTED)
	body.add_child(snapshot)
	_note("Bank transfers are completed at Infinity City Bank. Property purchases can combine wallet cash and bank savings.")
	_section("CASH ACCESS")
	_note("Withdrawals require Musty to be physically at Infinity ATM or Infinity City Bank. Cash is needed for shops, food and everyday purchases.")
	for amount in [100, 250, 500]:
		_action("WITHDRAW $%d" % amount, GameState.withdraw_cash.bind(amount), GameState.bank_balance < amount)
	if GameState.cash_debt > 0:
		_section("HOSPITAL PAYMENT DEADLINE")
		if GameState.hospital_service_stage == 0:
			_note("Medical debt: $%s. Pay within %d in-game day(s) or the hospital will assign ward cleaning and supply errands." % [_money(GameState.cash_debt), GameState.hospital_debt_days_remaining])
		else:
			_note("HOSPITAL COMMUNITY SERVICE ACTIVE • Step %d/3. Follow GPS: clean the ward, collect supplies, then return them to the hospital." % GameState.hospital_service_stage)
		_section("MEDICAL DEBT")
		_note("Outstanding hospital debt: $%s. Pay from available cash and bank savings." % _money(GameState.cash_debt))
		_action("REPAY $100 MEDICAL DEBT", GameState.pay_medical_debt.bind(100), GameState.wallet + GameState.bank_balance < 100)
		_action("REPAY ALL MEDICAL DEBT", GameState.pay_medical_debt.bind(GameState.cash_debt), GameState.wallet + GameState.bank_balance < GameState.cash_debt)
	_section("RECENT BANK ACTIVITY")
	if GameState.bank_notifications.is_empty():
		_note("No incoming transfers yet. Money sent by your contacts will appear here instantly.")
	else:
		for payment in GameState.bank_notifications.slice(0, 6):
			var payment_card := _card()
			var payment_body := VBoxContainer.new()
			payment_card.add_child(payment_body)
			var payment_head := Label.new()
			payment_head.text = "+$%s  •  %s" % [_money(payment.get("amount", 0)), str(payment.get("payer", "Unknown"))]
			payment_head.add_theme_color_override("font_color", ACCENT)
			payment_head.add_theme_font_size_override("font_size", 16)
			payment_body.add_child(payment_head)
			var payment_reason := Label.new()
			payment_reason.text = "%s  •  DAY %d" % [str(payment.get("reason", "Transfer")), int(payment.get("day", 1))]
			payment_reason.add_theme_color_override("font_color", MUTED)
			payment_reason.add_theme_font_size_override("font_size", 10)
			payment_body.add_child(payment_reason)
	_section("OUTGOING TRANSFERS")
	if GameState.bank_transaction_history.is_empty():
		_note("No outgoing payments recorded.")
	else:
		for transaction in GameState.bank_transaction_history.slice(0, 8):
			_note("-$%s  •  %s  •  DAY %d" % [_money(transaction.get("amount", 0)), str(transaction.get("contact", "Contact")), int(transaction.get("day", 1))])
	_action("OPEN CITY MAP", func(): map_requested.emit())

func _build_jobs() -> void:
	page_title.text = "Work & Opportunities"
	_section("CAREER APPLICATIONS")
	for job in [{"id":"metro","label":"Metro Logistics","role":"Courier Associate"},{"id":"bank","label":"Infinity City Bank","role":"Customer Assistant"},{"id":"market","label":"Riverside Market","role":"Store Assistant"},{"id":"hospital","label":"Old Town Hospital","role":"Reception Assistant"}]:
		var data: Dictionary = GameState.EMPLOYERS[job.id]
		_action("%s  •  $%d / shift\n%s" % [job.label, int(data.salary), job.role], GameState.apply_for_job.bind(str(job.id)))
	_section("ELITE CONTRACTS  •  $200,000+")
	_note("Major clients pay six figures for executive assignments. Work alone and keep 100%, or meet Brad first and split the contract 60/40.")
	for contract_id in GameState.CONTRACT_CATALOG:
		var contract: Dictionary = GameState.CONTRACT_CATALOG[contract_id]
		if int(contract.reward) >= 200000:
			var label := "%s\nTOTAL $%s  •  YOUR TEAM SHARE $%s  •  %d sec deadline" % [contract.name, _money(contract.reward), _money(int(floor(float(contract.reward) * 0.6))), int(contract.deadline)]
			_action(label + "\nTAKE SOLO  •  KEEP 100%", GameState.accept_high_value_contract.bind(str(contract_id), false), GameState.contract_stage != 0)
			_action("TAKE WITH BRAD  •  MUSTY 60% / BRAD 40%", GameState.accept_high_value_contract.bind(str(contract_id), true), GameState.contract_stage != 0 or not GameState.brad_crew_ready)
	if GameState.friend_mission_stage >= 4:
		_section("AMINA'S PATIENT TRANSPORT REFERRALS")
		_note("Use your own vehicle. Follow the live GPS marker to Grace, park your vehicle nearby, let her board, then drive her to Old Town Hospital. Keep the appointment promise to earn $700.")
		if GameState.patient_transport_stage == 4:
			_action("COLLECT AMINA'S $700 REFERRAL PAYMENT", GameState.collect_patient_transport_payment)
		else:
			_action("ACCEPT PATIENT TRANSPORT RUN", GameState.start_patient_transport_run, GameState.patient_transport_stage != 0)
		if GameState.patient_transport_stage > 0:
			_note(GameState.get_mission_text())
	_section("STANDARD CONTRACTS")
	for contract_id in GameState.CONTRACT_CATALOG:
		var contract: Dictionary = GameState.CONTRACT_CATALOG[contract_id]
		if int(contract.reward) < 200000:
			_action("%s\n$%s  •  %d sec deadline" % [contract.name, _money(contract.reward), int(contract.deadline)], GameState.accept_high_value_contract.bind(str(contract_id)), GameState.contract_stage != 0)
	_action("COLLECT COMPLETED CONTRACT PAYMENT", GameState.collect_contract_payment, GameState.contract_stage != 2)
	_note("Complete the GPS objective before the deadline. Team jobs require Brad to be physically met first.")

func _build_social() -> void:
	page_title.text = "People & Contacts"
	var card := _card()
	var body := VBoxContainer.new()
	card.add_child(body)
	_kicker(body, "BEST FRIEND  •  BRAD'S INDEPENDENT LIFE")
	var brad_profile: Dictionary = GameState.brad_profile
	var brad_life := Label.new()
	brad_life.text = "HOME  %s\nWORK  %s\nCASH  $%s  •  BANK  $%s\nAMBITION  %s\nRELATIONSHIP  %s" % [str(brad_profile.get("home","Riverside Apartment")),str(brad_profile.get("job","Independent Vehicle Broker")),_money(brad_profile.get("cash",1200)),_money(brad_profile.get("bank",18500)),str(brad_profile.get("ambition","Build a transport company")),str(brad_profile.get("relationship","Single"))]
	brad_life.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brad_life.add_theme_color_override("font_color", MUTED)
	body.add_child(brad_life)
	var brad := Label.new()
	brad.text = "BRAD  •  " + ("CREW READY" if GameState.brad_crew_ready else "WAITING AT MEET POINT" if GameState.brad_meeting_arrived else "ON HIS WAY" if GameState.brad_meeting_active else "BACKUP ACTIVE" if GameState.brad_is_companion else "AVAILABLE")
	brad.add_theme_font_size_override("font_size", 20)
	brad.add_theme_color_override("font_color", ACCENT)
	body.add_child(brad)
	if GameState.active_protagonist_id == "brad":
		_action("SWITCH BACK TO MUSTY", GameState.switch_protagonist.bind("franklin"))
	else:
		_action("PLAY AS BRAD", GameState.switch_protagonist.bind("brad"))
		_action("CALL BRAD  •  REQUEST BACKUP", GameState.call_brad_for_backup)
	if not GameState.brad_pending_call.is_empty():
		var brad_offer: Dictionary = GameState.brad_pending_call
		_section("INCOMING CALL  •  BRAD")
		_note("Brad: %s" % str(brad_offer.get("title","I have something to discuss.")))
		if str(brad_offer.get("type","")) == "business":
			_note("Investment: $%s  •  Your projected return: $%s" % [_money(brad_offer.get("investment",0)),_money(brad_offer.get("reward",0))])
		elif str(brad_offer.get("type","")) == "network_job":
			_note("Amina's referral has introduced a vehicle client. Work with Brad to inspect the deal and deliver the paperwork. Team payout: $5,000.")
		else:
			_note("Help Brad with this job. Potential reward: $%s." % _money(brad_offer.get("reward",0)))
		_action("ACCEPT BRAD'S CALL", GameState.accept_brad_call)
		_action("DECLINE FOR NOW", GameState.decline_brad_call)
	if GameState.active_protagonist_id == "franklin":
		_action("CALL BRAD  •  MEET AT CENTRAL PLAZA", GameState.call_brad_to_meeting.bind("plaza"))
		_action("CALL BRAD  •  MEET AT INFINITY BANK", GameState.call_brad_to_meeting.bind("bank"))
		_action("CALL BRAD  •  MEET AT OLD TOWN HOSPITAL", GameState.call_brad_to_meeting.bind("hospital"))
		if GameState.brad_meeting_active:
			_note("Brad is travelling to the agreed location. Follow the GPS or wait for his arrival.")
		if GameState.brad_meeting_arrived:
			_action("MEET BRAD HERE  •  FORM CREW", GameState.meet_brad)
	if GameState.brad_crew_ready:
		_note("CREW READY: Brad is with you. His earned share so far: $%s." % _money(GameState.brad_earnings))
	else:
		_note("Brad's lifetime contract earnings: $%s." % _money(GameState.brad_earnings))
	_section("YOUR SOCIAL CIRCLE")
	for person in [{"id":"maya","name":"Maya"},{"id":"stranger_1","name":"Daniel"},{"id":"stranger_2","name":"Amina"},{"id":"stranger_3","name":"David"},{"id":"stranger_6","name":"Grace"}]:
		var affinity := int(GameState.relationships.get(person.id, 0))
		var status := str(GameState.relationship_status.get(person.id, "Acquaintance"))
		var memory_summary := GameState.get_social_memory_summary(str(person.id))
		_action("%s  •  %s  •  Trust %d\n%s" % [person.name, status, affinity, memory_summary], GameState.request_date.bind(str(person.id)))
	_note("Meet people in the city and build trust through real conversations before asking for a date.")
	_section("ASK SOMEONE FOR MONEY")
	_note("Choose a contact and amount. Trust matters: close friends may help, while others may ask you to complete a task first.")
	for person in [{"id":"brad","name":"Brad"},{"id":"maya","name":"Maya"},{"id":"stranger_1","name":"Daniel"},{"id":"stranger_2","name":"Amina"},{"id":"stranger_3","name":"David"}]:
		if str(person.id) == GameState.active_protagonist_id:
			continue
		var trust := int(GameState.relationships.get(person.id, 0))
		var trust_label := "Trust %d" % trust
		var contact_card := _card()
		var contact_body := VBoxContainer.new()
		contact_card.add_child(contact_body)
		var contact_name := Label.new()
		contact_name.text = "%s  •  %s" % [person.name, trust_label]
		contact_name.add_theme_color_override("font_color", WHITE)
		contact_body.add_child(contact_name)
		var request_row := HBoxContainer.new()
		contact_body.add_child(request_row)
		for amount in [50, 150, 500]:
			var request_button := Button.new()
			request_button.text = "$%d" % amount
			request_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			request_button.custom_minimum_size.y = 52
			request_button.pressed.connect(GameState.request_money_from_contact.bind(str(person.id), amount))
			_style_button(request_button, CARD_ALT, ACCENT)
			request_row.add_child(request_button)
	if not GameState.money_request_offer.is_empty():
		var offer := GameState.money_request_offer
		var offer_card := _card()
		var offer_body := VBoxContainer.new()
		offer_card.add_child(offer_body)
		_kicker(offer_body, "A FAVOUR IN EXCHANGE FOR MONEY")
		var offer_text := Label.new()
		offer_text.text = "%s will pay $%s if you complete: %s" % [str(offer.get("name", "Contact")), _money(offer.get("amount", 0)), str(offer.get("task", "an errand"))]
		offer_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		offer_text.add_theme_color_override("font_color", WHITE)
		offer_body.add_child(offer_text)
		_action("ACCEPT FAVOUR  •  START GPS TASK", GameState.accept_money_favour)
		_action("DECLINE OFFER", GameState.decline_money_favour)
	elif GameState.money_favour_active:
		_note("FAVOUR ACTIVE: Reach the marked destination. Time remaining: %d seconds. Payment: $%s." % [int(GameState.money_favour_time_remaining), _money(GameState.money_favour_amount)])
	_section("DIRECT MESSAGES  •  CONTACTS")
	_note("Send a message from your phone. Replies are part of the city's in-game contact system and remain in your chat history.")
	for person in [{"id":"brad","name":"Brad"},{"id":"maya","name":"Maya"},{"id":"stranger_1","name":"Daniel"},{"id":"stranger_2","name":"Amina"},{"id":"stranger_3","name":"David"}]:
		var contact_id := str(person.id)
		if contact_id == GameState.active_protagonist_id:
			continue
		var chat_card := _card()
		var chat_body := VBoxContainer.new()
		chat_card.add_child(chat_body)
		_kicker(chat_body, str(person.name).to_upper() + "  •  CHAT")
		var thread: Array = GameState.message_threads.get(contact_id, [])
		for message in thread.slice(maxi(0, thread.size() - 4), thread.size()):
			var message_label := Label.new()
			message_label.text = "%s: %s" % [str(message.get("sender", "")), str(message.get("body", ""))]
			message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			message_label.add_theme_color_override("font_color", WHITE if str(message.get("sender", "")) == "You" else MUTED)
			chat_body.add_child(message_label)
		var message_row := HBoxContainer.new()
		chat_body.add_child(message_row)
		var message_input := LineEdit.new()
		message_input.placeholder_text = "Write a message..."
		message_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		message_row.add_child(message_input)
		var send_button := Button.new()
		send_button.text = "SEND"
		send_button.custom_minimum_size.x = 68
		send_button.pressed.connect(func(): GameState.send_message_to_contact(contact_id, message_input.text))
		_style_button(send_button, CARD_ALT, ACCENT)
		message_row.add_child(send_button)
		var account_balance := int(GameState.brad_profile.get("bank", 0)) if contact_id == "brad" else int(GameState.contact_account_balances.get(contact_id, 0))
		var account_label := Label.new()
		account_label.text = "YOUR BANK  $%s   •   RECIPIENT ACCOUNT  $%s" % [_money(GameState.bank_balance), _money(account_balance)]
		account_label.add_theme_color_override("font_color", MUTED)
		chat_body.add_child(account_label)
		var transfer_amount_row := HBoxContainer.new()
		chat_body.add_child(transfer_amount_row)
		var transfer_amount := SpinBox.new()
		transfer_amount.min_value = 1
		transfer_amount.max_value = maxf(1.0, float(GameState.bank_balance))
		transfer_amount.step = 50
		transfer_amount.value = minf(250.0, maxf(1.0, float(GameState.bank_balance)))
		transfer_amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		transfer_amount_row.add_child(transfer_amount)
		var transfer_now := Button.new()
		transfer_now.text = "SEND FROM BANK"
		transfer_now.disabled = GameState.bank_balance <= 0
		transfer_now.pressed.connect(func(): GameState.send_money_to_contact(contact_id, int(transfer_amount.value)))
		_style_button(transfer_now, CARD_ALT, GOLD)
		transfer_amount_row.add_child(transfer_now)
		var transfer_row := HBoxContainer.new()
		chat_body.add_child(transfer_row)
		for amount in [100, 250, 500, 1000]:
			var transfer_button := Button.new()
			transfer_button.text = "$%d" % amount
			transfer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			transfer_button.custom_minimum_size.y = 52
			transfer_button.disabled = GameState.bank_balance < amount
			transfer_button.pressed.connect(GameState.send_money_to_contact.bind(contact_id, amount))
			_style_button(transfer_button, CARD_ALT, GOLD)
			transfer_row.add_child(transfer_button)
	_section("BANK TRANSFER HISTORY")
	if GameState.bank_transaction_history.is_empty():
		_note("No outgoing payments recorded.")
	else:
		for transaction in GameState.bank_transaction_history.slice(0, 8):
			_note("SENT  $%s  •  %s  •  DAY %d\nREF  %s" % [_money(transaction.get("amount", 0)), str(transaction.get("contact", "Contact")), int(transaction.get("day", 1)), str(transaction.get("reference", "—"))])
	_section("HOUSEHOLD")
	_note("Household members: " + (", ".join(GameState.family_members) if not GameState.family_members.is_empty() else "No household members yet."))

func _build_properties() -> void:
	page_title.text = "Property Portfolio"
	var summary := _card()
	var body := VBoxContainer.new()
	summary.add_child(body)
	_kicker(body, "YOUR REAL ESTATE")
	var count := Label.new()
	count.text = "%d PROPERTIES OWNED" % GameState.owned_properties.size()
	count.add_theme_font_size_override("font_size", 20)
	count.add_theme_color_override("font_color", ACCENT)
	body.add_child(count)
	var daily := 0
	for property_id in GameState.owned_properties:
		if GameState.PROPERTY_CATALOG.has(property_id):
			daily += int(GameState.PROPERTY_CATALOG[property_id].get("income", 0))
	_note("Current listed income: $%s per in-game day. Income is deposited when a new day advances." % _money(daily))
	_section("CITY PROPERTY LISTINGS")
	for property_id in GameState.PROPERTY_CATALOG:
		var property: Dictionary = GameState.PROPERTY_CATALOG[property_id]
		var owned: bool = GameState.owned_properties.has(property_id)
		var rent := int(property.get("income", 0))
		var label := "%s\n%s  •  %s" % [property.name, "OWNED" if owned else "$"+_money(property.price), ("$%s / day" % _money(rent)) if rent > 0 else "Personal residence"]
		_action(label, GameState.purchase_property.bind(str(property_id)), owned)

func _build_garage() -> void:
	page_title.text = "Garage & Equipment"
	_section("MY REGISTERED CARS")
	if GameState.owned_vehicles.is_empty():
		_note("You have no registered car yet. Buy one in the showroom below and it appears here, ready to call.")
	for owned_id in GameState.owned_vehicles:
		var info: Dictionary = GameState.VEHICLE_CATALOG.get(owned_id, {})
		_action("CALL MY %s" % str(info.get("name", owned_id)).to_upper(), func():
			if is_instance_valid(city_node) and city_node.call("call_vehicle", str(owned_id)):
				visible = false
			else:
				_open_page("garage"), GameState.is_in_prison)
	_section("ACTIVE VEHICLE")
	var active_vehicle = city_node.get("owned_vehicle") if is_instance_valid(city_node) else null
	var condition_text := "UNKNOWN"
	if is_instance_valid(active_vehicle):
		condition_text = "%d%%" % roundi(float(active_vehicle.get("vehicle_condition")))
	_note("Current car: " + (GameState.active_vehicle_id if GameState.active_vehicle_id != "" else "No vehicle registered") + "\nSecurity: " + ("LOCKED" if GameState.car_is_locked else "UNLOCKED") + "\nVehicle condition: " + condition_text)
	_action("LOCK PARKED VEHICLE", GameState.lock_owned_car)
	_action("UNLOCK VEHICLE", GameState.unlock_owned_car)
	_action("CALL MOBILE MECHANIC  •  REPAIR VEHICLE", func():
		if is_instance_valid(city_node) and city_node.has_method("repair_active_vehicle"):
			city_node.call("repair_active_vehicle")
		else:
			GameState.set_notice("Mobile mechanic service is unavailable right now.")
	)
	_section("VEHICLE SHOWROOM")
	for vehicle_id in GameState.VEHICLE_CATALOG:
		var vehicle: Dictionary = GameState.VEHICLE_CATALOG[vehicle_id]
		var owned: bool = GameState.owned_vehicles.has(vehicle_id)
		_action("%s  •  $%s" % [vehicle.name, _money(vehicle.price)], GameState.purchase_vehicle.bind(str(vehicle_id)), owned)
	_section("WEAPON STORAGE")
	for weapon_id in GameState.WEAPON_CATALOG:
		var weapon: Dictionary = GameState.WEAPON_CATALOG[weapon_id]
		var owned: bool = int(GameState.weapon_inventory.get(weapon_id, 0)) > 0
		var selected: bool = str(GameState.equipped_weapon_id) == str(weapon_id)
		_action("%s  •  %s" % [weapon.name, "EQUIPPED" if selected else ("OWNED" if owned else "$"+_money(weapon.price))], GameState.equip_weapon.bind(str(weapon_id)) if owned else GameState.purchase_weapon.bind(str(weapon_id)), selected)
	_section("AMMUNITION")
	for kind in Arsenal.AMMO_PACK:
		var pack: Array = Arsenal.AMMO_PACK[kind]
		_action("%d %s ROUNDS  •  $%d  (carrying %d)" % [pack[0], str(kind).to_upper(), pack[1], int(GameState.ammo_reserve.get(kind, 0))], GameState.purchase_ammo.bind(str(kind)))

func _build_lifestyle() -> void:
	page_title.text = "Lifestyle & Home"
	_section("HUNGER & NUTRITION")
	_note("Hunger: %d%%  •  Days without food: %d/7\nHealth: %d%%  •  Medical debt: $%s\nEat regularly. After 3 days without food health starts falling; after 7 days Musty is hospitalised." % [GameState.hunger, GameState.days_without_food, GameState.health, _money(GameState.cash_debt)])
	_action("EAT A HOT MEAL  •  %d IN BAG" % int(GameState.inventory.get("meal", 0)), GameState.eat_food.bind("meal"), int(GameState.inventory.get("meal", 0)) <= 0)
	_action("EAT HOME-COOKED MEAL  •  %d IN BAG" % int(GameState.inventory.get("home_cooked_meal", 0)), GameState.eat_food.bind("home_cooked_meal"), int(GameState.inventory.get("home_cooked_meal", 0)) <= 0)
	_action("OPEN RIVERSIDE MARKET ON MAP", func(): map_requested.emit())
	_section("PERSONAL WELLBEING")
	_note("Energy %d%%   •   Mood %d%%   •   Health %d%%" % [GameState.energy, GameState.mood, GameState.health])
	_action("SLEEP  •  RESTORE ENERGY", GameState.home_action.bind("sleep"))
	_action("COOK A MEAL  •  $15  (STAND AT YOUR STOVE)", GameState.home_action.bind("cook"))
	_action("RELAX AT HOME", GameState.home_action.bind("relax"))
	_section("EDUCATION")
	_note("College credits earned: %d. Visit the university to enrol, attend classes and take exams." % GameState.college_credits)
	_section("DAILY LIFE")
	_note("World day %d  •  Player level %d\nYour lifestyle actions depend on being at the correct location." % [GameState.world_day, GameState.player_level])

func _build_transport() -> void:
	page_title.text = "City Transport"
	_section("ON-DEMAND TAXI")
	_note("Request the closest available city taxi. The driver will follow the road network to your current pickup point. Walk close to the vehicle and use INTERACT to board, then choose your destination on the map.")
	_action("REQUEST NEAREST AVAILABLE TAXI", func():
		if is_instance_valid(city_node) and city_node.has_method("request_taxi_pickup"):
			city_node.call("request_taxi_pickup")
		else:
			GameState.set_notice("Taxi dispatch is not available from this location.")
	)
	_section("TAXI RANKS")
	_note("Central Taxi Rank • West Market Taxi Rank • Financial Quarter Taxi Rank")
	_action("OPEN CITY MAP & FIND TAXI RANKS", func(): map_requested.emit())
	_section("FARE POLICY")
	_note("Taxi fare is calculated from the road route. You see the fare and confirm payment before a passenger trip begins. Pickup requests do not charge until you board and choose a destination.")

func _build_justice() -> void:
	page_title.text = "Justice & Safety"
	var card := _card()
	var body := VBoxContainer.new()
	card.add_child(body)
	_kicker(body, "CURRENT STATUS")
	var status := Label.new()
	if GameState.is_in_prison:
		status.text = "IN CUSTODY  •  %s LEFT  •  %02d:%02d" % [GameState.prison_time_text(), GameState.game_hour, GameState.game_minute]
	elif GameState.wanted_level > 0:
		status.text = "WANTED  •  %d / 5 STARS" % GameState.wanted_level
	else:
		status.text = "NO ACTIVE WARRANT"
	status.add_theme_font_size_override("font_size", 19)
	status.add_theme_color_override("font_color", Color(1.0,0.48,0.34) if GameState.wanted_level > 0 or GameState.is_in_prison else ACCENT)
	body.add_child(status)
	if GameState.is_in_prison:
		_note("Your sentence runs on real time: 20 minutes, plus 5 for every fight. The day inside: breakfast 07:00, showers 08:00, work 09:00, lunch 12:00, free time 13:00, evening meal 18:00, locked in from 19:00.")
	_section("BAIL & RECRUIT")
	_note("Visit City Correctional Facility in person. Pay an inmate's bail and, if they agree, they will be released and join your crew. Recruits follow you through the city. Crew limit: 3.")
	if GameState.npc_prisoners.is_empty():
		_note("No arrested residents are currently being held here. Wanted people may be arrested as city events occur.")
	else:
		for prisoner in GameState.npc_prisoners:
			var prisoner_id := str(prisoner.get("id", ""))
			var prisoner_name := str(prisoner.get("name", "Former resident"))
			var bail_fee := int(prisoner.get("bail_fee", 750))
			var days_left := int(prisoner.get("days", 7))
			_action("BAIL & RECRUIT %s  •  $%d\n%d day(s) remaining" % [prisoner_name, bail_fee, days_left], GameState.bail_and_recruit_prisoner.bind(prisoner_id), GameState.npc_crew.size() >= 3 or GameState.wallet < bail_fee)
	_section("YOUR CREW  •  %d / 3" % GameState.npc_crew.size())
	if GameState.npc_crew.is_empty():
		_note("You have not recruited anyone yet.")
	else:
		for recruit in GameState.npc_crew:
			_note("%s  •  CREW MEMBER\nRole: Personal backup • Status: Follows you around the city." % str(recruit.get("name", "Crew member")))
	_note("Low wanted levels can be escaped by reaching a safehouse or staying ahead of police. High wanted levels bring stronger pursuit.")
	_action("OPEN CITY MAP", func(): map_requested.emit())

func _build_gigs() -> void:
	page_title.text = "Courier Gigs"
	_note("Collect a parcel and deliver it before the timer runs out. The GPS guides both legs, and a delivery streak raises your pay by up to 50%.")
	if GameState.courier_stage == 0:
		_action("FIND A DELIVERY JOB", func():
			GameState.start_courier_gig()
			_open_page("gigs"), GameState.is_in_prison)
	else:
		_note("%s\nPay: $%d\nTime left: %d seconds" % ["Collect the parcel" if GameState.courier_stage == 1 else "Deliver the parcel", GameState.courier_pay, int(GameState.courier_time_remaining)])
		_action("CANCEL THIS GIG", func():
			GameState.cancel_courier_gig()
			_open_page("gigs"))
	_note("Deliveries completed: %d\nCurrent streak: %d" % [GameState.gigs_completed, GameState.courier_streak])

func _build_progress() -> void:
	page_title.text = "City Progress"
	var total: int = GameState._place_list().size()
	_section("EXPLORATION")
	_note("Places visited: %d / %d\nEach new place pays $25. Visiting all of them pays $1,000." % [GameState.discovered_places.size(), total])
	_section("RECORDS")
	_note("Gold tokens: %d\nTaxi rides: %d\nCourier deliveries: %d\nJobs completed: %d\nLevel %d" % [GameState.collected_tokens.size(), GameState.taxi_rides, GameState.gigs_completed, GameState.completed_jobs, GameState.player_level])

func _build_settings() -> void:
	page_title.text = "Settings"
	_section("CAMERA SENSITIVITY")
	for choice in [["LOW", 0.6], ["NORMAL", 1.0], ["HIGH", 1.6]]:
		_setting_choice("look_sensitivity", choice[0], choice[1])
	_section("JOYSTICK AND BUTTON SIZE")
	for choice in [["SMALL", 0.8], ["NORMAL", 1.0], ["LARGE", 1.2]]:
		_setting_choice("control_size", choice[0], choice[1])
	_section("LAYOUT: RIGHT-HANDED OR LEFT-HANDED")
	for choice in [["RIGHT-HANDED (JOYSTICK ON THE LEFT)", false], ["LEFT-HANDED (JOYSTICK ON THE RIGHT)", true]]:
		_setting_choice("left_handed", choice[0], choice[1])
	_section("JOYSTICK DEAD ZONE")
	for choice in [["SMALL", 0.10], ["NORMAL", 0.16], ["LARGE (SHAKY THUMBS)", 0.25]]:
		_setting_choice("dead_zone", choice[0], choice[1])
	_section("JOYSTICK PLACE")
	_action("MOVE THE JOYSTICK", func():
		city_node._toggle_phone()
		city_node.mobile_controls.begin_placing())
	_action("RESET CONTROLS TO USUAL", func():
		for key in ["control_size", "left_handed", "dead_zone", "stick_spot"]:
			GameState.set_setting(key, {"control_size": 1.0, "left_handed": false, "dead_zone": 0.16, "stick_spot": Vector2.ZERO}[key])
		_open_page(current_page))
	_section("CONVERSATION TEXT")
	for choice in [["NORMAL", 1.0], ["LARGE", 1.25]]:
		_setting_choice("text_size", choice[0], choice[1])
	_section("SOUND")
	for choice in [["OFF", 0.0], ["QUIET", 0.4], ["FULL", 1.0]]:
		_setting_choice("volume", choice[0], choice[1])
	_section("GPS ARROWS ON THE ROAD")
	for choice in [["SHOW", true], ["HIDE", false]]:
		_setting_choice("route_arrows", choice[0], choice[1])
	_section("GRAPHICS")
	for choice in [["HIGH QUALITY", "high"], ["SMOOTH (FASTER PHONE)", "smooth"]]:
		_setting_choice("graphics", choice[0], choice[1])
	_section("FRAME RATE COUNTER")
	for choice in [["SHOW", true], ["HIDE", false]]:
		_setting_choice("show_fps", choice[0], choice[1])

# --- Save & load ------------------------------------------------------------
func _build_saves() -> void:
	page_title.text = "Save & Load"
	if not _asking.is_empty():
		var what: String = _asking[0]
		var slot: int = _asking[1]
		var question: String = {
			"save": "Replace the game saved in slot %d?" % slot,
			"load": "Load slot %d? Anything you have not saved to a slot will be lost." % slot,
			"delete": "Delete slot %d for good? This cannot be undone." % slot,
			"new": "Start a new game? Your saved slots are kept. Anything you have not saved to a slot will be lost.",
		}[what]
		_note(question)
		_action("YES, " + {"save": "REPLACE IT", "load": "LOAD IT", "delete": "DELETE IT", "new": "START NEW GAME"}[what], _carry_out.bind(what, slot))
		_action("NO, GO BACK", func():
			_asking = []
			_open_page("saves"))
		return
	for slot in range(1, GameState.SLOT_COUNT + 1):
		var info: Dictionary = GameState.slot_info(slot)
		var card := _card()
		var body := VBoxContainer.new()
		card.add_child(body)
		_kicker(body, "SLOT %d" % slot)
		var summary := Label.new()
		if info.is_empty():
			summary.text = "Empty"
		elif info.has("damaged"):
			summary.text = "This save is damaged"
		else:
			summary.text = "Chapter %d  •  Day %d  •  $%s%s\n%s" % [info.chapter, info.day, _money(info.money), "  •  In prison" if info.prison else "", info.saved_at]
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(summary)
		var row := HBoxContainer.new()
		body.add_child(row)
		for choice in [["SAVE", "save", false], ["LOAD", "load", info.is_empty() or info.has("damaged")], ["DELETE", "delete", info.is_empty()]]:
			var button := Button.new()
			button.name = "%s_%d" % [choice[1], slot]
			button.text = choice[0]
			button.disabled = choice[2]
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.custom_minimum_size.y = 52
			_style_button(button, CARD_ALT, ACCENT)
			# Saving into an empty slot loses nothing, so it needs no question.
			if choice[1] == "save" and info.is_empty():
				button.pressed.connect(_carry_out.bind("save", slot))
			else:
				button.pressed.connect(_ask.bind(choice[1], slot))
			row.add_child(button)
	_section("START AGAIN")
	_action("NEW GAME", _ask.bind("new", 0))

func _ask(what: String, slot: int) -> void:
	_asking = [what, slot]
	_open_page("saves")
	page_scroll.set_deferred("scroll_vertical", 0)

func _carry_out(what: String, slot: int) -> void:
	_asking = []
	match what:
		"save":
			var where: Variant = null
			if is_instance_valid(GameState.player):
				# Indoors, keep the street door: the room is not there after loading.
				where = GameState.player.global_position
				if is_instance_valid(city_node) and not str(city_node.current_building_id).is_empty():
					where = city_node.current_building_exit
				elif is_instance_valid(city_node) and is_instance_valid(city_node.owned_vehicle) and is_instance_valid(city_node.owned_vehicle.get("driver")):
					# Beside the car, not inside it.
					where = city_node.owned_vehicle.global_position + city_node.owned_vehicle.global_basis.x * 2.4
			var saved: bool = GameState.save_slot(slot, where)
			GameState.set_notice("Game saved in slot %d." % slot if saved else "The game could not be saved.")
		"delete":
			if GameState.delete_slot(slot):
				GameState.set_notice("Slot %d deleted." % slot)
		"load":
			if GameState.load_slot(slot):
				GameState.restart_city.call_deferred()
				return
			GameState.set_notice("Slot %d could not be loaded." % slot)
		"new":
			GameState.new_game()
			GameState.restart_city.call_deferred()
			return
	_open_page("saves")

# --- Places & GPS ----------------------------------------------------------
const PLACE_GROUPS := [["ALL", "all"], ["WORK & SHOPS", "work"], ["FOOD & FUN", "fun"], ["SERVICES", "service"], ["HOMES & TAXIS", "home"]]
const PLACE_KINDS := {"work": ["office", "bank", "university", "dealership", "weapons", "market", "mall", "job"], "fun": ["cafe", "park", "plaza", "cinema", "club", "arcade", "restaurant", "gym", "library", "hotel"], "service": ["hospital", "atm", "police", "fire", "prison"], "home": ["player_home", "home", "taxi"]}
var places_group := "all"

func _build_places() -> void:
	page_title.text = "Places & GPS"
	if GameState.is_in_prison:
		_note("GPS is unavailable while you are serving your sentence.")
		return
	var current: Dictionary = city_node.navigation_destination
	if city_node.navigation_user_selected and not current.is_empty():
		_note("GPS is guiding you to: %s" % str(current.get("name", "Dropped Pin")))
		_action("STOP GUIDING ME", func():
			city_node._clear_navigation_destination()
			_open_page(current_page))
	# Compact filters, so the places themselves are on screen straight away.
	var filters := HFlowContainer.new()
	page_root.add_child(filters)
	for group in PLACE_GROUPS:
		var chip := Button.new()
		chip.text = ("● " if places_group == group[1] else "") + group[0]
		chip.custom_minimum_size = Vector2(112, 46)
		chip.add_theme_font_size_override("font_size", 13)
		chip.pressed.connect(func():
			places_group = group[1]
			_open_page(current_page))
		_style_button(chip, CARD_ALT, WHITE)
		filters.add_child(chip)
	var here := Vector2.ZERO
	if is_instance_valid(GameState.player):
		here = Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
		if not str(city_node.current_building_id).is_empty():
			# Indoors, measure from the street door rather than the room.
			here = Vector2(city_node.current_building_exit.x, city_node.current_building_exit.z)
	var places: Array = city_node.MAP_SCRIPT.LOCATIONS.filter(func(place): return places_group == "all" or str(place.building_type) in PLACE_KINDS[places_group])
	places.sort_custom(func(a, b): return here.distance_squared_to(a.position) < here.distance_squared_to(b.position))
	_section("%d PLACES  •  NEAREST FIRST  •  TAP TO GO" % places.size())
	for place in places:
		_action("%s\n%dm  •  %s" % [place.name, roundi(here.distance_to(place.position)), place.district], city_node._set_navigation_destination.bind(place))
		page_root.get_child(page_root.get_child_count() - 1).set_meta("place_id", str(place.id))

func _setting_choice(key: String, label: String, value: Variant) -> void:
	var current: bool = GameState.settings.get(key) == value
	_action(("●  " if current else "○  ") + label, func():
		GameState.set_setting(key, value)
		_open_page(current_page))

func _city_insight() -> String:
	if GameState.days_without_food >= 6:
		return "MEDICAL EMERGENCY: You are close to the seven-day starvation limit. Eat immediately or you will be hospitalised and billed."
	if GameState.days_without_food >= 3:
		return "STARVATION WARNING: Your health is falling because you have not eaten for %d days. Buy a meal at Riverside Market or eat your home-cooked food." % GameState.days_without_food
	if GameState.hunger <= 40:
		return "Your hunger is getting low. Pick up food at Riverside Market or cook at home before the next day."
	if GameState.is_in_prison:
		return "Your priority is serving your sentence: %s left. Follow the officers and stay out of fights; the city will still be there." % GameState.prison_time_text()
	if GameState.wanted_level >= 4:
		return "Police pressure is critical. Avoid risky activity and focus on survival. Four- and five-star pursuits are difficult to shake."
	if GameState.wanted_level > 0:
		return "You have a %d-star wanted level. Break line of sight, get away from nearby patrols or reach your safehouse." % GameState.wanted_level
	if GameState.contract_stage == 1:
		return "Your premium contract is active. Follow the GPS objective before the deadline expires."
	if GameState.contract_stage == 2:
		return "Contract objective complete. Open WORK and collect your payment."
	if GameState.owned_properties.is_empty():
		return "Build your first income stream: take a job, save your earnings and browse the property listings."
	if GameState.employer_id == "":
		return "You are self-employed. Apply for a career or accept a premium contract to build steady income."
	return "Keep building your career, relationships and property portfolio. New opportunities appear as your city life develops."

# Long lines would otherwise widen the whole phone.
func _wrap_long_text(node: Node) -> void:
	if (node is Label and node.text.length() > 24) or (node is Button and node.text.length() > 12):
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for child in node.get_children():
		_wrap_long_text(child)

func refresh() -> void:
	# The HUD updates every game minute. Rebuilding then would reset scrolling,
	# drop taps and erase typed messages, so rebuild only when something changed.
	if not is_inside_tree() or not visible or not _fingers.is_empty() or _current_state_hash() == _state_hash:
		return
	_open_page(current_page)

func _current_state_hash() -> int:
	var values: Array = [current_page]
	for property in GameState.get_property_list():
		if not (property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		# Only the home page shows the latest message.
		if property.name == "notice" and current_page != "home":
			continue
		if property.name == "game_minute" or not property.type in [TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_ARRAY, TYPE_DICTIONARY]:
			continue
		values.append(GameState.get(property.name))
	return values.hash()

func _card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(CARD, 15, Color(0.15,0.27,0.33), 1))
	page_root.add_child(panel)
	return panel

func _section(text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", ACCENT)
	page_root.add_child(label)

func _note(text_value: String) -> void:
	var panel := _card()
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", MUTED)
	panel.add_child(label)

func _action(text_value: String, callback: Callable, disabled: bool = false) -> void:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 56)
	button.add_theme_constant_override("h_separation", 8)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.pressed.connect(callback)
	_style_button(button, CARD_ALT, WHITE)
	page_root.add_child(button)

func _app_tile(parent: VBoxContainer, page: String, glyph: String, title: String, description: String, tint: Color) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 68)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = "%s  %s\n     %s" % [glyph, title, description]
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", WHITE)
	button.pressed.connect(_open_page.bind(page))
	_style_button(button, tint, WHITE)
	parent.add_child(button)

func _stat_tile(parent: GridContainer, title: String, value: int, tint: Color) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(90, 58)
	panel.add_theme_stylebox_override("panel", _panel_style(CARD_ALT, 10, tint, 1))
	parent.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 9)
	heading.add_theme_color_override("font_color", MUTED)
	col.add_child(heading)
	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = 100
	progress.value = value
	progress.show_percentage = true
	progress.custom_minimum_size.y = 17
	col.add_child(progress)

func _kicker(parent: Node, text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", MUTED)
	parent.add_child(label)

func _style_button(button: Button, background: Color, foreground: Color) -> void:
	button.add_theme_stylebox_override("normal", _panel_style(background, 11, background.lightened(0.12), 1))
	button.add_theme_stylebox_override("hover", _panel_style(background.lightened(0.12), 11, ACCENT, 1))
	button.add_theme_stylebox_override("pressed", _panel_style(background.darkened(0.15), 11, ACCENT, 1))
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_hover_color", WHITE)
	button.add_theme_color_override("font_pressed_color", WHITE)

func _panel_style(fill: Color, radius: int, border: Color, border_size: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_width_left = border_size
	style.border_width_right = border_size
	style.border_width_top = border_size
	style.border_width_bottom = border_size
	style.border_color = border
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _money(value: Variant) -> String:
	return String.num_int64(int(value))

