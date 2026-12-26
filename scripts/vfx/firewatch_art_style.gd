@tool
class_name FirewatchArtStyleController
extends Node3D
## Applies authentic Firewatch painterly shaders across all exterior terrain, mountain rings,
## forests, cliffs, viaduct bridge, and city buildings both in the Godot Editor and at runtime.

const SHADER_STYLIZED_PATH: String = "res://assets/vfx/firewatch_stylized.gdshader"
const MAT_TERRAIN_PATH: String = "res://assets/materials/mat_fw_terrain.tres"
const MAT_MOUNTAIN_PATH: String = "res://assets/materials/mat_fw_mountain.tres"

var _stylized_shader: Shader = null
var _terrain_mat: Material = null
var _mountain_mat: Material = null
var _mat_cache: Dictionary = {}


func _ready() -> void:
	_stylized_shader = load(SHADER_STYLIZED_PATH) as Shader
	_terrain_mat = load(MAT_TERRAIN_PATH) as Material
	_mountain_mat = load(MAT_MOUNTAIN_PATH) as Material
	call_deferred("apply_firewatch_pass")


func apply_firewatch_pass() -> void:
	if _stylized_shader == null:
		return
	_mat_cache.clear()
	_process_subtree(self, "")


func _process_subtree(node: Node, context_tag: String) -> void:
	var tag: String = context_tag
	var nlow: String = node.name.to_lower()
	if nlow.contains("gorgeterrain") or nlow.contains("approachterrain") or nlow.contains("cityterrain"):
		tag = "terrain"
	elif nlow.contains("mountainring"):
		tag = "mountain"
	elif nlow.contains("gorgeriver") or nlow.contains("godray") or nlow.contains("explosion") or nlow.contains("rain"):
		return
	elif nlow.contains("birch") or nlow.contains("pine") or nlow.contains("canopy") or nlow.contains("decid") or nlow.contains("meadow") or nlow.contains("fir") or nlow.contains("fern") or nlow.contains("bush") or nlow.contains("menuforest"):
		tag = "foliage"
	elif nlow.contains("cliff") or nlow.contains("boulder") or nlow.contains("rock"):
		tag = "cliff"

	if node is MeshInstance3D:
		_stylize_mesh(node as MeshInstance3D, tag)

	for child: Node in node.get_children():
		_process_subtree(child, tag)


func _stylize_mesh(mi: MeshInstance3D, tag: String) -> void:
	if mi.mesh == null:
		return
	var surf_count: int = mi.mesh.get_surface_count()
	for s: int in range(surf_count):
		if tag == "terrain" and _terrain_mat != null:
			mi.set_surface_override_material(s, _terrain_mat)
			continue
		if tag == "mountain" and _mountain_mat != null:
			mi.set_surface_override_material(s, _mountain_mat)
			continue

		var src: Material = mi.get_active_material(s)
		if src is ShaderMaterial:
			continue
		var std: StandardMaterial3D = src as StandardMaterial3D
		if std == null:
			continue
		# Preserve transparent glass & high-metallic reflective surfaces cleanly
		if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue

		var key: String = "%s_%s_%s_%s" % [
			tag,
			std.albedo_color.to_html(false),
			str(std.emission_enabled),
			str(std.albedo_texture.get_rid().get_id() if std.albedo_texture != null else 0),
		]
		var out_mat: ShaderMaterial = _mat_cache.get(key, null) as ShaderMaterial
		if out_mat == null:
			out_mat = ShaderMaterial.new()
			out_mat.shader = _stylized_shader
			# Boost subtle warmth/saturation on foliage & cliffs for crisp Firewatch color-blocking
			var col: Color = std.albedo_color
			if tag == "foliage":
				col = Color(clampf(col.r * 1.08, 0.0, 1.0), clampf(col.g * 1.12, 0.0, 1.0), clampf(col.b * 0.92, 0.0, 1.0), 1.0)
				out_mat.set_shader_parameter("foliage_sway", 0.06)
				out_mat.set_shader_parameter("rim_strength", 0.34)
			elif tag == "cliff":
				out_mat.set_shader_parameter("rim_strength", 0.28)
			else:
				out_mat.set_shader_parameter("rim_strength", 0.22)
			out_mat.set_shader_parameter("base_color", col)
			if std.albedo_texture != null:
				out_mat.set_shader_parameter("albedo_tex", std.albedo_texture)
				out_mat.set_shader_parameter("use_albedo_tex", true)
			else:
				out_mat.set_shader_parameter("use_albedo_tex", false)
			if std.emission_enabled:
				out_mat.set_shader_parameter("emission_color", std.emission)
				out_mat.set_shader_parameter("emission_energy", maxf(1.2, std.emission_energy_multiplier * 1.6))
			else:
				out_mat.set_shader_parameter("emission_energy", 0.0)
			out_mat.set_shader_parameter("roughness_val", clampf(std.roughness, 0.70, 0.96))
			_mat_cache[key] = out_mat
		mi.set_surface_override_material(s, out_mat)
