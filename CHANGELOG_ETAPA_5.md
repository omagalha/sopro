# CHANGELOG — SOPRO Etapa 5A

## Versão

Etapa 5A — Eventos Encadeáveis

## Resumo

Esta versão adiciona um sistema de eventos configurável por JSON, com eventos ativos, pendentes, respostas por milagres, efeitos contínuos, consequências por expiração e memória cultural.

## Novos arquivos

- `scripts/events/EventSystem.gd`
- `scripts/events/EventMarker.gd`
- `scripts/events/GameEventData.gd`
- `data/events/event_chains.json`
- `README_ETAPA_5.md`
- `EVENTOS_ENCADEADOS.md`

## Arquivos alterados

- `project.godot`
- `scenes/main/Main.tscn`
- `scripts/core/Main.gd`
- `scripts/ui/HUD.gd`
- `scripts/miracles/MiracleSystem.gd`
- `scripts/culture/WorldMemorySystem.gd`
- `scripts/weather/WeatherSystem.gd`
- `scripts/world/TerrainSystem.gd`
- `scripts/resources/ResourceManager.gd`
- `scripts/buildings/BuildingManager.gd`
- `scripts/agents/VillagerManager.gd`

## Validação feita no ambiente

- JSON de eventos carregado e validado.
- 23 eventos encontrados em `event_chains.json`.
- Referências internas de cadeias verificadas.
- Contagem simples de parênteses, colchetes e chaves nos scripts verificada.
- Cena principal contém o novo nó `EventSystem`.

## Limitação

O sandbox usado para empacotar o projeto não possui o binário do Godot instalado. Por isso, a validação de execução precisa ser feita abrindo o projeto no Godot 4.x e rodando com F5.
