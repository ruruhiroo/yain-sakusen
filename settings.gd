extends Control
# 操作設定。Esc で開閉。開いている間はゲームを止める。

const NAMES := [
	["forward", "前へ"], ["back", "後ろへ"], ["left", "左へ"], ["right", "右へ"],
	["sprint", "走る"], ["crouch", "しゃがむ"], ["jump", "跳ぶ"], ["interact", "調べる・拾う"],
	["reload", "弾倉交換"], ["stone", "石を投げる"], ["smoke", "煙幕"], ["heal", "手当て"],
	["weapon1", "拳銃に持ち替え"], ["weapon2", "小銃に持ち替え"], ["unarmed", "素手に切り替え"], ["order", "技官に指令"],
	["radio", "無線"], ["map", "地図（測量士のみ）"],
	["nvg", "暗視装置"], ["scope", "測距単眼鏡"], ["flash", "閃光弾"],
]
const SLIDERS := [
	["sens", "視点の速さ", 0.3, 3.0, 0.05],
	["fov", "視野の広さ", 60.0, 100.0, 1.0],
	["volume", "音量", 0.0, 1.0, 0.05],
	["bob", "歩きの揺れ", 0.0, 1.5, 0.05],
]
var main
var buttons := {}
var sliders := {}
var values := {}
var invert: CheckBox
var hud_box: CheckBox
var diff_btns: Array[Button] = []
var diff_note: Label
var hint: Label
var capturing := ""
var prev_mouse := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.92)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(900, 0)
	box.add_theme_constant_override("separation", 9)
	cc.add_child(box)
	var title := Label.new()
	title.text = "操作設定"
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	var drow := HBoxContainer.new()
	box.add_child(drow)
	var dl := Label.new()
	dl.text = "難易度"
	dl.custom_minimum_size.x = 190
	drow.add_child(dl)
	for i in main.DIFF.size():
		var db := Button.new()
		db.text = main.DIFF[i]["name"]
		db.toggle_mode = true
		db.custom_minimum_size = Vector2(120, 36)
		db.focus_mode = Control.FOCUS_NONE
		db.pressed.connect(_diff.bind(i))
		drow.add_child(db)
		diff_btns.append(db)
	diff_note = Label.new()
	diff_note.add_theme_color_override("font_color", Color(0.75, 0.78, 0.8))
	box.add_child(diff_note)
	for s in SLIDERS:
		var row := HBoxContainer.new()
		box.add_child(row)
		var l := Label.new()
		l.text = s[1]
		l.custom_minimum_size.x = 190
		row.add_child(l)
		var sl := HSlider.new()
		sl.min_value = s[2]
		sl.max_value = s[3]
		sl.step = s[4]
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.focus_mode = Control.FOCUS_NONE
		row.add_child(sl)
		var v := Label.new()
		v.custom_minimum_size.x = 80
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(v)
		sliders[s[0]] = sl
		values[s[0]] = v
		sl.value_changed.connect(_slide.bind(s[0]))
	invert = CheckBox.new()
	invert.text = "上下の視点を反転する"
	invert.focus_mode = Control.FOCUS_NONE
	invert.toggled.connect(func(on: bool) -> void: main.opt["invert"] = on)
	box.add_child(invert)
	hud_box = CheckBox.new()
	hud_box.text = "方位・残弾・体力などを画面に出す"
	hud_box.focus_mode = Control.FOCUS_NONE
	hud_box.toggled.connect(func(on: bool) -> void: main.opt["hud"] = on)
	box.add_child(hud_box)
	var sep := HSeparator.new()
	box.add_child(sep)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for n in NAMES:
		var l := Label.new()
		l.text = n[1]
		l.custom_minimum_size.x = 190
		grid.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(230, 36)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_capture.bind(n[0]))
		grid.add_child(b)
		buttons[n[0]] = b
	hint = Label.new()
	hint.add_theme_color_override("font_color", Color(0.75, 0.78, 0.8))
	box.add_child(hint)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	box.add_child(foot)
	var reset := Button.new()
	reset.text = "初期設定に戻す"
	reset.custom_minimum_size = Vector2(220, 44)
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(_reset)
	foot.add_child(reset)
	var done := Button.new()
	done.text = "閉じる　Esc"
	done.custom_minimum_size = Vector2(220, 44)
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close)
	foot.add_child(done)


func _slide(v: float, id: String) -> void:
	main.opt[id] = v
	values[id].text = ("%d" % int(v)) if id == "fov" else ("%d%%" % int(round(v * 100.0)))
	main.apply_settings()


func _diff(i: int) -> void:
	main.opt["diff"] = i
	refresh()


func refresh() -> void:
	for i in diff_btns.size():
		diff_btns[i].set_pressed_no_signal(i == int(main.opt["diff"]))
	diff_note.text = main.DIFF[int(main.opt["diff"])]["desc"]
	for id in sliders:
		sliders[id].set_value_no_signal(float(main.opt[id]))
		values[id].text = ("%d" % int(main.opt[id])) if id == "fov" else ("%d%%" % int(round(float(main.opt[id]) * 100.0)))
	invert.set_pressed_no_signal(bool(main.opt["invert"]))
	hud_box.set_pressed_no_signal(bool(main.opt["hud"]))
	for id in buttons:
		buttons[id].text = "キーを押す…" if id == capturing else main.kn(id)
	hint.text = "変えたい操作を押してから、新しいキーを押す。（Esc で取り消し）" if capturing != "" \
			else "撃つ＝左クリック、構える＝右クリック、選択肢＝1〜4 は固定。"


func _capture(id: String) -> void:
	capturing = id
	refresh()


func assign(id: String, kc: int) -> void:
	# 他の操作と重なったら入れ替える
	for other in main.keys:
		if other != id and int(main.keys[other]) == kc:
			main.keys[other] = main.keys[id]
	main.keys[id] = kc


func _reset() -> void:
	main.keys = main.KEY_DEFAULT.duplicate()
	main.opt = main.OPT_DEFAULT.duplicate()
	capturing = ""
	main.apply_settings()
	refresh()


func open() -> void:
	if visible:
		return
	prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	capturing = ""
	visible = true
	refresh()
	get_tree().paused = true


func close() -> void:
	if not visible:
		return
	visible = false
	capturing = ""
	get_tree().paused = false
	Input.mouse_mode = prev_mouse
	main.apply_settings()
	main.save_settings()


func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	get_viewport().set_input_as_handled()
	var kc: int = e.physical_keycode
	if capturing != "":
		if kc != KEY_ESCAPE:
			assign(capturing, kc)
		capturing = ""
		refresh()
	elif kc == KEY_ESCAPE:
		close()
