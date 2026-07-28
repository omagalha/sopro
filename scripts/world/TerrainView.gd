extends Node2D
class_name TerrainView

## Estilo de desenho do terreno.
## SCULPTED: superfícies chapadas em camadas, degraus de terra visíveis e paleta
## suave por altura — a leitura de Godus.
## TILES: o tileset isométrico em pixel art do lote 6.
enum RenderStyle { SCULPTED, TILES }

## Luz do mundo (clima + ciclo dia/noite) já combinada. O Main aplica no nó World.
signal light_changed(color: Color)

@export var render_style: RenderStyle = RenderStyle.SCULPTED
@export var tile_width: float = 64.0
@export var tile_height: float = 32.0
## Um único height_step vale para os dois estilos: habitantes, construções e
## recursos se posicionam por cell_to_world, então trocar de estilo não pode
## mover ninguém de lugar.
@export var height_step: float = 9.0

## Grid de depuração. Desligado por padrão: o contorno só aparece com a tecla G
## ou com o modo debug (F3). O tile sob o mouse continua sempre destacado.
@export var debug_show_grid: bool = false
## Animação sutil da água (brilho e ondulação). Pode ser desligada em máquinas fracas.
@export var water_animation_enabled: bool = true

const TEX_PLAIN_A = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r00_c1.png")
const TEX_PLAIN_B = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r00_c2.png")
const TEX_PLAIN_C = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r01_c0.png")
const TEX_DRY_A = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r00_c3.png")
const TEX_DRY_B = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r00_c4.png")
const TEX_FOREST_FLOOR_A = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r00_c5.png")
const TEX_FOREST_FLOOR_B = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r00_c6.png")
const TEX_ROCKY_GRASS = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r07_c1.png")
const TEX_WATER_A = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r08_c5.png")
const TEX_WATER_B = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r09_c7.png")
const TEX_GRASS_PATCH_A = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r11_c0.png")
const TEX_GRASS_PATCH_B = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r11_c2.png")
const TEX_BUSH_A = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r12_c0.png")
const TEX_BUSH_B = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r12_c1.png")
const TEX_DEAD_TREE = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r11_c9.png")

var terrain: TerrainSystem
var hover_cell: Vector2i = Vector2i(-9999, -9999)
var weather_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
## Luz ambiente vinda do ciclo dia/noite. Nunca escurece abaixo de AMBIENT_FLOOR,
## para o terreno continuar legível durante a noite.
var ambient_tint: Color = Color(1.0, 1.0, 1.0, 1.0)

const AMBIENT_FLOOR: float = 0.62
## Folga em pixels ao redor da tela: cobre a altura do tile, o relevo e a vegetação,
## que sobem/descem além do centro da célula.
const CULL_MARGIN: float = 160.0
## Teto de redesenhos por segundo. Água, clima e simulação sujam o terreno várias
## vezes por quadro; sem isso o mapa inteiro seria redesenhado a 60 Hz.
const REDRAW_INTERVAL: float = 0.05

var water_phase: float = 0.0
var _water_redraw_timer: float = 0.0
var _redraw_timer: float = 0.0
var _redraw_pending: bool = false
var _sorted_coords: Array = []
var _last_camera_transform: Transform2D = Transform2D.IDENTITY

# Geometria do estilo esculpido. São campos da classe (e não variáveis locais
# passadas adiante) porque PackedArray é tipo de valor em GDScript: passar para
# uma função copiaria o buffer inteiro a cada tile.
#
# A terra é estática: só muda quando o terreno muda, então fica em cache e o
# _draw apenas reenvia o buffer pronto. A água tem onda, então é reconstruída no
# ritmo da animação — e só ela.
var _sculpt_points: PackedVector2Array = PackedVector2Array()
var _sculpt_colors: PackedColorArray = PackedColorArray()
var _sculpt_indices: PackedInt32Array = PackedInt32Array()
var _land_points: PackedVector2Array = PackedVector2Array()
var _land_colors: PackedColorArray = PackedColorArray()
var _land_indices: PackedInt32Array = PackedInt32Array()
var _water_points: PackedVector2Array = PackedVector2Array()
var _water_colors: PackedColorArray = PackedColorArray()
var _water_indices: PackedInt32Array = PackedInt32Array()
var _grid_segments: PackedVector2Array = PackedVector2Array()
var _land_cache_dirty: bool = true
var _water_cache_dirty: bool = true
## Alturas usadas na última reconstrução, para separar mudança de forma (terraformar,
## que precisa aparecer na hora) de mudança de cor (umidade e vegetação da simulação,
## que chegam várias vezes por segundo e podem esperar).
var _cached_heights: Dictionary = {}
var _land_tint_dirty: bool = false
var _land_tint_timer: float = 0.0
const LAND_TINT_INTERVAL: float = 0.40
## Quantos tiles sobraram depois do recorte por câmera. Exposto no modo debug (F3).
var last_drawn_tiles: int = 0


func setup(new_terrain: TerrainSystem) -> void:
	terrain = new_terrain
	if not terrain.cells_changed.is_connected(_on_terrain_cells_changed):
		terrain.cells_changed.connect(_on_terrain_cells_changed)
	_sorted_coords.clear()
	_land_cache_dirty = true
	_water_cache_dirty = true
	_update_light()
	queue_redraw()


func _process(delta: float) -> void:
	if terrain == null:
		return

	# No estilo esculpido o mapa inteiro vai em dois comandos, então não há
	# recorte e mover a câmera não exige redesenho. No estilo de tiles o recorte
	# depende da câmera, e mover a câmera não reexecuta _draw sozinho: sem isso,
	# arrastar o mapa deixaria buracos.
	if render_style == RenderStyle.TILES:
		var camera_transform := get_global_transform_with_canvas()
		if not camera_transform.is_equal_approx(_last_camera_transform):
			_last_camera_transform = camera_transform
			_redraw_pending = true

	if water_animation_enabled:
		water_phase += delta * 0.9
		_water_redraw_timer += delta
		if _water_redraw_timer >= 0.15:
			_water_redraw_timer = 0.0
			_water_cache_dirty = true
			_redraw_pending = true

	if _land_tint_dirty:
		_land_tint_timer += delta
		if _land_tint_timer >= LAND_TINT_INTERVAL:
			_land_tint_timer = 0.0
			_land_tint_dirty = false
			_land_cache_dirty = true
			_redraw_pending = true

	if not _redraw_pending:
		return

	_redraw_timer += delta
	if _redraw_timer < REDRAW_INTERVAL:
		return

	_redraw_timer = 0.0
	_redraw_pending = false
	queue_redraw()


## A simulação suja o terreno muitas vezes por quadro. Marcar como pendente e
## deixar _process disparar o redesenho evita repetir o mapa inteiro à toa.
func request_redraw() -> void:
	_redraw_pending = true


func set_grid_visible(value: bool) -> void:
	if debug_show_grid == value:
		return

	debug_show_grid = value
	_land_cache_dirty = true
	queue_redraw()


func toggle_grid() -> bool:
	set_grid_visible(not debug_show_grid)
	return debug_show_grid


func set_render_style(value: RenderStyle) -> void:
	if render_style == value:
		return

	render_style = value
	_land_cache_dirty = true
	_water_cache_dirty = true
	queue_redraw()


func toggle_render_style() -> RenderStyle:
	set_render_style(RenderStyle.TILES if render_style == RenderStyle.SCULPTED else RenderStyle.SCULPTED)
	return render_style


func get_render_style_label() -> String:
	return "esculpido" if render_style == RenderStyle.SCULPTED else "pixel art"


func set_ambient_tint(tint: Color) -> void:
	if ambient_tint.is_equal_approx(tint):
		return

	ambient_tint = tint
	_update_light()


## Clima e ciclo dia/noite viram uma cor de luz única, aplicada como modulate do
## mundo inteiro (quem escuta é o Main). Assim a luz muda de graça na GPU, o cache
## de geometria não precisa ser reconstruído a cada minuto do relógio, e habitantes
## e construções escurecem junto com o chão em vez de ficarem acesos à noite.
## O piso de brilho impede que noite mais chuva apaguem o mapa.
func get_light_color() -> Color:
	return Color(
		maxf(weather_tint.r * ambient_tint.r, AMBIENT_FLOOR),
		maxf(weather_tint.g * ambient_tint.g, AMBIENT_FLOOR),
		maxf(weather_tint.b * ambient_tint.b, AMBIENT_FLOOR),
		1.0
	)


func _update_light() -> void:
	light_changed.emit(get_light_color())


func get_map_center_world() -> Vector2:
	if terrain == null:
		return Vector2.ZERO

	return cell_to_world(Vector2i(int(terrain.size.x / 2.0), int(terrain.size.y / 2.0)), false)


func set_hover_cell(coord: Vector2i) -> void:
	if coord == hover_cell:
		return

	hover_cell = coord
	request_redraw()


func set_weather_tint(tint: Color) -> void:
	if weather_tint.is_equal_approx(tint):
		return

	weather_tint = tint
	_update_light()


func cell_to_world(coord: Vector2i, include_height: bool = true) -> Vector2:
	var world_position := Vector2(
		(float(coord.x) - float(coord.y)) * tile_width * 0.5,
		(float(coord.x) + float(coord.y)) * tile_height * 0.5
	)

	if include_height and terrain != null:
		var cell := terrain.get_cell(coord)
		if cell != null:
			world_position.y -= float(cell.height) * height_step

	return world_position


func world_to_cell(world_position: Vector2) -> Vector2i:
	if terrain == null:
		return Vector2i.ZERO

	var approximate_x := world_position.x / (tile_width * 0.5)
	var approximate_y := world_position.y / (tile_height * 0.5)

	var base_x := int(round((approximate_y + approximate_x) * 0.5))
	var base_y := int(round((approximate_y - approximate_x) * 0.5))

	var best_coord := Vector2i(base_x, base_y)
	var best_distance := INF

	for y in range(base_y - 4, base_y + 5):
		for x in range(base_x - 4, base_x + 5):
			var coord := Vector2i(x, y)
			if not terrain.has_cell(coord):
				continue

			var tile_center := cell_to_world(coord, true)
			var distance := world_position.distance_squared_to(tile_center)

			if distance < best_distance:
				best_distance = distance
				best_coord = coord

	return best_coord


func _draw() -> void:
	if terrain == null:
		return

	if render_style == RenderStyle.SCULPTED:
		_draw_sculpted()
	else:
		last_drawn_tiles = 0
		_grid_segments.clear()
		_draw_tiles(_get_visible_world_rect())

	# Todas as arestas do grid saem num único comando, em vez de uma polyline por
	# tile: o grid de debug deixa de custar caro.
	if debug_show_grid and not _grid_segments.is_empty():
		draw_multiline(_grid_segments, Color(0.10, 0.16, 0.20, 0.42), 1.0)

	if terrain.has_cell(hover_cell):
		_draw_hover(hover_cell)


func _draw_tiles(visible_rect: Rect2) -> void:
	for coord in _get_sorted_coords():
		var cell := terrain.get_cell(coord)
		if cell == null:
			continue

		if not visible_rect.has_point(cell_to_world(coord, true)):
			continue

		last_drawn_tiles += 1
		_draw_cell(cell)


## Área do mundo realmente coberta pela câmera. Sem isso o mapa inteiro (44x44)
## era desenhado a cada quadro, mesmo com só um pedaço na tela.
func _get_visible_world_rect() -> Rect2:
	var viewport := get_viewport()
	if viewport == null:
		return Rect2(-100000.0, -100000.0, 200000.0, 200000.0)

	var screen_size := viewport.get_visible_rect().size
	var screen_to_local := get_global_transform_with_canvas().affine_inverse()

	var rect := Rect2(screen_to_local * Vector2.ZERO, Vector2.ZERO)
	rect = rect.expand(screen_to_local * Vector2(screen_size.x, 0.0))
	rect = rect.expand(screen_to_local * Vector2(0.0, screen_size.y))
	rect = rect.expand(screen_to_local * screen_size)

	return rect.grow(CULL_MARGIN)


## A ordem isométrica só depende de x+y, então ela é calculada uma vez e
## reaproveitada. Isso mantém o redesenho da água animada barato.
func _get_sorted_coords() -> Array:
	if _sorted_coords.size() != terrain.cells.size():
		_sorted_coords = terrain.get_all_coords()
		_sorted_coords.sort_custom(_sort_iso_coords)

	return _sorted_coords


func _sort_iso_coords(a: Vector2i, b: Vector2i) -> bool:
	var depth_a := a.x + a.y
	var depth_b := b.x + b.y

	if depth_a == depth_b:
		return a.y < b.y

	return depth_a < depth_b


# --------------------------------------------------------------------------
# Estilo esculpido (Godus): terra em camadas chapadas, degrau visível a cada
# nível de altura, paleta suave por faixa e sem textura de pixel.
# Tudo vira um único triangle array — um comando de desenho para o mapa inteiro.
# --------------------------------------------------------------------------

const SCULPT_WATER_DEEP := Color(0.13, 0.36, 0.60, 1.0)
const SCULPT_WATER_SHALLOW := Color(0.26, 0.58, 0.80, 1.0)
const SCULPT_SAND := Color(0.91, 0.83, 0.60, 1.0)
const SCULPT_GRASS_LOW := Color(0.52, 0.76, 0.36, 1.0)
const SCULPT_GRASS_MID := Color(0.44, 0.69, 0.31, 1.0)
const SCULPT_GRASS_HIGH := Color(0.37, 0.60, 0.28, 1.0)
const SCULPT_ROCK := Color(0.60, 0.60, 0.55, 1.0)
const SCULPT_SNOW := Color(0.88, 0.91, 0.90, 1.0)
const SCULPT_DRY := Color(0.80, 0.66, 0.36, 1.0)
const SCULPT_FOREST := Color(0.27, 0.52, 0.26, 1.0)
const SCULPT_TREE_CANOPY := Color(0.25, 0.50, 0.25, 1.0)
const SCULPT_TREE_TRUNK := Color(0.36, 0.26, 0.17, 1.0)


## O mapa inteiro sai em dois comandos de desenho. Como a terra está sempre acima
## do nível do mar, desenhar toda a água primeiro e toda a terra depois mantém a
## ordem correta: o paredão de um tile alto tapa a água que fica à frente dele.
func _draw_sculpted() -> void:
	if _land_cache_dirty:
		_rebuild_land_cache()

	if _water_cache_dirty:
		_rebuild_water_cache()

	if not _water_indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), _water_indices, _water_points, _water_colors
		)

	if not _land_indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), _land_indices, _land_points, _land_colors
		)


func _rebuild_land_cache() -> void:
	_land_cache_dirty = false
	_land_tint_dirty = false
	_land_tint_timer = 0.0
	_sculpt_points.clear()
	_sculpt_colors.clear()
	_sculpt_indices.clear()
	_grid_segments.clear()
	_cached_heights.clear()

	for coord in _get_sorted_coords():
		var cell := terrain.get_cell(coord)
		if cell == null:
			continue

		_cached_heights[coord] = cell.height

		var center := cell_to_world(coord, true)
		_append_grid_outline(center)

		if cell.is_land:
			_append_sculpted_land(cell, center)

	_land_points = _sculpt_points.duplicate()
	_land_colors = _sculpt_colors.duplicate()
	_land_indices = _sculpt_indices.duplicate()
	last_drawn_tiles = int(_land_indices.size() / 6.0)


func _rebuild_water_cache() -> void:
	_water_cache_dirty = false
	_sculpt_points.clear()
	_sculpt_colors.clear()
	_sculpt_indices.clear()

	for coord in _get_sorted_coords():
		var cell := terrain.get_cell(coord)
		if cell == null or cell.is_land:
			continue

		_append_sculpted_water(cell, cell_to_world(coord, true))

	_water_points = _sculpt_points.duplicate()
	_water_colors = _sculpt_colors.duplicate()
	_water_indices = _sculpt_indices.duplicate()


func _append_sculpted_land(cell: TerrainCell, center: Vector2) -> void:
	var top_color := _get_sculpt_color(cell)

	# Degraus: a parede desce até a superfície do vizinho, não uma altura fixa.
	# É isso que dá o relevo em camadas em vez de um bloco solto.
	var right_drop := float(cell.height - _surface_height(cell.coord + Vector2i(1, 0))) * height_step
	var left_drop := float(cell.height - _surface_height(cell.coord + Vector2i(0, 1))) * height_step

	var top := center + Vector2(0.0, -tile_height * 0.5)
	var right := center + Vector2(tile_width * 0.5, 0.0)
	var bottom := center + Vector2(0.0, tile_height * 0.5)
	var left := center + Vector2(-tile_width * 0.5, 0.0)

	if right_drop > 0.0:
		var fall := Vector2(0.0, right_drop)
		_append_quad(right, bottom, bottom + fall, right + fall, _shade(top_color, 0.74), _shade(top_color, 0.52))

	if left_drop > 0.0:
		var fall_left := Vector2(0.0, left_drop)
		_append_quad(bottom, left, left + fall_left, bottom + fall_left, _shade(top_color, 0.60), _shade(top_color, 0.42))

	# O topo recebe um leve gradiente: mais claro atrás, mais escuro à frente.
	# Sem isso a terra chapada fica sem volume.
	_append_diamond(top, right, bottom, left, _shade(top_color, 1.06), _shade(top_color, 0.94))

	if cell.vegetation >= 0.55:
		_append_sculpted_tree(cell, center)


func _append_sculpted_water(cell: TerrainCell, center: Vector2) -> void:
	var wave := sin(_water_wave_phase(cell.coord)) if water_animation_enabled else 0.0
	var depth := clampf(float(_neighbour_land_count(cell.coord)) * 0.25, 0.0, 1.0)
	var water_color := SCULPT_WATER_DEEP.lerp(SCULPT_WATER_SHALLOW, depth)

	# A onda é só de cor. Deslocar os vértices abriria fendas de 1px entre tiles
	# vizinhos, porque cada um tem fase própria — e o mar apareceria quadriculado.
	var crest := _shade(water_color, 1.04 + wave * 0.07)
	var trough := _shade(water_color, 0.90 + wave * 0.05)

	_append_diamond(
		center + Vector2(0.0, -tile_height * 0.5),
		center + Vector2(tile_width * 0.5, 0.0),
		center + Vector2(0.0, tile_height * 0.5),
		center + Vector2(-tile_width * 0.5, 0.0),
		crest,
		trough
	)


## Árvore estilizada: copa hexagonal e tronco. Nada de sprite — mantém a leitura
## limpa e chapada do resto do terreno.
func _append_sculpted_tree(cell: TerrainCell, center: Vector2) -> void:
	var is_forest := cell.biome == "forest" or cell.vegetation >= 0.8
	var variation := float(absi(cell.coord.x * 23 + cell.coord.y * 47) % 100) / 100.0

	if cell.water <= 0.04 and cell.soil_health <= 0.28:
		return

	var radius := (6.0 + variation * 3.0) * (1.4 if is_forest else 0.9)
	var trunk_height := radius * 1.5
	var base := center + Vector2(-2.0 + variation * 4.0, 2.0)
	var canopy_center := base + Vector2(0.0, -trunk_height - radius * 0.5)

	var trunk_color := SCULPT_TREE_TRUNK
	_append_quad(
		base + Vector2(-1.8, -trunk_height),
		base + Vector2(1.8, -trunk_height),
		base + Vector2(1.8, 0.0),
		base + Vector2(-1.8, 0.0),
		trunk_color,
		_shade(trunk_color, 0.75)
	)

	var canopy := SCULPT_TREE_CANOPY.lerp(_get_sculpt_color(cell), 0.20)
	if not is_forest:
		canopy = SCULPT_GRASS_HIGH

	_append_hexagon(canopy_center, radius, _shade(canopy, 1.12), _shade(canopy, 0.78))


## Faixa de cor por altura, no espírito de Godus: areia na beira, verdes que
## escurecem com a altitude, rocha no alto e neve no topo.
func _get_sculpt_color(cell: TerrainCell) -> Color:
	var color: Color

	if cell.height >= 8:
		color = SCULPT_SNOW
	elif cell.height >= 6:
		color = SCULPT_ROCK
	elif cell.height >= 4:
		color = SCULPT_GRASS_HIGH
	elif cell.height >= 2:
		color = SCULPT_GRASS_MID
	else:
		color = SCULPT_GRASS_LOW

	if cell.biome == "forest" and cell.height < 6:
		color = color.lerp(SCULPT_FOREST, 0.45)

	# Praia: terra baixa encostando no mar vira areia.
	if cell.height <= 1 and _neighbour_land_count(cell.coord) < 4:
		color = color.lerp(SCULPT_SAND, 0.70)

	if cell.is_flooded():
		color = color.lerp(SCULPT_WATER_SHALLOW, 0.55)
	elif cell.water <= 0.08 or cell.soil_health <= 0.22:
		color = color.lerp(SCULPT_DRY, 0.65)
	elif cell.fertility >= 0.62:
		color = color.lerp(SCULPT_GRASS_LOW, 0.35)

	return color


## Altura da superfície vizinha. Fora do mapa ou água contam como nível do mar,
## para a ilha terminar num degrau na praia em vez de um corte seco.
func _surface_height(coord: Vector2i) -> int:
	var cell := terrain.get_cell(coord)
	if cell == null or not cell.is_land:
		return 0

	return cell.height


func _neighbour_land_count(coord: Vector2i) -> int:
	var count := 0
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var cell := terrain.get_cell(coord + offset)
		if cell != null and cell.is_land:
			count += 1

	return count


func _append_diamond(top: Vector2, right: Vector2, bottom: Vector2, left: Vector2, back_color: Color, front_color: Color) -> void:
	var base := _sculpt_points.size()

	_sculpt_points.append(top)
	_sculpt_points.append(right)
	_sculpt_points.append(bottom)
	_sculpt_points.append(left)

	_sculpt_colors.append(back_color)
	_sculpt_colors.append(back_color.lerp(front_color, 0.5))
	_sculpt_colors.append(front_color)
	_sculpt_colors.append(back_color.lerp(front_color, 0.5))

	_sculpt_indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


func _append_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, top_color: Color, bottom_color: Color) -> void:
	var base := _sculpt_points.size()

	_sculpt_points.append(a)
	_sculpt_points.append(b)
	_sculpt_points.append(c)
	_sculpt_points.append(d)

	_sculpt_colors.append(top_color)
	_sculpt_colors.append(top_color)
	_sculpt_colors.append(bottom_color)
	_sculpt_colors.append(bottom_color)

	_sculpt_indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


func _append_hexagon(center: Vector2, radius: float, top_color: Color, bottom_color: Color) -> void:
	var base := _sculpt_points.size()

	_sculpt_points.append(center)
	_sculpt_colors.append(top_color)

	for i in range(6):
		var angle := TAU * float(i) / 6.0 - PI * 0.5
		var point := center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.86)
		_sculpt_points.append(point)
		_sculpt_colors.append(top_color.lerp(bottom_color, clampf(sin(angle) * 0.5 + 0.5, 0.0, 1.0)))

	for i in range(6):
		_sculpt_indices.append(base)
		_sculpt_indices.append(base + 1 + i)
		_sculpt_indices.append(base + 1 + (i + 1) % 6)


func _append_grid_outline(center: Vector2) -> void:
	var top := center + Vector2(0.0, -tile_height * 0.5)
	var right := center + Vector2(tile_width * 0.5, 0.0)
	var bottom := center + Vector2(0.0, tile_height * 0.5)
	var left := center + Vector2(-tile_width * 0.5, 0.0)

	_grid_segments.append(top)
	_grid_segments.append(right)
	_grid_segments.append(right)
	_grid_segments.append(bottom)
	_grid_segments.append(bottom)
	_grid_segments.append(left)
	_grid_segments.append(left)
	_grid_segments.append(top)


func _draw_cell(cell: TerrainCell) -> void:
	var top_points := _diamond_points(cell.coord)
	var top_color := _get_cell_color(cell)
	var texture: Texture2D = _get_terrain_texture(cell)

	# A arte isométrica do lote 6 já traz as laterais do bloco desenhadas, e ela é
	# aplicada por cima. As paredes manuais só valem quando não há textura — antes
	# eram dois polígonos por tile jogados fora todo quadro.
	if texture == null and cell.height > 0 and cell.is_land:
		var drop := Vector2(0.0, minf(float(cell.height) * height_step, 48.0))

		var right_side := PackedVector2Array([
			top_points[1],
			top_points[2],
			top_points[2] + drop,
			top_points[1] + drop
		])

		var left_side := PackedVector2Array([
			top_points[2],
			top_points[3],
			top_points[3] + drop,
			top_points[2] + drop
		])

		_draw_solid_polygon(right_side, _shade(top_color, 0.48))
		_draw_solid_polygon(left_side, _shade(top_color, 0.40))

	if texture == null:
		_draw_solid_polygon(top_points, top_color)
	else:
		_draw_terrain_texture(texture, cell, _get_cell_tint(cell))

	if cell.is_land and cell.water >= 1.15:
		_draw_water_overlay(cell)

	if cell.is_land and cell.vegetation >= 0.52:
		if not _draw_vegetation_asset(cell):
			_draw_vegetation_marks(cell)

	if debug_show_grid:
		_append_grid_outline(cell_to_world(cell.coord, true))


func _draw_terrain_texture(texture: Texture2D, cell: TerrainCell, tint: Color) -> void:
	var center := cell_to_world(cell.coord, true)
	var origin := center - Vector2(tile_width * 0.5, 16.0)

	if not cell.is_land and water_animation_enabled:
		origin.y += sin(_water_wave_phase(cell.coord)) * 0.9

	draw_texture_rect(texture, Rect2(origin, Vector2(tile_width, 64.0)), false, tint)


## Cada tile de água ganha uma fase própria, o que quebra a repetição do mar e
## faz o brilho correr pela superfície em vez de piscar tudo junto.
func _water_wave_phase(coord: Vector2i) -> float:
	return water_phase + float(coord.x) * 0.55 + float(coord.y) * 0.31


func _get_terrain_texture(cell: TerrainCell) -> Texture2D:
	var pattern_seed: int = absi(cell.coord.x * 31 + cell.coord.y * 17 + cell.height * 13)
	var texture_variant: int = pattern_seed % 3

	if not cell.is_land:
		return TEX_WATER_A if texture_variant != 1 else TEX_WATER_B

	if cell.is_flooded():
		return TEX_WATER_B

	if cell.height >= 7:
		return TEX_ROCKY_GRASS

	if cell.water <= 0.08 or cell.soil_health <= 0.22:
		return TEX_DRY_A if texture_variant == 0 else TEX_DRY_B

	if cell.biome == "forest":
		return TEX_FOREST_FLOOR_A if texture_variant == 0 else TEX_FOREST_FLOOR_B

	match texture_variant:
		0:
			return TEX_PLAIN_A
		1:
			return TEX_PLAIN_B
		_:
			return TEX_PLAIN_C


func _draw_vegetation_asset(cell: TerrainCell) -> bool:
	var pattern_seed: int = absi(cell.coord.x * 19 + cell.coord.y * 43)
	var texture: Texture2D = null
	var anchor := Vector2(0.5, 0.72)

	if cell.water <= 0.04 and cell.soil_health <= 0.28:
		texture = TEX_DEAD_TREE
		anchor = Vector2(0.5, 0.86)
	elif cell.biome == "forest" or cell.vegetation >= 0.78:
		texture = TEX_BUSH_A if pattern_seed % 2 == 0 else TEX_BUSH_B
		anchor = Vector2(0.5, 0.84)
	else:
		texture = TEX_GRASS_PATCH_A if pattern_seed % 2 == 0 else TEX_GRASS_PATCH_B
		anchor = Vector2(0.5, 0.62)

	if texture == null:
		return false

	var center := cell_to_world(cell.coord, true)
	var rect := Rect2(center - Vector2(64.0 * anchor.x, 64.0 * anchor.y), Vector2(64.0, 64.0))
	var alpha := clampf(cell.vegetation, 0.52, 1.0)
	draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, alpha))
	return true


func _draw_water_overlay(cell: TerrainCell) -> void:
	var points := _diamond_points_scaled(cell.coord, 0.70)
	var water_alpha := clampf((cell.water - 0.85) / 2.7, 0.18, 0.58)
	_draw_solid_polygon(points, Color(0.18, 0.42, 0.58, water_alpha))

	if cell.water >= 2.35:
		var center := cell_to_world(cell.coord, true)
		draw_line(center + Vector2(-12.0, -3.0), center + Vector2(12.0, 1.0), Color(0.74, 0.92, 0.96, 0.35), 1.4)


func _draw_vegetation_marks(cell: TerrainCell) -> void:
	var center := cell_to_world(cell.coord, true)
	var strength := clampf(cell.vegetation, 0.0, 1.0)
	var count := 1 + int(strength * 3.0)

	for i in range(count):
		var offset := Vector2(
			-12.0 + float(i) * 8.0,
			-2.0 + sin(float(i) * 1.7 + float(cell.coord.x)) * 2.0
		)
		draw_line(center + offset + Vector2(0.0, 4.0), center + offset + Vector2(0.0, -5.0), Color(0.10, 0.30, 0.14, 0.38), 1.2)


func _draw_hover(coord: Vector2i) -> void:
	var points := _diamond_points(coord)
	var outline := PackedVector2Array([
		points[0],
		points[1],
		points[2],
		points[3],
		points[0]
	])

	# Contorno leve: uma sombra escura por baixo dá contraste em terreno claro,
	# sem precisar da linha grossa que existia antes.
	draw_polyline(outline, Color(0.03, 0.06, 0.08, 0.45), 3.0, true)
	draw_polyline(outline, Color(0.88, 0.98, 0.94, 0.90), 1.6, true)


func _diamond_points(coord: Vector2i) -> PackedVector2Array:
	var center := cell_to_world(coord, true)

	return PackedVector2Array([
		center + Vector2(0.0, -tile_height * 0.5),
		center + Vector2(tile_width * 0.5, 0.0),
		center + Vector2(0.0, tile_height * 0.5),
		center + Vector2(-tile_width * 0.5, 0.0)
	])


func _diamond_points_scaled(coord: Vector2i, scale_factor: float) -> PackedVector2Array:
	var center := cell_to_world(coord, true)

	return PackedVector2Array([
		center + Vector2(0.0, -tile_height * 0.5 * scale_factor),
		center + Vector2(tile_width * 0.5 * scale_factor, 0.0),
		center + Vector2(0.0, tile_height * 0.5 * scale_factor),
		center + Vector2(-tile_width * 0.5 * scale_factor, 0.0)
	])


func _draw_solid_polygon(points: PackedVector2Array, color: Color) -> void:
	var colors := PackedColorArray()
	for _i in range(points.size()):
		colors.append(color)

	draw_polygon(points, colors)


## Cor sólida usada nas laterais elevadas do tile e como fallback quando não há
## textura. Mais clara e mais saturada que na etapa anterior, para o relevo não
## virar uma mancha escura.
func _get_cell_color(cell: TerrainCell) -> Color:
	if not cell.is_land:
		return Color(0.09, 0.26, 0.42, 1.0)

	var base_color: Color

	match cell.biome:
		"forest":
			base_color = Color(0.17, 0.44, 0.24, 1.0)
		"plain":
			base_color = Color(0.54, 0.71, 0.35, 1.0)
		_:
			base_color = Color(0.44, 0.56, 0.33, 1.0)

	if cell.water <= 0.08 or cell.soil_health <= 0.22:
		base_color = base_color.lerp(Color(0.74, 0.58, 0.30, 1.0), 0.62)
	elif cell.fertility >= 0.62:
		base_color = base_color.lerp(Color(0.36, 0.62, 0.26, 1.0), 0.40)

	if cell.is_flooded():
		base_color = base_color.lerp(Color(0.16, 0.38, 0.52, 1.0), 0.45)

	var light := clampf(0.88 + float(cell.height) * 0.040, 0.86, 1.16)
	var vegetation_boost := clampf(cell.vegetation * 0.13, 0.0, 0.14)
	var soil_penalty := (1.0 - cell.soil_health) * 0.08

	return Color(
		clampf(base_color.r * light - vegetation_boost * 0.4 + soil_penalty, 0.0, 1.0),
		clampf(base_color.g * light + vegetation_boost - soil_penalty, 0.0, 1.0),
		clampf(base_color.b * light - soil_penalty * 0.4, 0.0, 1.0),
		1.0
	)


## Multiplicador aplicado sobre a textura do tile. Fica perto de 1.0 para não
## apagar a arte, e desloca o matiz o suficiente para separar planície, floresta,
## solo seco, solo fértil e água à primeira vista.
func _get_cell_tint(cell: TerrainCell) -> Color:
	if not cell.is_land:
		return _get_water_tint(cell)

	var tint: Color

	match cell.biome:
		"forest":
			tint = Color(0.58, 0.86, 0.62, 1.0)
		"plain":
			tint = Color(1.08, 1.08, 0.76, 1.0)
		_:
			tint = Color(0.92, 0.99, 0.80, 1.0)

	if cell.is_flooded():
		tint = tint.lerp(Color(0.52, 0.78, 1.06, 1.0), 0.58)
	elif cell.water <= 0.08 or cell.soil_health <= 0.22:
		tint = tint.lerp(Color(1.20, 0.86, 0.48, 1.0), 0.72)
	elif cell.fertility >= 0.62:
		tint = tint.lerp(Color(0.72, 1.10, 0.58, 1.0), 0.52)

	# Altura clareia levemente o topo: dá leitura de relevo sem sombra pesada.
	var light := clampf(0.94 + float(cell.height) * 0.026, 0.94, 1.14)
	return Color(tint.r * light, tint.g * light, tint.b * light, 1.0)


func _get_water_tint(cell: TerrainCell) -> Color:
	var variation := float(absi(cell.coord.x * 37 + cell.coord.y * 61) % 100) / 100.0
	var shimmer := 0.0

	if water_animation_enabled:
		shimmer = sin(_water_wave_phase(cell.coord)) * 0.05

	return Color(
		0.64 + variation * 0.12 + shimmer,
		0.84 + variation * 0.09 + shimmer,
		1.04 + variation * 0.05,
		1.0
	)


func _shade(color: Color, amount: float) -> Color:
	return Color(
		clampf(color.r * amount, 0.0, 1.0),
		clampf(color.g * amount, 0.0, 1.0),
		clampf(color.b * amount, 0.0, 1.0),
		color.a
	)


func _on_terrain_cells_changed(changed_cells: Array) -> void:
	# Mudou a altura de alguma célula? Então mudou a forma da ilha, e a
	# reconstrução é imediata: terraformar precisa responder ao toque.
	for coord in changed_cells:
		var cell := terrain.get_cell(coord)
		if cell == null:
			continue

		if int(_cached_heights.get(coord, -9999)) != cell.height:
			_land_cache_dirty = true
			_water_cache_dirty = true
			request_redraw()
			return

	# Só cor (umidade, fertilidade, vegetação): entra na fila lenta.
	_land_tint_dirty = true
