class_name CholeraForecastPanel
extends VBoxContainer

# The cholera forecast section of the stats panel (issue #367, D-184, D-207, D-208). It reads
# snapshot()["cholera_forecast"] and sends InvestForecastCommand. It never computes a date, an error or a cost: it
# only rounds the minutes of the window outward and turns a ratio into a percentage for the label.
# Off (no events) the snapshot holds {} and the section is hidden, so it takes no room.

const PERCENT: float = 100.0


var session: GameSession
var _title: Label
var _reports: Label
var _source: Label
var _window: Label
var _invest: Button
var _snapshot: Dictionary = {}


func _init() -> void:
	name = "CholeraForecastPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visible = false
	_apply_type_size()
	_build()
	# After the children exist: setting this notifies translation changed, and a handler that
	# runs before the children exist would assign text on null.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func setup(game_session: GameSession) -> void:
	session = game_session


# Refresh from a snapshot. A bought level shows on the next tick, when the command has run.
func show_forecast(snapshot: Dictionary) -> void:
	_snapshot = snapshot
	var forecast: Dictionary = snapshot.get("cholera_forecast", {})
	visible = not forecast.is_empty()
	if forecast.is_empty():
		return
	_apply_static_texts()
	var report: Dictionary = forecast.get("report", {})
	var has_report: bool = not report.is_empty()
	# Only a real report is shown, and its source is named with it, apart from the game's own forecast below.
	_reports.visible = has_report
	_source.visible = has_report
	if has_report:
		_reports.text = Strings.text(Strings.FORECAST_REPORT) % [str(report["date"]), str(report["cholera"]),
				str(report["diarrhoea"])]
	var window: Dictionary = forecast.get("forecast", {})
	var open: bool = not window.is_empty()
	_window.visible = open
	if open:
		_window.text = _window_text(window)
	var buyable: bool = open and int(forecast["level"]) < int(forecast["max_level"])
	_invest.visible = buyable
	if not buyable:
		_release_focus()
		return
	var cost: int = int(forecast["cost_pence"])
	var defeated: bool = not snapshot.get("defeat", {}).get("causes", []).is_empty()
	_invest.text = Strings.text(Strings.FORECAST_INVEST) % Strings.money(cost)
	_invest.disabled = defeated or int(snapshot["economy"]["money"]) < cost
	if _invest.disabled:
		_release_focus()


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or _invest == null:
		return
	# A locale change does not publish a snapshot. The texts still have to follow the language.
	if _snapshot.is_empty():
		_apply_static_texts()
		return
	show_forecast(_snapshot)


func _apply_type_size() -> void:
	var look: StatsPresentation = StatsPresentation.new()
	look.load_data()
	if not look.errors.is_empty() or not look.layout.has("font_size"):
		return
	var type_size: Theme = Theme.new()
	type_size.default_font_size = int(look.layout["font_size"])
	theme = type_size


func _build() -> void:
	_title = _label("Title")
	_reports = _label("Reports")
	_source = _label("Source")
	_window = _label("Window")
	_invest = Button.new()
	_invest.name = "Invest"
	_invest.focus_mode = Control.FOCUS_NONE
	_invest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_invest.pressed.connect(_on_invest)
	add_child(_invest)
	_apply_static_texts()


func _apply_static_texts() -> void:
	_title.text = Strings.text(Strings.FORECAST_TITLE)
	_source.text = Strings.text(Strings.FORECAST_SOURCE)


# The button is focusable through StatsPanel.enter_focus (it is a BaseButton under the panel). If it goes away or
# turns off while it holds the focus, the focus is released so the StatsPanel takes it back to its first control.
func _release_focus() -> void:
	if _invest.has_focus():
		_invest.release_focus()


# Rounded outward so the player never reads a narrower window than the simulation's. The error is a share of the time
# left until the outbreak, not of the minute shown.
func _window_text(window: Dictionary) -> String:
	var earliest: int = floori(float(window["earliest_min"]))
	var latest: int = ceili(float(window["latest_min"]))
	return Strings.text(Strings.FORECAST_WINDOW) % [earliest, latest, roundi(float(window["error"]) * PERCENT)]


func _on_invest() -> void:
	if _invest.disabled or session == null:
		return
	session.submit_command(InvestForecastCommand.new())


func _label(node_name: String) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(label)
	return label
