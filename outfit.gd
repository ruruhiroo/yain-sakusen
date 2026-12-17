extends Control
# 装具の選択。靴・手袋・服・暗視装置の管・単眼鏡の倍率。どれも得と損がある。

var main
var mode := "outfit"          # "outfit"＝装具、"sniper"＝狙撃銃の組み方


func _d() -> Array:
	return main.SNIPER if mode == "sniper" else main.OUTFIT


func _p() -> Array:
	return main.sniper_pick if mode == "sniper" else main.outfit
var btns: Array = []
var descs: Array[Label] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.03, 0.028, 0.97)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 1040
	col.add_theme_constant_override("separation", 12)
	cc.add_child(col)
	var rule := ColorRect.new()
	rule.color = main.RED
	rule.custom_minimum_size = Vector2(0, 3)
	col.add_child(rule)
	var head := Label.new()
	head.text = "狙撃銃" if mode == "sniper" else "装具"
	head.add_theme_font_override("font", main.title_font())
	head.add_theme_font_size_override("font_size", 34)
	head.add_theme_color_override("font_color", Color("e6cc9e"))
	col.add_child(head)
	var sub := Label.new()
	sub.text = "街の外の岩山から久我を援護する銃を組む。どれも得と損がある。" if mode == "sniper" else "身につける物を選ぶ。枠は使わない。どれも得と損がある。"
	sub.add_theme_color_override("font_color", Color(0.75, 0.73, 0.68))
	col.add_child(sub)
	if mode == "sniper":
		var pic := Control.new()
		pic.custom_minimum_size = Vector2(1040, 150)
		pic.draw.connect(_rifle_draw.bind(pic))
		col.add_child(pic)
		rifle_pic = pic
	for i in _d().size():
		var slot: Dictionary = _d()[i]
		var panel := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.075, 0.07)
		sb.border_color = main.RED
		sb.border_width_left = 4
		sb.content_margin_left = 18
		sb.content_margin_right = 14
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		panel.add_theme_stylebox_override("panel", sb)
		col.add_child(panel)
		var v := VBoxContainer.new()
		panel.add_child(v)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var nl := Label.new()
		nl.text = slot["name"]
		nl.custom_minimum_size.x = 190
		nl.add_theme_font_override("font", main.title_font())
		nl.add_theme_font_size_override("font_size", 21)
		row.add_child(nl)
		var set_: Array = []
		for j in slot["opts"].size():
			var b := Button.new()
			b.text = slot["opts"][j]["name"]
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(250, 40)
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(_pick.bind(i, j))
			row.add_child(b)
			set_.append(b)
		btns.append(set_)
		var d := Label.new()
		d.add_theme_color_override("font_color", Color(0.9, 0.8, 0.62))
		v.add_child(d)
		descs.append(d)
	var close := Button.new()
	close.text = "この銃で出発　→" if mode == "sniper" else "決めて戻る　Esc"
	close.custom_minimum_size = Vector2(300, 52)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_)
	col.add_child(close)


func _pick(i: int, j: int) -> void:
	_p()[i] = j
	if rifle_pic:
		rifle_pic.queue_redraw()
	main.sfx("cloth", null, -6.0)
	refresh()


func refresh() -> void:
	for i in btns.size():
		for j in btns[i].size():
			btns[i][j].set_pressed_no_signal(j == int(_p()[i]))
		descs[i].text = _d()[i]["opts"][int(_p()[i])]["desc"]


func open() -> void:
	refresh()
	visible = true


var rifle_pic: Control


# 選んだ部品がそのまま絵に出る
func _rifle_draw(c: Control) -> void:
	var ink := Color(0.9, 0.8, 0.62)
	var dark := Color(0.16, 0.15, 0.14)
	var o := Vector2(40, 86)
	var heavy: bool = int(_p()[0]) == 2
	var supp: bool = int(_p()[0]) == 0
	var bt := 9.0 if heavy else 6.0
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(150, -12), o + Vector2(150, 14), o + Vector2(60, 16), o + Vector2(0, 34)]), dark)     # 銃床
	c.draw_rect(Rect2(o + Vector2(150, -14), Vector2(190, 30)), dark)                # 機関部
	c.draw_rect(Rect2(o + Vector2(340, -4 - bt * 0.5), Vector2(300, bt)), dark)      # 銃身
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(190, 16), o + Vector2(215, 16), o + Vector2(205, 52), o + Vector2(182, 52)]), dark)    # 握り
	if supp:
		c.draw_rect(Rect2(o + Vector2(640, -12), Vector2(120, 16)), dark)
		c.draw_rect(Rect2(o + Vector2(640, -12), Vector2(120, 16)), ink, false, 1.5)
	var mh := 26.0 if int(_p()[2]) == 0 else 48.0
	c.draw_rect(Rect2(o + Vector2(250, 16), Vector2(34, mh)), dark)
	c.draw_rect(Rect2(o + Vector2(250, 16), Vector2(34, mh)), ink, false, 1.5)
	var sx: float = [150.0, 110.0, 190.0][int(_p()[1])]
	c.draw_rect(Rect2(o + Vector2(200, -40), Vector2(sx, 18)), dark)                 # 照準器
	c.draw_rect(Rect2(o + Vector2(200, -40), Vector2(sx, 18)), ink, false, 1.5)
	c.draw_rect(Rect2(o + Vector2(200 + sx, -45), Vector2(22, 28)), dark)
	c.draw_rect(Rect2(o + Vector2(230, -22), Vector2(10, 8)), dark)
	c.draw_rect(Rect2(o + Vector2(310, -22), Vector2(10, 8)), dark)
	if int(_p()[3]) == 1:
		c.draw_line(o + Vector2(560, 0), o + Vector2(530, 58), ink, 3.0)
		c.draw_line(o + Vector2(560, 0), o + Vector2(590, 58), ink, 3.0)
	c.draw_polyline(PackedVector2Array([o + Vector2(0, -8), o + Vector2(150, -12), o + Vector2(150, -14), o + Vector2(340, -14), o + Vector2(340, -4 - bt * 0.5), o + Vector2(640, -4 - bt * 0.5)]), ink, 1.5)
	var b: Dictionary = main.sn("barrel")
	c.draw_string(main.mono_font(), Vector2(860, 40), "DMG  %d" % int(b["dmg"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, main.CYAN)
	c.draw_string(main.mono_font(), Vector2(860, 62), "NOISE %d m" % int(b["noise"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, main.CYAN)
	c.draw_string(main.mono_font(), Vector2(860, 84), "SWAY x%.2f" % main.sn_sway(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, main.CYAN)
	c.draw_string(main.mono_font(), Vector2(860, 106), "ZOOM %dx  /  %d RDS" % [int(main.sn("scope")["x"]), int(main.sn("mag")["cap"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, main.CYAN)


func close_() -> void:
	visible = false
	if main.test_out == "":
		main.save_settings()
	if mode == "sniper":
		main._gear_confirm()


func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		if mode == "sniper":
			visible = false
			main.close_custom()
		else:
			close_()
		get_viewport().set_input_as_handled()
