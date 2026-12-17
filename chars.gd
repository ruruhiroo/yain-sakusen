extends Control
# 誰が行くかを選ぶ画面。経歴と、その人物ならではの技能を見て決める。

var main
var pick := 0
var list: Array[Button] = []
var name_l: Label
var job_l: Label
var skill_l: Label
var desc_l: Label
var story_l: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.03, 0.028, 0.985)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	cc.add_child(col)
	var head := Label.new()
	head.text = "誰が行く"
	head.add_theme_font_size_override("font_size", 34)
	head.add_theme_color_override("font_color", Color("e6cc9e"))
	head.add_theme_font_override("font", main.title_font())
	var rule := ColorRect.new()
	rule.color = main.RED
	rule.custom_minimum_size = Vector2(0, 3)
	col.add_child(rule)
	col.move_child(rule, 0)
	col.add_child(head)
	var sub := Label.new()
	sub.text = "医師の澪が連れ去られた。助けに行けるのは一人。人によって、できることが違う。"
	sub.add_theme_color_override("font_color", Color(0.7, 0.75, 0.78))
	col.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	col.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	for i in main.CHARS.size():
		var c: Dictionary = main.CHARS[i]
		var b := Button.new()
		b.text = "%s\n%s" % [c["name"], c["job"]]
		b.custom_minimum_size = Vector2(300, 66)
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.pressed.connect(show_char.bind(i))
		left.add_child(b)
		list.append(b)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(700, 0)
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	name_l = Label.new()
	name_l.add_theme_font_size_override("font_size", 36)
	right.add_child(name_l)
	job_l = Label.new()
	job_l.add_theme_color_override("font_color", Color(0.7, 0.75, 0.78))
	right.add_child(job_l)
	skill_l = Label.new()
	skill_l.add_theme_font_size_override("font_size", 26)
	skill_l.add_theme_color_override("font_color", Color("edbf72"))
	right.add_child(skill_l)
	desc_l = Label.new()
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(desc_l)
	right.add_child(HSeparator.new())
	story_l = Label.new()
	story_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_l.add_theme_color_override("font_color", Color(0.82, 0.84, 0.84))
	story_l.custom_minimum_size.y = 190
	right.add_child(story_l)
	var go := Button.new()
	go.text = "この人物で行く　→"
	go.custom_minimum_size = Vector2(320, 58)
	go.focus_mode = Control.FOCUS_NONE
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.pressed.connect(confirm)
	right.add_child(go)
	var go2 := Button.new()
	go2.text = "狙撃手として援護する　→"
	go2.tooltip_text = "街の外の岩山から、潜入する仲間を見守る。指示された相手だけを撃つ"
	go2.custom_minimum_size = Vector2(320, 48)
	go2.focus_mode = Control.FOCUS_NONE
	go2.size_flags_horizontal = Control.SIZE_SHRINK_END
	go2.pressed.connect(func():
		main.role = "sniper"
		confirm())
	right.add_child(go2)


func show_char(i: int) -> void:
	pick = i
	var c: Dictionary = main.CHARS[i]
	for j in list.size():
		list[j].set_pressed_no_signal(j == i)
	name_l.text = c["name"]
	job_l.text = c["job"]
	skill_l.text = c["title"]
	desc_l.text = main.char_desc(i)
	story_l.text = "%s\n\n澪との関わり　─　%s" % [c["intro"], c["bond"]]


func open() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show_char(main.who)


func confirm() -> void:
	visible = false
	main.char_chosen(pick)
