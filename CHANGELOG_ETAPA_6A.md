# Changelog — Etapa 6A

## Adicionado

- `SoproCultureSystem`.
- `culture_rules.json`.
- Painel de Cultura Viva.
- Botão `Cultura` no HUD.
- Atalho `C`.
- Perfil cultural salvo no save.
- Migração de save para versão 2.
- Grupos culturais em habitantes.
- Papéis culturais em habitantes.
- Frases culturais nos pensamentos dos habitantes.
- Cultura integrada ao Diário do Mundo.
- Tutorial com nova etapa de cultura.

## Alterado

- `Main.tscn` recebeu nó `CultureSystem`.
- `Main.gd` agora inicializa, salva, carrega e exibe Cultura Viva.
- `HUD.gd` recebeu novo label e botão de cultura.
- `Villager.gd` ganhou campos culturais.
- `VillagerManager.gd` agora distribui grupos de crença.
- `WorldMemorySystem.gd` agora registra `culture`.
- `SaveManager.gd` subiu para `CURRENT_SAVE_VERSION = 2`.
- `SaveMigrator.gd` migra saves antigos.

## Mantido

- Terreno moldável.
- Água e clima.
- Vegetação.
- Habitantes autônomos.
- Recursos.
- Construções.
- Eventos encadeáveis.
- Save/load.
- Tutorial.
- Diário.

## Não adicionado de propósito

- Guerra religiosa.
- Múltiplas comunidades.
- Sistema político.
- Idioma procedural.
- Árvores religiosas complexas.
- Cutscenes.

Esses sistemas aumentariam demais o escopo neste momento.
