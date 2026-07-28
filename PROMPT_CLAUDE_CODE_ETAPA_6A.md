# Prompt para Claude Code — Auditoria Técnica da Etapa 6A

Você está em um projeto Godot 4.x/GDScript chamado `SOPRO: O Mundo Recorda`.

## Arquitetura atual

- `Main.gd` orquestra sistemas.
- `TerrainSystem` mantém grid de terreno.
- `TerrainView` renderiza ilha isométrica.
- `WaterSystem`, `WeatherSystem`, `VegetationSystem` simulam natureza.
- `VillagerManager` instancia e coordena habitantes.
- `Villager` representa habitantes autônomos.
- `BuildingManager` controla casas, depósito, plantação, poço e santuário.
- `MiracleSystem` aplica poderes.
- `EventSystem` controla eventos encadeáveis.
- `WorldMemorySystem` registra ações e eventos.
- `SaveManager` salva/carrega JSON versionado.
- `TutorialSystem` controla onboarding.
- `HUD` cria interface por código.

## Novidade da Etapa 6A

Foi adicionado `SoproCultureSystem`, que transforma a memória do mundo em cultura:

- aspecto dominante;
- tom cultural;
- símbolo;
- doutrina;
- ritual;
- feriado;
- tabu;
- grupos de crença;
- papéis culturais;
- frases dos habitantes.

## Arquivos principais

- `scripts/culture/CultureSystem.gd`
- `data/culture/culture_rules.json`
- `scripts/agents/Villager.gd`
- `scripts/agents/VillagerManager.gd`
- `scripts/ui/HUD.gd`
- `scripts/core/Main.gd`
- `scripts/save/SaveManager.gd`
- `scripts/save/SaveMigrator.gd`
- `scenes/main/Main.tscn`

## O que verificar

1. Tipagem GDScript 4.x.
2. Sinais conectados corretamente.
3. Ordem de inicialização.
4. Loops de sinal entre `CultureSystem` e `WorldMemorySystem`.
5. Compatibilidade de save versionado.
6. JSON válido e acessado corretamente.
7. Possíveis erros de `null`.
8. Regressões na Etapa 5B.
9. Responsividade do HUD após novo botão.
10. Performance: cultura não pode recalcular pesado demais.

## Restrições

- Não adicionar guerra religiosa ainda.
- Não adicionar múltiplas aldeias.
- Não adicionar assets externos.
- Não mudar a arquitetura base.
- Não remover comentários úteis.
- Não transformar dados configuráveis em hardcode.

## Critérios de qualidade

- Código simples.
- Funções pequenas quando possível.
- Baixo acoplamento.
- Save/load confiável.
- Cultura legível para o jogador.
- Fácil expansão por JSON.

## Entrega esperada

1. Corrija erros reais.
2. Informe arquivos alterados.
3. Liste testes manuais no Godot.
4. Não invente funcionalidades fora do escopo.
