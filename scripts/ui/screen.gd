class_name Screen
extends Control
## A page laid over the game. Closes with Esc, B or its own button.

signal done(result: Variant)

var closable := true
var title := ""
var body: VBoxContainer
var card: PanelContainer
var dim := .45
var _in := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	build(); Sfx.play("page")


func build() -> void: pass


func _process(dt: float) -> void:
	_in = minf(_in + dt * 6.0, 1.0)
	if card: card.pivot_offset = card.size * .5; card.scale = Vector2.ONE * (.92 + .08 * (1.0 - pow(1.0 - _in, 3)))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ink.LINE, dim * _in))


## A centred paper card with a red title band. Returns the column to fill.
func make_card(w: float, h: float, t: String, scroll := false) -> VBoxContainer:
	title = t
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(cc)
	card = PanelContainer.new(); card.custom_minimum_size = Vector2(w, h); cc.add_child(card)
	var col := Ink.col(12); card.add_child(col)
	var head := Ink.row(12); col.add_child(head)
	var tl := Ink.label(t.to_upper(), 34, true, Ink.RED); tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(tl)
	if closable: head.add_child(Ink.button("X", close, 20, Ink.PAPER, true))
	body = Ink.col(10); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if scroll:
		var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; col.add_child(sc); var gap := MarginContainer.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gap.add_theme_constant_override("margin_right", 16); gap.add_theme_constant_override("margin_bottom", 6); sc.add_child(gap); gap.add_child(body)
	else: body.size_flags_vertical = Control.SIZE_EXPAND_FILL; col.add_child(body)
	return body


func close(result: Variant = null) -> void:
	if is_queued_for_deletion(): return
	Game.hud.close(self); done.emit(result)


func _unhandled_input(e: InputEvent) -> void:
	if closable and Game.hud.screens.back() == self and (e.is_action_pressed("ui_cancel") or e.is_action_pressed("menu")): get_viewport().set_input_as_handled(); Sfx.play("click"); close()


## Asks something in a speech panel. Resolves to the index of the choice, or -1.
## id names a friend, so the card can show how well you know them.
static func ask(who: String, text: String, options: Array, id := "") -> int:
	var s := Ask.new(); s.who = who; s.friend = id; s.text = text; s.options = options; Game.hud.open(s)
	var r: Variant = await s.done
	return r if r is int else -1


class Ask extends Screen:
	var who := ""
	var text := ""
	var options: Array = []
	var friend := ""
	var _words: Label
	var _said := 0.0

	## Words arrive as they are spoken. The first press shows the rest of them.
	func _process(dt: float) -> void:
		super(dt); if _words and _words.visible_ratio < 1.0: _said += dt * 62.0; _words.visible_characters = int(_said); if _said >= text.length(): _words.visible_ratio = 1.0

	func build() -> void:
		dim = .18 if friend == "" else .06
		var mc := MarginContainer.new(); mc.set_anchors_preset(Control.PRESET_FULL_RECT); mc.add_theme_constant_override("margin_bottom", 44); add_child(mc); mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card = PanelContainer.new(); card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; card.size_flags_vertical = Control.SIZE_SHRINK_END; mc.add_child(card); card.custom_minimum_size.x = 640
		var c := Ink.col(12); card.add_child(c)
		if who != "":
			var top := Ink.row(12); c.add_child(top); top.add_child(Ink.label(who.to_upper(), 26, true, Ink.TEAL))
			if friend != "": var gap := Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(gap); top.add_child(Friends.Hearts.new(Friends.level(friend)))
		_words = Ink.label(text, 21, false, Ink.LINE, 610); _words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING; _words.visible_characters = 0; c.add_child(_words)
		var r: BoxContainer = Ink.row(12) if options.size() < 3 else Ink.col(8); r.alignment = BoxContainer.ALIGNMENT_END; c.add_child(r)
		if options.is_empty(): options = ["Okay"]
		for i in options.size(): r.add_child(Ink.button(options[i], close.bind(i), 19, Ink.SUN if i == 0 else Ink.PAPER))
