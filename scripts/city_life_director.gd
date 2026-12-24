extends Node

const SOCIAL_EVENT_POSITION := Vector3(45.0, 0.0, 64.0)
var last_event_day: int = -1
var last_event_hour: int = -1
var event_notice_sent: bool = false
var reward_given_today: bool = false

func _process(_delta: float) -> void:
	var hour := GameState.game_hour
	var day := GameState.world_day
	if day != last_event_day:
		last_event_day = day
		event_notice_sent = false
		reward_given_today = false
	if hour == 18 and not event_notice_sent:
		event_notice_sent = true
		GameState.set_notice("CITY EVENT TONIGHT: Riverside Park is hosting a community gathering. Visit, talk to residents and make new friends.")
	if hour == 19 and not reward_given_today and is_instance_valid(GameState.player):
		var distance := GameState.player.global_position.distance_to(SOCIAL_EVENT_POSITION)
		if distance <= 18.0:
			reward_given_today = true
			GameState.attend_social_event()
	if hour != last_event_hour:
		last_event_hour = hour
		if hour == 22:
			GameState.expire_daily_social_event()

static func work_action_for(job: String) -> String:
	var lower := job.to_lower()
	if lower.contains("nurse") or lower.contains("doctor") or lower.contains("hospital"):
		return "checking patients and updating care notes"
	if lower.contains("account") or lower.contains("bank") or lower.contains("teller"):
		return "serving customers and processing payments"
	if lower.contains("delivery") or lower.contains("courier") or lower.contains("logistics"):
		return "sorting parcels and preparing deliveries"
	if lower.contains("security"):
		return "checking access and monitoring the premises"
	if lower.contains("shop") or lower.contains("market") or lower.contains("barista") or lower.contains("cafe"):
		return "serving customers and restocking supplies"
	if lower.contains("construction"):
		return "working with the site crew"
	return "working through today's tasks"
