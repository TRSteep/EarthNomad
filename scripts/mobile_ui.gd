extends Control
## Phone UI: the world remains uncovered until a bottom sheet is requested.
var app
var header: PanelContainer
var dock: PanelContainer
var sheet: PanelContainer
var sheet_title: Label
var hint: Label
var status: Label
var pages: Dictionary = {}
var tabs: Dictionary = {}
var active_page = ""
var refresh_clock = 0.0
var last_back_ms = 0

func _init(owner_node):
	app = owner_node

func panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color("091923f2")
	style.border_color = Color("295368")
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func label(text: String, font_size: int = 15) -> Label:
	var result = Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size",font_size)
	result.add_theme_color_override("font_color",Color("b9d1dc"))
	return result

func button(text: String, action: Callable) -> Button:
	var result = Button.new()
	result.text = text
	result.custom_minimum_size.y = 52
	result.focus_mode = Control.FOCUS_NONE
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	result.pressed.connect(action)
	return result

func move_widget(widget: Control, parent: Control):
	widget.reparent(parent)
	widget.mouse_filter = Control.MOUSE_FILTER_PASS
	widget.custom_minimum_size.y = 48
	widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	widget.add_theme_font_size_override("font_size",16)

func make_page(key: String) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages[key] = scroll
	scroll.visible = false
	var content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	scroll.add_child(content)
	return content

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mobile_theme = app.size_panel.theme
	if mobile_theme==null:
		mobile_theme = app.size_panel.get_parent_control().theme
	theme = mobile_theme
	var normal = panel_style()
	normal.set_corner_radius_all(10)
	normal.bg_color = Color("142c39")
	var pressed = normal.duplicate()
	pressed.bg_color = Color("216376")
	var local_theme = theme.duplicate() if theme else Theme.new()
	local_theme.default_font_size = 16
	local_theme.set_font_size("font_size","PopupMenu",18)
	local_theme.set_constant("v_separation","PopupMenu",28)
	for kind in ["Button","OptionButton"]:
		local_theme.set_stylebox("normal",kind,normal)
		local_theme.set_stylebox("pressed",kind,pressed)
		local_theme.set_stylebox("hover",kind,pressed)
	theme = local_theme
	header = PanelContainer.new()
	header.add_theme_stylebox_override("panel",panel_style())
	add_child(header)
	var header_box = VBoxContainer.new()
	header.add_child(header_box)
	var title_row = HBoxContainer.new()
	header_box.add_child(title_row)
	move_widget(app.title_label,title_row)
	app.title_label.custom_minimum_size.y = 0
	app.title_label.clip_text = true
	app.title_label.add_theme_font_size_override("font_size",21)
	move_widget(app.pause_button,title_row)
	app.pause_button.size_flags_horizontal = 0
	app.pause_button.add_theme_font_size_override("font_size",14)
	status = label("Солнечная система",12)
	header_box.add_child(status)
	dock = PanelContainer.new()
	dock.add_theme_stylebox_override("panel",panel_style())
	add_child(dock)
	var dock_box = VBoxContainer.new()
	dock_box.add_theme_constant_override("separation",6)
	dock.add_child(dock_box)
	move_widget(app.clock_label,dock_box)
	app.clock_label.custom_minimum_size.y = 0
	app.clock_label.add_theme_font_size_override("font_size",14)
	hint = label("Проведите — поворот · Два пальца — масштаб",11)
	hint.clip_text = true
	dock_box.add_child(hint)
	var nav = HBoxContainer.new()
	nav.add_theme_constant_override("separation",4)
	dock_box.add_child(nav)
	for entry in [["objects","Объекты"],["views","Вид"],["sizes","Размеры"],["time","Время"],["info","Инфо"]]:
		var tab = button(entry[1],toggle_sheet.bind(entry[0]))
		tab.add_theme_font_size_override("font_size",12)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		var selected_style = pressed.duplicate()
		selected_style.content_margin_left = 3
		selected_style.content_margin_right = 3
		tab.add_theme_stylebox_override("pressed",selected_style)
		tab.add_theme_stylebox_override("hover",selected_style)
		nav.add_child(tab)
		tabs[entry[0]] = tab
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel",panel_style())
	add_child(sheet)
	var sheet_box = VBoxContainer.new()
	sheet_box.add_theme_constant_override("separation",10)
	sheet.add_child(sheet_box)
	var caption = HBoxContainer.new()
	sheet_box.add_child(caption)
	sheet_title = label("",19)
	sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_child(sheet_title)
	var close = button("Готово",close_sheet)
	close.custom_minimum_size.y = 48
	caption.add_child(close)
	var objects = make_page("objects")
	for i in range(9):
		var item = button("%02d   %s" % [i+1,app.NAMES[i]],choose_planet.bind(i))
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.add_theme_color_override("font_color",app.COLORS[i])
		objects.add_child(item)
	objects.add_child(label("Спутники выбранной планеты",14))
	move_widget(app.moon_picker,objects)
	app.moon_picker.item_selected.connect(func(_index): close_sheet())
	move_widget(app.satellite_system_button,objects)
	app.satellite_system_button.pressed.connect(close_sheet)
	var views = make_page("views")
	for key in app.view_buttons:
		var item = app.view_buttons[key]
		move_widget(item,views)
		item.pressed.connect(close_sheet)
	views.add_child(button("Полный галактический оборот",open_galactic_overview))
	for widget in [app.labels_toggle,app.moons_toggle]:
		move_widget(widget,views)
	for key in app.moon_path_buttons:
		move_widget(app.moon_path_buttons[key],views)
	views.add_child(button("Центрировать выбранный объект",app._mobile_refocus))
	var sizes = make_page("sizes")
	var presets = HBoxContainer.new()
	sizes.add_child(presets)
	move_widget(app.physical_mode_button,presets)
	move_widget(app.visual_mode_button,presets)
	for entry in [["Солнце · ×1–50",app.sun_scale_slider,app.sun_scale_input],["Планеты · ×1–500",app.planet_scale_slider,app.planet_scale_input],["Спутники · ×1–500",app.moon_scale_slider,app.moon_scale_input]]:
		var row = HBoxContainer.new()
		sizes.add_child(row)
		var title = label(entry[0],14)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		move_widget(entry[2],row)
		entry[2].size_flags_horizontal = 0
		entry[2].get_line_edit().virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
		move_widget(entry[1],sizes)
		entry[1].custom_minimum_size.y = 48
	var compression = HBoxContainer.new()
	sizes.add_child(compression)
	var compression_title = label("Сжатие расстояний · ÷1–500",14)
	compression_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compression.add_child(compression_title)
	move_widget(app.compression_label,compression)
	app.compression_label.custom_minimum_size = Vector2(60,0)
	app.compression_label.size_flags_horizontal = 0
	move_widget(app.compression_slider,sizes)
	var time = make_page("time")
	time.add_child(label("Скорость времени",15))
	move_widget(app.speed_select,time)
	move_widget(app.galactic_speed_select,time)
	move_widget(app.reset_time_button,time)
	var explanation = label("В галактическом обзоре используется\nотдельное время полного оборота.",13)
	time.add_child(explanation)
	var info = make_page("info")
	move_widget(app.detail_label,info)
	app.detail_label.custom_minimum_size.y = 0
	info.add_child(label("Управление\nОдин палец — поворот камеры\nДва пальца — приближение\nДвойное касание — центрирование\nНазад — закрыть панель",14))
	info.add_child(label("EarthNomad v%s\nТекстуры: Solar System Scope · CC BY 4.0\nДанные: JPL / NASA · Приближённая модель" % ProjectSettings.get_setting("application/config/version"),11))
	for key in pages:
		sheet_box.add_child(pages[key])
	sheet.visible = false
	resized.connect(layout)
	layout.call_deferred()

func layout():
	if not is_instance_valid(dock):
		return
	var top = 12.0
	var bottom = 12.0
	var left = 12.0
	var right = 12.0
	var landscape = size.x>size.y
	status.visible = not landscape
	hint.visible = not landscape
	if OS.has_feature("mobile"):
		var safe = DisplayServer.get_display_safe_area()
		var screen = DisplayServer.screen_get_size()
		if screen.y>0 and safe.size.y>0:
			top = maxf(top,float(safe.position.y)*size.y/screen.y+6.0)
			bottom = maxf(bottom,float(screen.y-safe.end.y)*size.y/screen.y+6.0)
			left = maxf(left,float(safe.position.x)*size.x/screen.x+6.0)
			right = maxf(right,float(screen.x-safe.end.x)*size.x/screen.x+6.0)
	header.position = Vector2(left,top)
	header.size = Vector2(maxf(280,size.x-left-right),header.get_combined_minimum_size().y)
	dock.size = Vector2(maxf(280,size.x-left-right),dock.get_combined_minimum_size().y)
	dock.position = Vector2(left,size.y-bottom-dock.size.y)
	var sheet_width = minf(420,size.x-left-right) if landscape else size.x-left-right
	var max_height = dock.position.y-(header.position.y+header.size.y)-16
	var sheet_height = minf(430,maxf(160,max_height))
	sheet.position = Vector2(left,dock.position.y-sheet_height-8)
	sheet.size = Vector2(sheet_width,sheet_height)
	app._update_mobile_fit(size)

func choose_planet(index: int):
	app._select(index)
	close_sheet()

func covers(point: Vector2) -> bool:
	if not app.ui.visible:
		return false
	for panel in [header,dock,sheet]:
		if panel.visible and panel.get_global_rect().has_point(point):
			return true
	return false

func open_galactic_overview():
	app._activate_view("galaxy")
	app._set_galactic_map(true)
	close_sheet()

func toggle_sheet(key: String):
	if active_page==key:
		close_sheet()
		return
	active_page = key
	app.touch_camera.clear()
	sheet_title.text = tabs[key].text
	for page in pages:
		pages[page].visible = page==key
		tabs[page].set_pressed_no_signal(page==key)
	sheet.visible = true
	layout.call_deferred()

func close_sheet():
	var focused = get_viewport().gui_get_focus_owner()
	if focused:
		focused.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	active_page = ""
	sheet.visible = false
	for key in tabs:
		tabs[key].set_pressed_no_signal(false)

func back():
	if not app.ui.visible:
		app.ui.visible = true
	elif sheet.visible:
		close_sheet()
	elif Time.get_ticks_msec()-last_back_ms<2000:
		get_tree().quit()
	else:
		last_back_ms = Time.get_ticks_msec()
		hint.text = "Нажмите «Назад» ещё раз для выхода"

func _process(delta: float):
	refresh_clock += delta
	if refresh_clock<0.15:
		return
	refresh_clock = 0.0
	status.text = "Полный галактический оборот" if app.galactic_map else ("Галактический полёт" if app.galaxy else "Солнечная система")
	if app.selected_moon>=0:
		status.text += " · Спутник"
	if last_back_ms>0 and Time.get_ticks_msec()-last_back_ms>2000:
		hint.text = "Проведите — поворот · Два пальца — масштаб"
		last_back_ms = 0
