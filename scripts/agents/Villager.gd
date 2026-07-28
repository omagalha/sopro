extends Node2D
class_name SoproVillager

const TEX_VILLAGER_MALE = preload("res://art/sopro_assets/assets/villagers/lpc_base/male_walkcycle.png")
const TEX_VILLAGER_FEMALE = preload("res://art/sopro_assets/assets/villagers/lpc_base/female_walkcycle.png")
const VILLAGER_FRAME_SIZE = Vector2(64.0, 64.0)


signal state_changed(villager: SoproVillager)

var villager_id: int = 0
var villager_name: String = "Habitante"
var age: int = 18
var profession: String = "Agricultor"
var personality_trait: String = "Curioso"

var coord: Vector2i = Vector2i.ZERO
var home_coord: Vector2i = Vector2i.ZERO
var visual_offset: Vector2 = Vector2.ZERO

var terrain: TerrainSystem
var terrain_view: TerrainView
var resource_manager: SoproResourceManager
var building_manager: SoproBuildingManager

var needs: NeedsComponent = NeedsComponent.new()
var faith: FaithComponent = FaithComponent.new()
var memories: MemoryComponent = MemoryComponent.new()
var brain: VillagerBrain = VillagerBrain.new()

var current_task: String = "none"
var task_label: String = "acordando"
var target_coord: Vector2i = Vector2i.ZERO
var target_position: Vector2 = Vector2.ZERO
var target_resource: SoproResourceNode = null
var target_building: SoproBuilding = null
var work_time_left: float = 0.0
var decision_delay: float = 0.0

var carry_type: String = ""
var carry_amount: int = 0
var speed: float = 58.0

var belief_group: String = "wanderers"
var belief_group_label: String = "Gente da Rotina"
var cultural_role: String = "morador"
var cultural_saying: String = ""
var culture_revision_applied: int = 0

## Indicador acima da cabeça. Só aparece em estados que exigem atenção do jogador,
## para não poluir a tela com um ícone por habitante.
var show_status_indicators: bool = true
var status_indicator: String = ""
var _animation_timer: float = 0.0


func setup(profile: Dictionary, new_terrain: TerrainSystem, new_terrain_view: TerrainView, new_resource_manager: SoproResourceManager, new_building_manager: SoproBuildingManager) -> void:
	villager_id = int(profile.get("id", 0))
	villager_name = str(profile.get("name", "Habitante"))
	age = int(profile.get("age", 18))
	profession = str(profile.get("profession", "Agricultor"))
	personality_trait = str(profile.get("trait", "Curioso"))
	coord = profile.get("coord", Vector2i.ZERO)
	home_coord = profile.get("home_coord", coord)

	terrain = new_terrain
	terrain_view = new_terrain_view
	resource_manager = new_resource_manager
	building_manager = new_building_manager

	visual_offset = Vector2(randf_range(-7.0, 7.0), randf_range(-5.0, 3.0))
	speed = randf_range(48.0, 70.0)

	needs.setup_randomized()
	faith.setup_from_trait(personality_trait)
	memories.remember("Despertou entre as primeiras casas da ilha.")

	position = _coord_to_visual_position(coord)
	target_position = position
	decision_delay = randf_range(0.1, 0.8)

	z_as_relative = false
	queue_redraw()


func _process(delta: float) -> void:
	needs.update(delta, _get_environment_stress())

	if needs.health <= 0.0:
		task_label = "desmaiado pela fome e exaustão"
		queue_redraw()
		return

	match current_task:
		"none":
			decision_delay -= delta
			if decision_delay <= 0.0:
				_start_task(brain.decide_next_task(self, resource_manager, building_manager, terrain))
		"idle":
			_update_work(delta)
		_:
			_update_movement_or_work(delta)

	z_index = clampi(int(position.y) + 16, -4096, 4096)
	_update_visual_state(delta)


## Mantém o ciclo de caminhada rodando e reage a mudanças de estado sem redesenhar
## o habitante a cada quadro.
func _update_visual_state(delta: float) -> void:
	var next_indicator := _resolve_status_indicator()
	if next_indicator != status_indicator:
		status_indicator = next_indicator
		queue_redraw()
		return

	_animation_timer += delta
	if _animation_timer < 0.1:
		return

	_animation_timer = 0.0
	if position.distance_squared_to(target_position) > 1.0:
		queue_redraw()


func _resolve_status_indicator() -> String:
	if not show_status_indicators:
		return ""

	if needs.health <= 35.0:
		return "health"

	if needs.hunger <= 25.0:
		return "hunger"

	if belief_group == "fearful":
		return "fear"

	if faith.faith_level >= 0.85:
		return "faith"

	return ""


func _get_environment_stress() -> float:
	if terrain == null:
		return 0.0

	var cell := terrain.get_cell(coord)
	if cell == null or not cell.is_land:
		return 0.22

	if cell.is_flooded():
		return 0.18

	if cell.water <= 0.03:
		return 0.05

	return 0.0


func refresh_visual_position_for_height() -> void:
	if current_task == "none" or current_task == "idle":
		position = _coord_to_visual_position(coord)
		target_position = position


func get_carry_label() -> String:
	match carry_type:
		"wood":
			return "Madeira"
		"food":
			return "Alimento"
		"stone":
			return "Pedra"
		_:
			return "Recurso"


func get_inspection_title() -> String:
	return "%s, %d anos" % [villager_name, age]


func get_inspection_text() -> String:
	return "Profissão: %s\nNecessidade principal: %s\nPersonalidade: %s\nCrença: %s\nGrupo cultural: %s\nPapel cultural: %s\nTarefa atual: %s\nÚltima memória: %s\nPensamento: \"%s\"" % [
		profession,
		needs.get_primary_need_label(),
		personality_trait,
		faith.get_belief_label(),
		belief_group_label,
		cultural_role,
		task_label,
		memories.get_latest_memory(),
		get_thought()
	]


func get_thought() -> String:
	if needs.health <= 0.0:
		return "O corpo não responde. A aldeia precisa de alimento."

	if current_task == "build":
		return "Pedra, palha e promessa. Talvez isso sobreviva a nós."

	if current_task == "farm":
		return "Se cuidarmos do chão, talvez o chão cuide de nós."

	if current_task == "well":
		return "A água escondida também pertence à aldeia."

	if current_task == "ritual":
		return "Não sei se o Sopro escuta, mas todos escutam uns aos outros."

	if needs.hunger <= 28.0:
		return "Meu estômago pesa mais que minhas promessas."

	if needs.energy <= 24.0:
		return "Preciso repousar antes que o dia me quebre."

	if carry_amount > 0:
		return "Levarei isto ao depósito antes que a noite chegue."

	var cell := terrain.get_cell(coord) if terrain != null else null
	if cell != null and cell.is_flooded():
		return "A água está alta demais. A terra pode engolir nossos passos."

	if cell != null and cell.is_land and cell.water <= 0.04:
		return "A terra racha quando ninguém chama a chuva."

	match belief_group:
		"devotees":
			if villager_id % 3 == 0:
				return "Hoje repetiram o rito como se fosse uma ponte até o Sopro."
		"caretakers":
			if villager_id % 3 == 1:
				return "Cultura não é só palavra. É poço limpo, chão cuidado e cesta partilhada."
		"fearful":
			if villager_id % 3 == 2:
				return "Quando o céu muda depressa, eu conto quantas casas ainda ficam de pé."
		"skeptics":
			if villager_id % 2 == 0:
				return "Talvez os sinais sejam vento, mas as consequências são reais."
		_:
			pass

	if cultural_saying.strip_edges() != "" and (faith.faith_level >= 0.52 or personality_trait == "Tradicionalista" or personality_trait == "Devoto"):
		return cultural_saying

	if faith.faith_level >= 0.75:
		return "Há um sopro antigo movendo esta ilha."

	if faith.faith_level <= 0.25:
		return "Talvez o mundo se mova sozinho."

	match personality_trait:
		"Curioso":
			return "Quero saber o que existe além das árvores."
		"Devoto":
			return "As mudanças na terra não parecem acaso."
		"Corajoso":
			return "Se a floresta chama, eu respondo."
		"Compassivo":
			return "Uma aldeia só vive se ninguém for esquecido."
		"Ambicioso":
			return "Podemos erguer algo maior aqui."
		"Impulsivo":
			return "Pensar demais faz a lenha esfriar."
		"Tradicionalista":
			return "Devemos lembrar como tudo começou."
		_:
			return "Hoje ainda há trabalho a fazer."


func _start_task(task: Dictionary) -> void:
	if task.is_empty():
		current_task = "none"
		decision_delay = randf_range(0.4, 1.0)
		return

	current_task = str(task.get("type", "idle"))
	task_label = str(task.get("label", current_task))
	target_coord = task.get("coord", coord)
	work_time_left = float(task.get("work_time", 0.8))
	target_resource = task.get("resource_node", null)
	target_building = task.get("building", null)

	if current_task == "idle":
		target_position = position
	else:
		target_position = _coord_to_visual_position(target_coord)

	state_changed.emit(self)
	queue_redraw()


func _update_movement_or_work(delta: float) -> void:
	if position.distance_to(target_position) > 2.0:
		var direction := target_position - position
		var step := minf(speed * delta, direction.length())
		if direction.length() > 0.0:
			position += direction.normalized() * step
		return

	position = target_position
	coord = target_coord
	_update_work(delta)


func _update_work(delta: float) -> void:
	work_time_left -= delta

	if work_time_left > 0.0:
		return

	_finish_current_task()


func _finish_current_task() -> void:
	match current_task:
		"gather":
			_finish_gather_task()
		"deposit":
			_finish_deposit_task()
		"eat":
			_finish_eat_task()
		"rest":
			_finish_rest_task()
		"build":
			_finish_build_task()
		"farm":
			_finish_farm_task()
		"well":
			_finish_well_task()
		"ritual":
			_finish_ritual_task()
		"wander":
			memories.remember("Caminhou pela aldeia e observou a ilha.")
		"idle":
			pass

	current_task = "none"
	target_resource = null
	target_building = null
	decision_delay = randf_range(0.25, 0.9)
	state_changed.emit(self)
	queue_redraw()


func _finish_gather_task() -> void:
	if target_resource == null or not is_instance_valid(target_resource):
		memories.remember("Chegou tarde: o recurso já havia acabado.")
		return

	var gathered_type := target_resource.resource_type
	var taken := resource_manager.harvest_from_node(target_resource, 2)
	if taken <= 0:
		memories.remember("Tentou coletar, mas não havia o bastante.")
		return

	carry_type = gathered_type
	carry_amount = taken
	needs.energy = maxf(0.0, needs.energy - 2.0)
	memories.remember("Coletou %s para a aldeia." % get_carry_label().to_lower())


func _finish_deposit_task() -> void:
	if carry_amount <= 0 or carry_type == "":
		return

	resource_manager.add_stored(carry_type, carry_amount)
	memories.remember("Entregou %d de %s no depósito." % [carry_amount, get_carry_label().to_lower()])
	carry_type = ""
	carry_amount = 0


func _finish_eat_task() -> void:
	if resource_manager.consume("food", 1):
		needs.eat(38.0)
		memories.remember("Comeu no depósito comum.")
	else:
		memories.remember("Procurou alimento, mas o depósito estava vazio.")


func _finish_rest_task() -> void:
	needs.rest(46.0)
	memories.remember("Descansou em casa.")


func _finish_build_task() -> void:
	if target_building == null or not is_instance_valid(target_building):
		memories.remember("Procurou uma obra, mas ela não estava mais lá.")
		return

	var result := building_manager.perform_build_work(target_building, profession, personality_trait)
	needs.energy = maxf(0.0, needs.energy - 3.0)

	if bool(result.get("success", false)):
		memories.remember(str(result.get("message", "Trabalhou na obra.")))
		if bool(result.get("completed", false)):
			faith.adjust(0.025)
	else:
		memories.remember("Tentou construir, mas a obra não avançou.")


func _finish_farm_task() -> void:
	if target_building == null or not is_instance_valid(target_building):
		memories.remember("A plantação esperada não estava mais lá.")
		return

	var result := building_manager.perform_farm_work(target_building, profession)
	needs.energy = maxf(0.0, needs.energy - 2.2)

	if bool(result.get("success", false)):
		memories.remember(str(result.get("message", "Cuidou da plantação.")))
	else:
		memories.remember("Tentou cuidar da plantação, mas algo impediu o trabalho.")


func _finish_well_task() -> void:
	if target_building == null or not is_instance_valid(target_building):
		memories.remember("Procurou o poço, mas encontrou apenas terra.")
		return

	var result := building_manager.perform_well_work(target_building)
	needs.energy = maxf(0.0, needs.energy - 1.6)

	if bool(result.get("success", false)):
		memories.remember(str(result.get("message", "Puxou água do poço.")))
		faith.adjust(0.01)
	else:
		memories.remember("O poço ainda aguardava seu momento.")


func _finish_ritual_task() -> void:
	if target_building == null or not is_instance_valid(target_building):
		memories.remember("Preparou palavras para um santuário que ainda não existia.")
		return

	var result := building_manager.perform_ritual(target_building, self)
	needs.energy = maxf(0.0, needs.energy - 1.2)

	if bool(result.get("success", false)):
		memories.remember(str(result.get("message", "Participou de um ritual.")))
		faith.adjust(0.045)
	else:
		memories.remember("O silêncio do santuário permaneceu fechado.")



func apply_culture_identity(group_id: String, group_label: String, role: String, saying: String, revision: int, major_shift: bool = false) -> void:
	if revision <= culture_revision_applied and belief_group == group_id and cultural_role == role:
		return

	var old_group := belief_group

	belief_group = group_id
	belief_group_label = group_label
	cultural_role = role
	cultural_saying = saying
	culture_revision_applied = revision

	if major_shift and old_group != group_id:
		memories.remember("Passou a se reconhecer entre %s." % group_label)

	match group_id:
		"devotees":
			faith.adjust(0.006)
		"skeptics":
			faith.adjust(-0.004)
		"fearful":
			faith.adjust(0.002)
		"caretakers":
			faith.adjust(0.003)
		_:
			pass

	queue_redraw()



func _coord_to_visual_position(map_coord: Vector2i) -> Vector2:
	if terrain_view == null:
		return Vector2.ZERO

	return terrain_view.cell_to_world(map_coord, true) + visual_offset


func _draw() -> void:
	if needs.health <= 0.0:
		draw_circle(Vector2(0.0, 0.0), 6.0, Color(0.0, 0.0, 0.0, 0.18))
		draw_circle(Vector2(0.0, -3.0), 5.0, Color(0.35, 0.32, 0.30, 1.0))
		draw_line(Vector2(-6.0, 0.0), Vector2(6.0, 0.0), Color(0.18, 0.14, 0.12, 1.0), 2.0)
		return

	# Sombra elíptica um pouco mais forte: separa o habitante do chão claro.
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 8.0, Color(0.03, 0.05, 0.04, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var used_sprite := _draw_villager_sprite()
	if not used_sprite:
		var body_color := _get_body_color()
		draw_rect(Rect2(Vector2(-3.0, -11.0), Vector2(6.0, 10.0)), body_color)
		draw_circle(Vector2(0.0, -14.0), 4.2, Color(0.75, 0.58, 0.42, 1.0))
		draw_line(Vector2(-3.0, -6.0), Vector2(-7.0, -2.0), Color(0.18, 0.13, 0.10, 1.0), 1.5)
		draw_line(Vector2(3.0, -6.0), Vector2(7.0, -2.0), Color(0.18, 0.13, 0.10, 1.0), 1.5)

	if carry_amount > 0:
		draw_circle(Vector2(7.0, -21.0), 3.2, _get_resource_color(carry_type))

	if belief_group != "" and belief_group != "wanderers":
		draw_circle(Vector2(-8.0, -24.0), 2.4, _get_culture_mark_color())

	if current_task == "ritual":
		draw_circle(Vector2(0.0, -30.0), 2.7, Color(0.65, 0.80, 1.0, 0.75))

	if status_indicator != "":
		_draw_status_indicator()


func _draw_villager_sprite() -> bool:
	var texture: Texture2D = TEX_VILLAGER_FEMALE if villager_id % 2 == 0 else TEX_VILLAGER_MALE
	if texture == null:
		return false

	var row := _get_sprite_row()
	var frame := _get_sprite_frame()
	var src := Rect2(Vector2(float(frame) * VILLAGER_FRAME_SIZE.x, float(row) * VILLAGER_FRAME_SIZE.y), VILLAGER_FRAME_SIZE)
	var dst := Rect2(Vector2(-18.0, -38.0), Vector2(36.0, 36.0))
	var tint := _get_profession_tint()

	# Cópia escura deslocada 1px: contorno barato que destaca o habitante
	# contra planície clara ou água.
	draw_texture_rect_region(texture, Rect2(dst.position + Vector2(0.0, 1.0), dst.size), src, Color(0.05, 0.06, 0.08, 0.45))
	draw_texture_rect_region(texture, dst, src, tint)
	return true


func _draw_status_indicator() -> void:
	var origin := Vector2(0.0, -46.0)
	var color := _get_indicator_color()

	draw_circle(origin, 5.4, Color(0.05, 0.07, 0.09, 0.55))

	match status_indicator:
		"health":
			draw_line(origin + Vector2(-3.0, 0.0), origin + Vector2(3.0, 0.0), color, 2.0, true)
			draw_line(origin + Vector2(0.0, -3.0), origin + Vector2(0.0, 3.0), color, 2.0, true)
		"hunger":
			draw_colored_polygon(PackedVector2Array([
				origin + Vector2(-3.6, -2.8),
				origin + Vector2(3.6, -2.8),
				origin + Vector2(0.0, 3.4)
			]), color)
		"fear":
			draw_line(origin + Vector2(0.0, -3.4), origin + Vector2(0.0, 0.8), color, 2.0, true)
			draw_circle(origin + Vector2(0.0, 3.0), 1.2, color)
		"faith":
			draw_arc(origin, 3.6, 0.0, TAU, 18, color, 1.6, true)
			draw_circle(origin, 1.3, color)


func _get_indicator_color() -> Color:
	match status_indicator:
		"health":
			return Color(1.0, 0.42, 0.40, 0.95)
		"hunger":
			return Color(1.0, 0.76, 0.32, 0.95)
		"fear":
			return Color(1.0, 0.56, 0.28, 0.95)
		"faith":
			return Color(0.72, 0.88, 1.0, 0.95)
		_:
			return Color(0.90, 0.92, 0.88, 0.90)


func _get_sprite_row() -> int:
	var delta := target_position - position

	if delta.length_squared() <= 1.0:
		return 0

	if absf(delta.x) > absf(delta.y):
		return 2 if delta.x > 0.0 else 1

	return 0 if delta.y > 0.0 else 3


func _get_sprite_frame() -> int:
	if current_task == "idle" or current_task == "none":
		return 1

	return int((Time.get_ticks_msec() / 180 + villager_id) % 9)


func _get_profession_tint() -> Color:
	match profession:
		"Agricultor":
			return Color(0.88, 1.0, 0.82, 1.0)
		"Construtor":
			return Color(1.0, 0.88, 0.72, 1.0)
		"Explorador":
			return Color(0.78, 0.92, 1.0, 1.0)
		"Curandeiro":
			return Color(0.96, 0.84, 1.0, 1.0)
		"Guardião":
			return Color(0.86, 0.86, 0.90, 1.0)
		"Líder espiritual":
			return Color(0.90, 0.88, 1.0, 1.0)
		_:
			return Color(1.0, 1.0, 1.0, 1.0)


func _get_body_color() -> Color:
	match profession:
		"Agricultor":
			return Color(0.50, 0.67, 0.34, 1.0)
		"Construtor":
			return Color(0.69, 0.51, 0.30, 1.0)
		"Explorador":
			return Color(0.34, 0.55, 0.67, 1.0)
		"Curandeiro":
			return Color(0.65, 0.55, 0.82, 1.0)
		"Guardião":
			return Color(0.56, 0.56, 0.60, 1.0)
		"Líder espiritual":
			return Color(0.72, 0.66, 0.92, 1.0)
		_:
			return Color(0.56, 0.62, 0.52, 1.0)



func _get_culture_mark_color() -> Color:
	match belief_group:
		"devotees":
			return Color(0.62, 0.78, 1.0, 0.85)
		"caretakers":
			return Color(0.55, 0.86, 0.54, 0.85)
		"fearful":
			return Color(0.95, 0.55, 0.35, 0.85)
		"skeptics":
			return Color(0.74, 0.74, 0.78, 0.85)
		_:
			return Color(0.86, 0.82, 0.65, 0.75)


func _get_resource_color(resource_type: String) -> Color:
	match resource_type:
		"wood":
			return Color(0.37, 0.22, 0.10, 1.0)
		"food":
			return Color(0.82, 0.28, 0.18, 1.0)
		"stone":
			return Color(0.52, 0.54, 0.55, 1.0)
		_:
			return Color(0.9, 0.9, 0.8, 1.0)


func to_save_data() -> Dictionary:
	return {
		"id": villager_id,
		"name": villager_name,
		"age": age,
		"profession": profession,
		"trait": personality_trait,
		"coord": {"x": coord.x, "y": coord.y},
		"home_coord": {"x": home_coord.x, "y": home_coord.y},
		"visual_offset": {"x": visual_offset.x, "y": visual_offset.y},
		"needs": needs.to_save_data(),
		"faith": faith.to_save_data(),
		"memories": memories.to_save_data(),
		"carry_type": carry_type,
		"carry_amount": carry_amount,
		"speed": speed,
		"belief_group": belief_group,
		"belief_group_label": belief_group_label,
		"cultural_role": cultural_role,
		"cultural_saying": cultural_saying,
		"culture_revision_applied": culture_revision_applied
	}


func load_save_data(data: Dictionary) -> void:
	villager_id = int(data.get("id", villager_id))
	villager_name = str(data.get("name", villager_name))
	age = int(data.get("age", age))
	profession = str(data.get("profession", profession))
	personality_trait = str(data.get("trait", personality_trait))

	var coord_data: Dictionary = data.get("coord", {"x": coord.x, "y": coord.y})
	coord = Vector2i(int(coord_data.get("x", coord.x)), int(coord_data.get("y", coord.y)))

	var home_data: Dictionary = data.get("home_coord", {"x": home_coord.x, "y": home_coord.y})
	home_coord = Vector2i(int(home_data.get("x", home_coord.x)), int(home_data.get("y", home_coord.y)))

	var offset_data: Dictionary = data.get("visual_offset", {"x": visual_offset.x, "y": visual_offset.y})
	visual_offset = Vector2(float(offset_data.get("x", visual_offset.x)), float(offset_data.get("y", visual_offset.y)))

	var needs_data: Dictionary = data.get("needs", {})
	var faith_data: Dictionary = data.get("faith", {})
	var memories_data: Dictionary = data.get("memories", {})
	needs.load_save_data(needs_data)
	faith.load_save_data(faith_data)
	memories.load_save_data(memories_data)

	carry_type = str(data.get("carry_type", ""))
	carry_amount = maxi(0, int(data.get("carry_amount", 0)))
	speed = float(data.get("speed", speed))
	belief_group = str(data.get("belief_group", belief_group))
	belief_group_label = str(data.get("belief_group_label", belief_group_label))
	cultural_role = str(data.get("cultural_role", cultural_role))
	cultural_saying = str(data.get("cultural_saying", cultural_saying))
	culture_revision_applied = int(data.get("culture_revision_applied", culture_revision_applied))

	current_task = "none"
	task_label = "retomando a rotina"
	target_resource = null
	target_building = null
	target_coord = coord
	position = _coord_to_visual_position(coord)
	target_position = position
	decision_delay = randf_range(0.2, 0.9)
	queue_redraw()
