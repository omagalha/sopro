# Changelog — Etapa 6B

## Adicionado

- `SoproVisualFeedbackSystem`.
- Nó `VisualFeedbackSystem` dentro de `World`.
- Painel grande de Diário.
- Painel grande de Cultura Viva.
- Banners temporários para eventos e mudanças culturais.
- Pulsos visuais em milagres, eventos e memórias.
- Marcas culturais sobre depósito, poço, plantação e santuário.
- Confirmação visual para ações perigosas no terreno.
- `data/culture/visual_traditions.json`.
- Mais frases culturais em `culture_rules.json`.
- Pensamentos adicionais por grupo cultural em `Villager.gd`.
- Migração de save da versão 2 para versão 3.

## Alterado

- `HUD.gd` agora gerencia painéis modais e texto rico.
- `Main.gd` agora controla confirmação destrutiva antes de aplicar certos poderes.
- `Main.tscn` recebeu um sistema visual novo.
- `SaveManager.gd` agora usa `CURRENT_SAVE_VERSION = 3`.
- `SaveMigrator.gd` recebeu `_migrate_v2_to_v3`.
- Tutorial atualizado para mencionar confirmação e diário ampliado.
- `project.godot` atualizado para Etapa 6B.

## Mantido

- Terreno moldável.
- Habitantes autônomos.
- Recursos.
- Construções.
- Água.
- Clima.
- Vegetação.
- Milagres.
- Memória do Mundo.
- Eventos encadeáveis.
- Cultura Viva.
- Save/load.
- Tutorial.

## Fora do escopo

- Conflitos religiosos.
- Entidade rival.
- Múltiplas comunidades.
- Novos biomas.
- Nova progressão de eras.
