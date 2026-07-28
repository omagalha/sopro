# Changelog — Etapa 5B

## Adicionado

- Sistema `SoproSaveManager`.
- Sistema `SoproSaveMigrator`.
- Sistema `SoproTutorialSystem`.
- Arquivo `data/tutorial/tutorial_steps.json`.
- Save/load em JSON.
- Versionamento de save.
- Botões utilitários no HUD.
- Atalhos S, L, J, H e E.
- Diário do Mundo.
- Persistência de eventos ativos, pendentes e timeline.
- Persistência de terreno, habitantes, recursos, construções, clima, memória e câmera.

## Alterado

- `Main.gd` agora centraliza coleta e restauração do estado.
- `HUD.gd` agora possui botões de Salvar, Carregar, Diário, Ajuda e Evento.
- `WorldMemorySystem.gd` agora gera texto de diário e salva registros.
- `EventSystem.gd` agora salva eventos ativos, pendentes, cooldowns e histórico.
- `Villager.gd` restaura atributos e reinicia decisão autônoma após load.
- `Building.gd` restaura progresso, produção e cooldown.
- `ResourceManager.gd` restaura recursos naturais e estoque.
- `WeatherSystem.gd` restaura chuvas locais.
- `TerrainSystem.gd` restaura todas as células do mapa.

## Correções

- Botões utilitários não ficam mais marcados como botões de poder.
- Eventos ativos recriam seus marcadores após carregar.
- Dicionários com coordenadas são convertidos manualmente para `Vector2i` ao carregar.
- O Diário inclui a timeline das cadeias de eventos, não apenas memórias soltas.

## Decisões de design

- O jogo continua mesmo com tragédias.
- Tragédias e cadeias pendentes persistem no save.
- A divindade continua silenciosa; a narrativa vem do mundo, das memórias e das reações do povo.
- Tarefas temporárias dos habitantes não são salvas. Eles retomam a rotina ao carregar.

## Ainda pendente

- Menu principal.
- Múltiplos slots de save.
- Confirmação antes de carregar por cima da sessão atual.
- Interface dedicada para o Diário.
- Aba cultural com rituais e nomes da divindade.
- Teste no editor Godot real.
