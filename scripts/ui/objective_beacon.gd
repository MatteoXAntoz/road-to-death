class_name ObjectiveBeacon
extends Control
## Spatial 3D->2D objective waypoint beacon with Firewatch-amber diamond, distance & edge clamping.

var target_world_pos: Vector3 = Vector3.ZERO
var target_label: String = ""
var has_target: bool = false
var edge_margin: float = 48.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_target(pos: Vector3, label_text: String = "") -> void:
	target_world_pos = pos
	target_label = label_text
	has_target = true
	queue_redraw()


func clear_target() -> void:
	has_target = false
	target_label = ""
	queue_redraw()


func _process(_delta: float) -> void:
	if has_target and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if not has_target:
		return
	if not bool(Settings.get_value("show_markers", true)):
		return

	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var cam: Camera3D = vp.get_camera_3d()
	if cam == null:
		return

	var vp_size: Vector2 = size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return

	var center: Vector2 = vp_size * 0.5
	var to_target: Vector3 = target_world_pos - cam.global_position
	var dist_m: int = maxi(0, int(round(to_target.length())))

	var min_x: float = edge_margin
	var max_x: float = maxf(min_x + 1.0, vp_size.x - edge_margin)
	var min_y: float = edge_margin
	var max_y: float = maxf(min_y + 1.0, vp_size.y - edge_margin - 20.0)

	var is_behind: bool = cam.is_position_behind(target_world_pos)
	var local_pos: Vector3 = cam.global_transform.basis.inverse() * to_target
	var dir_2d: Vector2 = Vector2(local_pos.x, -local_pos.y)
	var draw_pos: Vector2 = center
	var off_screen: bool = is_behind

	if not is_behind:
		var proj: Vector2 = cam.unproject_position(target_world_pos)
		if proj.x >= min_x and proj.x <= max_x and proj.y >= min_y and proj.y <= max_y:
			draw_pos = proj
			off_screen = false
		else:
			off_screen = true
			dir_2d = proj - center

	var dir_n: Vector2 = Vector2(0.0, 1.0)
	if off_screen:
		if dir_2d.length_squared() >= 0.0001:
			dir_n = dir_2d.normalized()
		var half_w: float = maxf(10.0, center.x - edge_margin)
		var half_h: float = maxf(10.0, center.y - edge_margin - 10.0)
		var tx: float = half_w / absf(dir_n.x) if absf(dir_n.x) > 0.0001 else 1e9
		var ty: float = half_h / absf(dir_n.y) if absf(dir_n.y) > 0.0001 else 1e9
		var scale_t: float = minf(tx, ty)
		draw_pos = center + dir_n * scale_t
		draw_pos.x = clampf(draw_pos.x, min_x, max_x)
		draw_pos.y = clampf(draw_pos.y, min_y, max_y)

	var colorblind: bool = bool(Settings.get_value("colorblind_markers", false))
	var primary: Color = Color(0.20, 0.86, 1.0, 0.98) if colorblind else Color(0.95, 0.56, 0.18, 0.96)
	var inner_col: Color = Color(1.0, 0.92, 0.25, 0.98) if colorblind else Color(1.0, 0.86, 0.52, 0.98)
	var outline: Color = Color(0.05, 0.06, 0.08, 0.94)

	# Outer dark backing diamond
	_draw_diamond(draw_pos, 13.0, outline)
	# Crisp Firewatch-amber (or colorblind cyan) diamond
	_draw_diamond(draw_pos, 10.0, primary)
	_draw_diamond_outline(draw_pos, 10.0, inner_col, 1.6)
	# Inner core pip
	_draw_diamond(draw_pos, 4.0, inner_col)

	# Extra high-contrast shape cues for colorblind mode
	if colorblind:
		_draw_diamond_outline(draw_pos, 15.5, inner_col, 1.5)
		draw_line(draw_pos + Vector2(-17.0, 0.0), draw_pos + Vector2(-12.0, 0.0), inner_col, 2.0)
		draw_line(draw_pos + Vector2(12.0, 0.0), draw_pos + Vector2(17.0, 0.0), inner_col, 2.0)

	# Directional arrow when clamped to viewport edge
	if off_screen:
		var tip: Vector2 = draw_pos + dir_n * 21.0
		var perp: Vector2 = Vector2(-dir_n.y, dir_n.x)
		var base_c: Vector2 = draw_pos + dir_n * 14.0
		var arrow_pts := PackedVector2Array([
			tip,
			base_c + perp * 5.0,
			base_c - perp * 5.0,
		])
		draw_colored_polygon(arrow_pts, inner_col)

	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return

	var dist_text: String = "%d m" % dist_m
	var fsize: int = 14
	var dist_sz: Vector2 = font.get_string_size(dist_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var pill_rect := Rect2(
		Vector2(draw_pos.x - dist_sz.x * 0.5 - 6.0, draw_pos.y + 15.0),
		Vector2(dist_sz.x + 12.0, dist_sz.y + 4.0)
	)
	draw_rect(pill_rect, Color(0.05, 0.06, 0.08, 0.78), true)
	var text_origin := Vector2(draw_pos.x - dist_sz.x * 0.5, draw_pos.y + 15.0 + font.get_ascent(fsize) + 1.0)
	draw_string(font, text_origin + Vector2(1.0, 1.0), dist_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, outline)
	draw_string(font, text_origin, dist_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, inner_col)

	if not target_label.is_empty():
		var lfsize: int = 13
		var lbl_sz: Vector2 = font.get_string_size(target_label, HORIZONTAL_ALIGNMENT_LEFT, -1, lfsize)
		var l_rect := Rect2(
			Vector2(draw_pos.x - lbl_sz.x * 0.5 - 6.0, draw_pos.y - 18.0 - lbl_sz.y),
			Vector2(lbl_sz.x + 12.0, lbl_sz.y + 4.0)
		)
		draw_rect(l_rect, Color(0.05, 0.06, 0.08, 0.78), true)
		var lbl_origin := Vector2(draw_pos.x - lbl_sz.x * 0.5, draw_pos.y - 16.0 - lbl_sz.y + font.get_ascent(lfsize))
		draw_string(font, lbl_origin + Vector2(1.0, 1.0), target_label, HORIZONTAL_ALIGNMENT_LEFT, -1, lfsize, outline)
		draw_string(font, lbl_origin, target_label, HORIZONTAL_ALIGNMENT_LEFT, -1, lfsize, Color(0.94, 0.92, 0.88, 0.96))


func _draw_diamond(pos: Vector2, radius: float, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -radius),
		pos + Vector2(radius, 0.0),
		pos + Vector2(0.0, radius),
		pos + Vector2(-radius, 0.0),
	])
	draw_colored_polygon(pts, col)


func _draw_diamond_outline(pos: Vector2, radius: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -radius),
		pos + Vector2(radius, 0.0),
		pos + Vector2(0.0, radius),
		pos + Vector2(-radius, 0.0),
		pos + Vector2(0.0, -radius),
	])
	draw_polyline(pts, col, width, true)
