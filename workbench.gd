extends ColorRect

const GOLD := Color("edbf72")
const SOFT := Color("a6b4be")
const WHITE := Color("eef2f0")
const PANEL := Color("131e28")
const EDGE := Color("354753")
const PRODUCT := ["拳銃", "小銃"]
const FINISH := ["黒染め", "砂岩", "青墨"]
const SWATCH := [Color("404952"), Color("c5a274"), Color("54738a")]
var game
var theme_font: SystemFont
var viewer: SubViewportContainer
var studio: SubViewport
var turntable: Node3D
var model: Node3D
var lens: Camera3D
var spin := Vector2(-1.33, -0.13)
var drag := false
var zoom := 1.0
var selected := 0
var title: Label
var status: Label
var slots: Label
var note: Label
var attach_button: Button
var product_buttons: Array[Button] = []
var colors: Array[Button] = []
var measures: Array[ColorRect] = []
var minus := {}
var plus := {}
var counts := {}
var hot: Button
var selected_part: Node3D
var base_transform: Transform3D
var transition: Tween
var moving := false
var previews := {}
var orbit_pad := Control.new()
var press_at := Vector2.ZERO
var pin := Vector2.ZERO
var home_button: Button

func skin(bg: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(5)
	return style

func place(item: Control, x: float, y: float, w: float, h: float, parent: Control = self) -> void:
	parent.add_child(item)
	item.position = Vector2(x,y)
	item.size = Vector2(w,h)

func panel(x: float,y: float,w: float,h: float,bg: Color,edge: Color) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",skin(bg,edge))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(p,x,y,w,h)

func label(text_: String,x: float,y: float,w: float,h: float,px: int,tint: Color=WHITE) -> Label:
	var l := Label.new()
	l.text = text_
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(l,x,y,w,h)
	return l

func style_button(b: Button, is_on: bool) -> void:
	b.add_theme_stylebox_override("normal",skin(Color("2b2a26") if is_on else Color("192630"),GOLD if is_on else EDGE))
	b.add_theme_stylebox_override("hover",skin(Color("32414d"),GOLD))
	b.add_theme_stylebox_override("pressed",skin(Color("473823"),GOLD))
	b.add_theme_stylebox_override("disabled",skin(Color("121c24"),Color("253440")))
	b.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,GOLD,2))
	b.add_theme_color_override("font_color",GOLD if is_on else WHITE)
	b.add_theme_color_override("font_disabled_color",Color("55636c"))

func button(t: String,x: float,y: float,w: float,h: float,callback: Callable,px:=18) -> Button:
	var b := Button.new()
	b.text = t
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",px)
	style_button(b,false)
	b.pressed.connect(callback)
	place(b,x,y,w,h)
	return b

func setup(owner_game) -> void:
	game = owner_game
	color = Color("0a121a")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	label("CUSTOM",51,24,236,61,43,GOLD)
	label("装備支度室",258,36,250,42,23)
	label("東京　｜　東雲埠頭　　02時17分",945,36,445,42,18,SOFT).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	home_button=button("戻る  Esc",1411,32,135,50,game.close_custom)
	panel(50,106,956,622,PANEL,EDGE)
	panel(1027,106,520,622,PANEL,EDGE)
	for i in 2:
		product_buttons.append(button(PRODUCT[i],76+144*i,130,135,49,select.bind(i)))
	status=label("",385,130,589,49,18,SOFT)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	make_studio()
	place(orbit_pad,viewer.position.x,viewer.position.y,viewer.size.x,viewer.size.y)
	orbit_pad.mouse_default_cursor_shape=Control.CURSOR_DRAG
	orbit_pad.gui_input.connect(orbit)
	title=label("",86,201,750,46,29)
	hot=button("",0,0,180,39,toggle,16)
	button("視点を戻す",822,532,155,42,reset,16)
	label("ドラッグで回転　・　ホイールで拡大　・　部品をクリックで付け替え",81,532,595,42,16,SOFT)
	attach_button=button("",76,614,289,70,toggle,17)
	label("仕上げ",404,621,85,53,18,SOFT)
	for i in 3:
		var b:=button(FINISH[i],489+i*161,614,150,70,finish.bind(i),18)
		colors.append(b)
		var dot:=ColorRect.new()
		dot.color=SWATCH[i]
		dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(dot,10,29,12,12,b)
	label("携行品",1053,120,213,55,26)
	slots=label("",1267,120,253,55,21,GOLD)
	slots.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in game.CAP:
		var tick:=ColorRect.new()
		place(tick,1055+33*i,183,29,6)
		measures.append(tick)
	for i in game.GEAR.size():
		var g: Dictionary=game.GEAR[i]
		var id: String=g.id
		var y:int=197+i*52
		label(g.name,1054,y,194,34,20)
		label("%d 枠   /   %s"%[g.cost,["拳銃用","手当て","煙幕","陽動","暗視","観測","制圧","拡張型","防護装備","予備弾倉つき"][i]],1055,y+27,260,24,14,SOFT)
		minus[id]=button("−",1351,y+4,46,46,adjust.bind(id,-1),23)
		counts[id]=label("",1404,y+3,60,46,22)
		counts[id].horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		plus[id]=button("＋",1470,y+4,46,46,adjust.bind(id,1),21)
		plus[id].tooltip_text=g.desc
		minus[id].tooltip_text=g.desc
	button("装具を選ぶ　靴・手袋・服 ほか",690,757,310,75,game.open_outfit,18)
	note=label("",54,750,620,81,20,SOFT)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var go:=button("装備を確定して出発　→",1027,757,520,75,game._gear_confirm,23)
	go.add_theme_stylebox_override("normal",skin(GOLD,GOLD))
	go.add_theme_color_override("font_color",Color("111820"))
	select(0)
	studio.render_target_update_mode=SubViewport.UPDATE_DISABLED

func make_studio() -> void:
	viewer=SubViewportContainer.new()
	viewer.stretch=true
	place(viewer,65,193,926,395)
	viewer.mouse_default_cursor_shape=Control.CURSOR_DRAG
	viewer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	studio=SubViewport.new()
	studio.own_world_3d=true
	studio.msaa_3d=Viewport.MSAA_4X
	studio.size=Vector2i(926,395)
	viewer.add_child(studio)
	lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.position=Vector3(0,0,2.2)
	lens.current=true
	studio.add_child(lens)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("202f3b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("bbd0ec")
	env.ambient_light_energy=.57
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	lens.environment=env
	for v in [[Vector3(-.8,1.3,1.15),Color("fff0d0"),2.3],[Vector3(.7,.9,-1.1),Color("badbff"),4.3],[Vector3(.8,-.32,1),Color("a3c8ec"),1.3]]:
		var lamp:=DirectionalLight3D.new()
		lamp.light_color=v[1]
		lamp.light_energy=v[2]
		studio.add_child(lamp)
		lamp.look_at_from_position(v[0],Vector3.ZERO)
	turntable=Node3D.new()
	studio.add_child(turntable)

func select(i:int) -> void:
	if transition: transition.kill()
	moving=false
	selected=i
	if model:
		selected_part.transform=base_transform
		model.hide()
	if not previews.has(i):
		previews[i]=game.weapon_scene(i)
		turntable.add_child(previews[i])
	model=previews[i]
	model.show()
	model.position=Vector3(0,.017,.121) if selected==0 else Vector3(0,.043,.048)
	selected_part=model.find_child("Suppressor" if selected==0 else "Stock",true,false)
	base_transform=selected_part.transform
	game.apply_appearance(model,selected)
	for j in 2: style_button(product_buttons[j],j==selected)
	reset()
	refresh()

func reset() -> void:
	drag=false
	spin=Vector2(-1.30,-.15)
	zoom=1.0
	pose()

func pose() -> void:
	turntable.basis=Basis(Vector3.RIGHT,spin.y)*Basis(Vector3.UP,spin.x)
	lens.size=(.234 if selected==0 else .50)/zoom
	if selected_part and hot:
		var offset:=Vector3(0,0,-.098) if selected==0 else Vector3(0,0,.268)
		pin=lens.unproject_position(selected_part.to_global(offset))
		hot.position=viewer.position+Vector2(clampf(pin.x-90,12,viewer.size.x-192),clampf(pin.y+67,66,viewer.size.y-99))

func orbit(e:InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				press_at=e.position
			elif drag and e.position.distance_to(press_at)<5 and Rect2(pin-Vector2(75,36),Vector2(150,72)).has_point(e.position):
				toggle()
			drag=e.pressed
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom*(1.12 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12),.62,2.6)
			pose()
	elif e is InputEventMouseMotion and drag and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		spin.x+=e.relative.x*.009
		spin.y=clampf(spin.y+e.relative.y*.009,-1.4,1.4)
		pose()

func toggle() -> void:
	if moving:return
	moving=true
	# 次の部品へ付け替える（なし→各部品→なし）
	game.set_mod(selected,(game.mods[selected]+1)%game.MODS[selected].size())
	game.apply_appearance(model,selected)
	var shift:=Vector3(0,0,-.06 if selected==0 else .14)
	selected_part.position=base_transform.origin+shift
	transition=create_tween()
	transition.tween_property(selected_part,"position",base_transform.origin,.21).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	transition.tween_callback(end_slide)
	game.sfx("click",null,-9)
	refresh()

func end_slide() -> void:
	selected_part.position=base_transform.origin
	selected_part.visible=game.attached[selected]
	moving=false
	pose()

func finish(i:int) -> void:
	game.finishes[selected]=i
	game.apply_appearance(model,selected)
	refresh()

func adjust(id:String,d:int) -> void:
	if game._gear_add(id,d):
		game.sfx("click",null,-12)
		if id=="rifle" and d>0: select(1)
	else:
		note.text="携行枠が足りません。他の携行品を減らしてください。"
		note.add_theme_color_override("font_color",GOLD)

func open() -> void:
	visible=true
	studio.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	select(selected)
	pose()

func close() -> void:
	visible=false
	drag=false
	studio.render_target_update_mode=SubViewport.UPDATE_DISABLED

func refresh() -> void:
	var used:int=game._gear_used()
	slots.text="%d  /  %d 枠" % [used,game.CAP]
	for i in measures.size():measures[i].color=GOLD if i<used else EDGE
	for g in game.GEAR:
		counts[g.id].text=str(game.load_n[g.id])
		minus[g.id].disabled=game.load_n[g.id]==0
		plus[g.id].disabled=game.load_n[g.id]>=g.max
	var part: String="サプレッサー" if selected==0 else "ストック"
	var on:bool=game.attached[selected]
	title.text="拳銃" if selected==0 else "小銃"
	status.text="常時携行" if selected==0 else ("携行中" if game.load_n.rifle else "プレビュー中　・　携行には小銃を追加")
	var md: Dictionary=game.MODS[selected][game.mods[selected]]
	var slot_name: String="銃口" if selected==0 else "ストック"
	hot.text="⟳  "+String(md.name)
	attach_button.text=slot_name+"："+String(md.name)+"\n押して付け替え"
	note.add_theme_color_override("font_color",SOFT)
	note.text=String(md.name)+"　─　"+String(md.desc)+"\n部品と仕上げは出発時の銃に反映されます。"
	if selected==1 and game.load_n.rifle==0:
		var needed:int=5-(game.CAP-used)
		note.text="小銃の追加にはあと%d枠。携行品を減らすと追加できます。"%needed if needed>0 else "右の携行品で小銃を追加できます。必要な空きは5枠です。"
	style_button(attach_button,on)
	part=part
	for i in 3: style_button(colors[i],i==game.finishes[selected])
