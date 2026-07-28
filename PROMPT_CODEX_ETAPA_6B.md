# Prompt para Codex — Validar e Ajustar Etapa 6B de SOPRO

Você está trabalhando no projeto Godot 4.x **SOPRO: O Mundo Recorda**.

## Contexto

O projeto é um god game 2D/isométrico responsivo, mobile-first em paisagem, sobre uma divindade silenciosa que molda o mundo e observa uma aldeia transformar suas ações em cultura.

A Etapa 6B adicionou:

- `scripts/ui/VisualFeedbackSystem.gd`
- painel grande de Diário no HUD;
- painel grande de Cultura;
- banners temporários;
- pulsos visuais no mundo;
- marcas culturais em construções;
- confirmação para ações destrutivas no terreno;
- save versionado 3.

## Objetivo

Abrir o projeto no Godot 4.x, rodar com F5 e corrigir erros de sintaxe/runtime sem alterar o escopo de design.

## Restrições

- Não adicionar assets externos.
- Não substituir a arquitetura por um script gigante.
- Não remover sistemas da Etapa 6A.
- Não criar guerra religiosa, múltiplas aldeias ou novos biomas.
- Corrigir apenas problemas necessários para a Etapa 6B funcionar.

## Arquivos mais importantes

```text
scenes/main/Main.tscn
scripts/core/Main.gd
scripts/ui/HUD.gd
scripts/ui/VisualFeedbackSystem.gd
scripts/save/SaveManager.gd
scripts/save/SaveMigrator.gd
scripts/agents/Villager.gd
data/culture/culture_rules.json
data/culture/visual_traditions.json
data/tutorial/tutorial_steps.json
```

## Testes de aceite

1. A cena principal carrega.
2. HUD aparece.
3. Botões de poder funcionam.
4. Habitantes continuam se movendo.
5. `J` abre o Diário.
6. `C` abre Cultura.
7. `E` força evento e mostra banner.
8. Poderes geram pulsos visuais.
9. Baixar/suavizar terreno perigoso pede confirmação.
10. Segundo toque confirma.
11. `S` salva.
12. `L` carrega.
13. Save antigo versão 2 migra para versão 3.

## Saída esperada

- Corrigir arquivos diretamente.
- Explicar brevemente quais erros encontrou.
- Não adicionar sistemas fora do escopo.
