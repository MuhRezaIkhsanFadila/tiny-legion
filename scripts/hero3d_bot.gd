extends Node3D
## Prototipe hero 3D prosedural: Bot (tipe POWER).
## Semua bentuk dari primitif Godot, tanpa aset eksternal. Palet mengikuti
## tema cerah yang dipakai UI 2D supaya tidak terasa dua game berbeda.

const PALETTE := {
	"body": Color("6e9ac0"),
	"body_dark": Color("4a7699"),
	"metal": Color("c8d8e2"),
	"metal_dark": Color("9bb4c4"),
	"visor": Color("17384d"),
	"accent": Color("00625e"),
	"amber": Color("b45309"),
}

var triangle_count := 0


func _ready() -> void:
	build()


func _mat(color: Color, roughness := 0.62, metallic := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, metallic := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color, 0.62, metallic)
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	triangle_count += 12
	return node


func _cyl(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color, 0.55, 0.25)
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	triangle_count += 48
	return node


func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color, 0.4, 0.4)
	node.position = pos
	parent.add_child(node)
	triangle_count += 120
	return node


func build() -> void:
	# Kaki dan pinggul
	_box(self, Vector3(-0.28, 0.28, 0), Vector3(0.34, 0.52, 0.36), PALETTE.metal_dark)
	_box(self, Vector3(0.28, 0.28, 0), Vector3(0.34, 0.52, 0.36), PALETTE.metal_dark)
	_box(self, Vector3(0, 0.6, 0), Vector3(0.86, 0.2, 0.5), PALETTE.body_dark)
	# Torso
	_box(self, Vector3(0, 1.12, 0), Vector3(1.1, 0.86, 0.6), PALETTE.body)
	_box(self, Vector3(0, 1.12, 0.31), Vector3(0.52, 0.4, 0.06), PALETTE.visor)
	_box(self, Vector3(0, 1.12, 0.34), Vector3(0.16, 0.16, 0.04), PALETTE.accent)
	# Bahu: silinder menghadap samping
	_cyl(self, Vector3(-0.66, 1.4, 0), 0.2, 0.3, PALETTE.metal, Vector3(0, 0, 90))
	_cyl(self, Vector3(0.66, 1.4, 0), 0.2, 0.3, PALETTE.metal, Vector3(0, 0, 90))
	# Lengan
	_box(self, Vector3(-0.74, 1.06, 0), Vector3(0.28, 0.56, 0.32), PALETTE.body_dark)
	_box(self, Vector3(0.74, 1.06, 0), Vector3(0.28, 0.56, 0.32), PALETTE.body_dark)
	# Kepalan dan genggaman perisai: tanpa ini perisai terlihat mengambang.
	_box(self, Vector3(-0.74, 0.78, 0.02), Vector3(0.26, 0.22, 0.28), PALETTE.metal)
	_box(self, Vector3(0.74, 0.78, 0.02), Vector3(0.26, 0.22, 0.28), PALETTE.metal)
	_box(self, Vector3(-0.74, 0.9, 0.16), Vector3(0.16, 0.16, 0.3), PALETTE.metal_dark)
	# Perisai di lengan kiri (penanda Bot/Bulwark)
	_box(self, Vector3(-0.76, 1.02, 0.3), Vector3(0.54, 0.7, 0.09), PALETTE.metal, Vector3(0, 0, 8))
	_box(self, Vector3(-0.76, 1.02, 0.35), Vector3(0.26, 0.38, 0.04), PALETTE.accent)
	# Leher dan kepala
	_cyl(self, Vector3(0, 1.62, 0), 0.16, 0.16, PALETTE.metal_dark)
	_box(self, Vector3(0, 1.9, 0), Vector3(0.78, 0.52, 0.58), PALETTE.body)
	_box(self, Vector3(0, 1.9, 0.31), Vector3(0.62, 0.24, 0.04), PALETTE.visor)
	_sphere(self, Vector3(-0.16, 1.9, 0.34), 0.07, PALETTE.amber)
	_sphere(self, Vector3(0.16, 1.9, 0.34), 0.07, PALETTE.amber)
	# Antena
	_cyl(self, Vector3(0.3, 2.2, 0), 0.03, 0.24, PALETTE.metal_dark)
	_sphere(self, Vector3(0.3, 2.32, 0), 0.07, PALETTE.accent)
