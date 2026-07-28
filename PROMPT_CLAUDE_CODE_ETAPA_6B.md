# Prompt para Claude Code — Revisão Técnica da Etapa 6B

Você está no projeto Godot 4.x **SOPRO: O Mundo Recorda**.

## Arquitetura atual

O projeto é dividido em sistemas:

```text
scripts/core
scripts/world
scripts/agents
scripts/resources
scripts/buildings
scripts/weather
scripts/miracles
scripts/events
scripts/culture
scripts/save
scripts/tutorial
scripts/ui
```

A Etapa 6B adicionou uma camada de apresentação cultural e segurança de interação:

- `SoproVisualFeedbackSystem` desenha feedback no mundo.
- `SoproHUD` gerencia painéis modais de Diário/Cultura.
- `SoproMain` coordena confirmação destrutiva e montagem de BBCode.
- `SoproSaveMigrator` migra saves para versão 3.

## Objetivo técnico

Executar o projeto no Godot 4.x, encontrar erros de compilação/runtime e aplicar correções mínimas.

## Cuidados

- Não transformar sistemas em singletons globais.
- Não mover lógica de simulação para HUD.
- HUD pode exibir estado, mas não deve decidir simulação.
- VisualFeedbackSystem deve desenhar apenas feedback derivado do estado.
- Main pode orquestrar sistemas, mas não deve absorver IA/cultura/eventos.
- Manter save/load compatível com saves da versão 2.

## Fluxo esperado

1. Abrir `project.godot`.
2. Rodar `scenes/main/Main.tscn`.
3. Validar `_ready()` em `Main.gd`.
4. Validar criação do HUD.
5. Validar conexão de sinais:
   - eventos → HUD/feedback;
   - cultura → HUD/feedback;
   - milagres → eventos/feedback;
   - tutorial → HUD.
6. Validar `RichTextLabel` e painéis modais.
7. Validar `VisualFeedbackSystem._draw()`.
8. Validar confirmação destrutiva.
9. Validar save/load e migração.

## Critérios de qualidade

- Sem erros no console.
- Sem chamadas nulas.
- Sem perda de funcionamento das etapas anteriores.
- Código claro e separado por responsabilidade.
- Nenhum asset externo.
- Nenhuma feature fora do escopo.

## Arquivos a revisar primeiro

```text
scripts/core/Main.gd
scripts/ui/HUD.gd
scripts/ui/VisualFeedbackSystem.gd
scenes/main/Main.tscn
scripts/save/SaveManager.gd
scripts/save/SaveMigrator.gd
```

## Entrega

Após corrigir, informe:

- erros encontrados;
- arquivos alterados;
- como testar;
- riscos restantes.
