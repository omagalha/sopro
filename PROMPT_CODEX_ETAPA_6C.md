# Prompt para Codex — SOPRO Etapa 6C

Você está trabalhando no projeto Godot 4.x `SOPRO: O Mundo Recorda`.

## Contexto

O projeto é um god game mobile/PC em paisagem, com terreno isométrico, habitantes autônomos, eventos encadeáveis, save/load, diário e cultura viva.

A Etapa 6C corrigiu save/eventos e integrou o lote de assets em:

```text
res://art/sopro_assets/
```

## Objetivo do trabalho

Validar e ajustar a integração visual sem mudar o escopo do jogo.

## Arquivos principais

```text
scripts/world/TerrainView.gd
scripts/buildings/Building.gd
scripts/resources/ResourceNode.gd
scripts/agents/Villager.gd
scripts/ui/HUD.gd
scripts/save/SaveManager.gd
scripts/save/SaveMigrator.gd
scripts/events/EventSystem.gd
```

## Restrições

- Não remover fallback procedural.
- Não adicionar novos sistemas grandes.
- Não adicionar assets externos.
- Não transformar o projeto em 3D.
- Não quebrar save versão 4.
- Manter Godot 4.x/GDScript.
- Manter mobile em paisagem.

## Tarefas recomendadas

1. Abrir projeto no Godot.
2. Rodar com F5.
3. Corrigir erros de import/preload se aparecerem.
4. Ajustar offsets dos sprites se ficarem desalinhados.
5. Testar salvar/carregar.
6. Testar eventos com E.
7. Verificar se HUD continua responsivo.

## Critérios de aceite

- Projeto roda sem erro.
- Terreno usa sprites.
- Habitantes usam sprites.
- Recursos e construções usam sprites.
- Save/load funciona.
- Evento por timeout não dispara chains duplicadas.
- Eventos pendentes têm limite de tentativas.
- UI não atualiza desnecessariamente por frame.
