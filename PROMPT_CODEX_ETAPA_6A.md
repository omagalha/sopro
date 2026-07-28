# Prompt para Codex — Revisar Etapa 6A de SOPRO

Você está trabalhando no projeto Godot 4.x `SOPRO: O Mundo Recorda`.

## Contexto

O jogo é um god game de simulação em 2D isométrico. O jogador não controla habitantes diretamente. Ele altera o mundo com poderes, e a aldeia autônoma interpreta essas ações como sinais divinos.

A Etapa 6A adicionou Cultura Viva.

## Objetivo da revisão

Verificar e corrigir possíveis erros de integração entre:

- `scripts/culture/CultureSystem.gd`
- `scripts/culture/WorldMemorySystem.gd`
- `scripts/core/Main.gd`
- `scripts/ui/HUD.gd`
- `scripts/agents/Villager.gd`
- `scripts/agents/VillagerManager.gd`
- `scripts/save/SaveManager.gd`
- `scripts/save/SaveMigrator.gd`
- `scripts/tutorial/TutorialSystem.gd`
- `scenes/main/Main.tscn`
- `data/culture/culture_rules.json`
- `data/tutorial/tutorial_steps.json`

## Restrições

- Não reescreva o projeto inteiro.
- Não adicione sistemas novos fora da Etapa 6A.
- Não use assets externos.
- Não transforme o projeto em 3D.
- Mantenha Godot 4.x e GDScript.
- Preserve o save/load existente.
- Preserve os eventos encadeáveis da Etapa 5A.
- Preserve o tutorial da Etapa 5B.

## Critérios de aceite

O projeto deve:

1. abrir no Godot 4.x sem erro de parse;
2. rodar com F5;
3. mostrar botão Cultura no HUD;
4. abrir painel de Cultura com tecla C;
5. salvar e carregar perfil cultural;
6. mostrar grupo cultural e papel cultural ao selecionar habitante;
7. manter terreno, recursos, construções, eventos e diário funcionando.

## Tarefa

Faça uma revisão técnica, corrija erros reais e explique cada alteração feita.
