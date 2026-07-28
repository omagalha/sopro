# Changelog — Etapa 6C

## Tipo de entrega

Correção de estabilidade + integração visual.

## Adicionado

- Integração de sprites do lote 6 no terreno.
- Integração de sprites do lote 6 nas construções.
- Integração de sprites do lote 6 nos recursos.
- Integração de sprites LPC nos aldeões.
- Ícones Kenney nos botões do HUD.
- `asset_state` no save.
- Documentação específica dos assets integrados.
- Documentação específica das correções de save/eventos.

## Alterado

- `SaveManager.gd` agora usa escrita temporária antes de renomear o save.
- `SaveMigrator.gd` agora recusa save de versão futura.
- Versão do save passou para `4`.
- `EventSystem.gd` agora limita tentativas de eventos pendentes.
- `EventSystem.gd` reduziu emissão repetitiva de atualização de fila.
- `EventSystem.gd` separou consequência de timeout de consequência genérica.
- `TerrainView.gd` agora desenha texturas com fallback procedural.
- `Building.gd` agora usa sprites com fallback procedural.
- `ResourceNode.gd` agora usa sprites com fallback procedural.
- `Villager.gd` agora desenha aldeões com spritesheet LPC.
- `HUD.gd` agora usa ícones nos botões principais.
- `project.godot` atualizado para Etapa 6C.

## Corrigido

- Save truncado em caso de falha durante escrita.
- Save de versão futura carregando silenciosamente.
- Timeout de evento encadeando caminhos duplicados.
- Event queue emitindo sinal sem mudança real.
- Resposta divina parando cedo no loop de eventos ativos.
- Eventos pendentes reciclando infinitamente.
