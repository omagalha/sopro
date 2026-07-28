# Save/Load e Diário do Mundo — Arquitetura da Etapa 5B

## Visão geral

O save foi construído como um sistema centralizado, mas não monolítico.

O `SaveManager` não conhece todos os detalhes internos do jogo. Ele pede para a cena principal coletar os dados, grava o JSON em `user://` e depois entrega o dicionário de volta para restauração.

Cada sistema sabe salvar e carregar a si mesmo por meio de dois métodos:

```gdscript
func to_save_data() -> Dictionary
func load_save_data(data: Dictionary) -> void
```

Isso mantém o projeto expansível. Quando um novo sistema for criado, ele só precisa implementar esses dois métodos e ser incluído em `Main.collect_save_data()` e `Main.load_save_data()`.

## Arquivos adicionados

```text
scripts/save/
  SaveManager.gd
  SaveMigrator.gd

scripts/tutorial/
  TutorialSystem.gd

data/tutorial/
  tutorial_steps.json
```

## Arquivos alterados

```text
scripts/core/Main.gd
scripts/core/GameState.gd
scripts/core/SimulationClock.gd

scripts/world/TerrainCell.gd
scripts/world/TerrainSystem.gd
scripts/world/WaterSystem.gd
scripts/world/VegetationSystem.gd

scripts/weather/WeatherSystem.gd

scripts/resources/ResourceNode.gd
scripts/resources/ResourceManager.gd

scripts/buildings/Building.gd
scripts/buildings/BuildingManager.gd

scripts/agents/Villager.gd
scripts/agents/VillagerManager.gd
scripts/agents/NeedsComponent.gd
scripts/agents/FaithComponent.gd
scripts/agents/MemoryComponent.gd

scripts/culture/WorldMemorySystem.gd
scripts/events/EventSystem.gd
scripts/miracles/MiracleSystem.gd
scripts/ui/HUD.gd

scenes/main/Main.tscn
project.godot
```

## Estrutura do JSON

O save principal tem esta forma:

```json
{
  "project": "SOPRO: O Mundo Recorda",
  "stage": "Etapa 5B",
  "save_version": 1,
  "saved_at_unix": 0,
  "slot": "autosave",
  "game_state": {},
  "clock": {},
  "terrain": {},
  "water": {},
  "weather": {},
  "vegetation": {},
  "resources": {},
  "buildings": {},
  "villagers": {},
  "world_memory": {},
  "events": {},
  "miracles": {},
  "tutorial": {},
  "camera": {}
}
```

## O que é salvo

### Estado geral

- Essência.
- População.
- Equilíbrio natural.
- Confiança.
- Temor.
- Dúvida.
- Dia.
- Hora.
- Clima atual.

### Relógio

- Dia.
- Hora.
- Acumulador interno.
- Velocidade do tempo.

### Terreno

Cada célula salva:

- Coordenada.
- Altura.
- Bioma.
- Se é terra.
- Água.
- Fertilidade.
- Vegetação.
- Saúde do solo.

### Água e vegetação

São salvos os acumuladores internos. O estado real da água e vegetação fica nas células do terreno.

### Clima

- Clima atual.
- Tempo restante.
- Chuvas locais.
- Intensidade, raio e posição das chuvas locais.

### Recursos

- Estoque global de madeira, alimento e pedra.
- Nós de recurso existentes no mundo.
- Quantidade restante de cada nó.

### Construções

- Tipo.
- Nome visual.
- Coordenada.
- Estado.
- Progresso de obra.
- Progresso de produção.
- Cooldown.
- Capacidade.

### Habitantes

- ID.
- Nome.
- Idade.
- Profissão.
- Traço.
- Coordenada.
- Casa.
- Fome.
- Energia.
- Saúde.
- Fé.
- Memórias individuais.
- Recurso carregado.

A tarefa atual não é salva de propósito. Ao carregar, o habitante volta a decidir o que fazer. Isso evita bugs como tentar entregar recurso em uma construção que foi removida, procurar um alvo inexistente ou continuar uma rota inválida.

### Memória do Mundo

- Registros históricos.
- Contadores de ação.
- Título atual da divindade.

### Eventos

- Eventos ativos.
- Tempo restante de cada evento ativo.
- Eventos pendentes.
- Cooldowns.
- Timeline do Diário.

Isso é importante porque uma tragédia não deve sumir quando o jogador fecha o jogo.

### Tutorial

- Passo atual.
- Conclusão.
- Tempo acumulado.
- Flags de progresso.

## SaveMigrator

O `SaveMigrator` existe para futuras versões.

Quando o jogo chegar, por exemplo, na versão de save 2, ele poderá converter saves antigos sem quebrar o progresso do jogador.

Exemplo futuro:

```gdscript
match version:
    1:
        result["new_system"] = {}
        version = 2
        result["save_version"] = 2
```

## Diário do Mundo

O Diário ainda não é um sistema visual separado. Ele é exibido pelo painel de inspeção do HUD.

Ele combina:

- Título divino atual.
- Resumo cultural.
- Últimas memórias.
- Cadeias de eventos.
- Estado atual da aldeia.

No futuro, o Diário deve virar uma interface própria com abas:

- Crônicas.
- Crenças.
- Tragédias.
- Milagres.
- Linhagens.
- Ruínas.
- Doutrinas.

## Como adicionar um novo sistema ao save

1. No script do sistema, implemente:

```gdscript
func to_save_data() -> Dictionary:
    return {
        "minha_variavel": minha_variavel
    }

func load_save_data(data: Dictionary) -> void:
    minha_variavel = data.get("minha_variavel", minha_variavel)
```

2. Em `Main.collect_save_data()`, adicione:

```gdscript
"meu_sistema": meu_sistema.to_save_data()
```

3. Em `Main.load_save_data(data)`, adicione:

```gdscript
var meu_sistema_data: Dictionary = data.get("meu_sistema", {})
meu_sistema.load_save_data(meu_sistema_data)
```

4. Se o sistema for obrigatório para saves antigos, atualize `SaveMigrator.gd`.

## Regra de ouro

Não salve referências diretas de nós, como `target_resource`, `target_building` ou objetos Godot. Salve IDs, tipos, coordenadas e dados simples. Ao carregar, reconstrua o mundo.
