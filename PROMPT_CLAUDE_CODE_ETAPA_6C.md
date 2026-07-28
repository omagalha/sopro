# Prompt para Claude Code — SOPRO Etapa 6C

Atue como programador sênior Godot 4.x/GDScript.

## Projeto

`SOPRO: O Mundo Recorda` é um god game sistêmico com:

- terreno isométrico 2D;
- habitantes autônomos;
- recursos e construções;
- clima, água e vegetação;
- milagres;
- eventos encadeáveis;
- memória do mundo;
- cultura viva;
- save/load versionado;
- UI mobile-first em landscape.

## Estado atual

A Etapa 6C integra assets do lote 6 em `res://art/sopro_assets/` e corrige problemas de estabilidade.

## Pontos críticos corrigidos

- Save atômico via arquivo `.tmp` e `DirAccess.rename_absolute`.
- Recusa de save com versão maior que `CURRENT_SAVE_VERSION`.
- Timeout de evento agenda apenas `timeout_chains`.
- `_emit_queue_changed()` usa assinatura para evitar spam por frame.
- `on_divine_action()` não retorna dentro do loop de eventos ativos.
- Pendentes usam `attempts` e `max_attempts`.

## Tarefa

Auditar, executar e corrigir apenas problemas reais de runtime/import no Godot.

## Arquivos de maior risco

```text
scripts/world/TerrainView.gd
scripts/buildings/Building.gd
scripts/resources/ResourceNode.gd
scripts/agents/Villager.gd
scripts/ui/HUD.gd
scripts/events/EventSystem.gd
scripts/save/SaveManager.gd
scripts/save/SaveMigrator.gd
```

## Critérios de qualidade

- Sem assets faltando.
- Sem erro de parse GDScript.
- Sem erro de preload.
- Sem dependência de Godot 3.
- Sem sistema novo fora do escopo.
- Sem remover documentação.
- Sem remover fallback procedural.
- Manter compatibilidade com saves antigos via migrador.
- Manter dados configuráveis por JSON/Resources quando possível.

## Testes manuais obrigatórios

1. F5 abre o jogo.
2. Terreno aparece texturizado.
3. Habitantes aparecem como sprites.
4. Botões mostram ícones.
5. Eventos podem ser forçados com E.
6. Save com S.
7. Load com L.
8. Diário com J.
9. Cultura com C.
10. Confirmar que evento expirado não gera duas cadeias.
