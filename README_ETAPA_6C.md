# SOPRO: O Mundo Recorda — Etapa 6C

## Objetivo

Esta etapa é uma correção de base e uma integração visual.

Ela não adiciona uma nova era, nova facção ou novo sistema grande. O foco é estabilizar o que já existe antes de avançar para balanceamento e sessões longas.

## O que foi corrigido

### Save/load

- O save agora é escrito de forma mais segura:
  - grava primeiro em `user://sopro_autosave.save.json.tmp`;
  - fecha o arquivo temporário;
  - renomeia o temporário para o save definitivo.
- Se a finalização falhar, o save anterior é preservado.
- Saves de versões futuras agora são recusados com mensagem clara.
- Versão atual do save: `4`.

### Eventos encadeáveis

- Evento que termina por tempo agora usa apenas `timeout_chains`.
- `chains` não é mais disparado junto com `timeout_chains`.
- `_emit_queue_changed()` não emite sinal repetido a cada frame quando nada mudou.
- `on_divine_action()` não interrompe mais o loop após responder o primeiro evento encontrado.
- Eventos pendentes agora têm limite de tentativas.
- Eventos pendentes que não conseguem iniciar são descartados de forma registrada no histórico, em vez de reciclar infinitamente.

## O que foi integrado visualmente

O pacote `sopro assets lote6.zip` foi incorporado ao projeto em:

```text
res://art/sopro_assets/
```

Foram ligados ao jogo:

- tiles isométricos de terreno;
- tiles de água/solo/vegetação;
- sprites de árvores, pedras e comida;
- sprites de construções;
- folha LPC para aldeões;
- ícones Kenney nos botões do HUD.

O desenho procedural antigo continua como fallback. Se alguma textura não carregar, o jogo ainda deve desenhar formas simples.

## Áudio

Os arquivos de áudio do lote foram copiados para o projeto, mas não foram ligados ao gameplay nesta etapa.

Motivo: a origem/licença do áudio aparece como pendente em `CREDITOS.md`. Antes de publicação real, confirmar autoria e licença.

## Como testar

1. Abra o projeto no Godot 4.x.
2. Rode com **F5**.
3. Confirme que o terreno não aparece mais apenas como losangos planos.
4. Confirme que recursos, aldeões e construções aparecem como sprites.
5. Use poderes com as teclas:
   - `1`: câmera
   - `2`: elevar
   - `3`: abaixar
   - `4`: suavizar
   - `5`: chuva
   - `6`: crescimento vegetal
   - `7`: cura
   - `8`: casa
   - `9`: plantação
   - `0`: poço
   - `Q`: santuário
6. Pressione `E` algumas vezes para forçar eventos.
7. Deixe eventos expirarem e veja se não há duplicação estranha de cadeia.
8. Pressione `S` para salvar.
9. Altere o mundo.
10. Pressione `L` para carregar.

## Teste específico do save atômico

No editor, o caminho real do save fica em `user://sopro_autosave.save.json`.

O comportamento esperado é:

- o arquivo definitivo só muda depois que o temporário foi escrito;
- se o temporário não puder ser finalizado, o save anterior continua existindo;
- saves de versão maior que 4 mostram erro claro em vez de tentar carregar.

## Teste específico dos eventos

Use `E` repetidas vezes e observe:

- eventos ativos não devem fazer o HUD receber atualização visual infinita sem mudança;
- eventos pendentes não devem ficar eternamente reaparecendo;
- eventos por timeout não devem disparar duas famílias de cadeia ao mesmo tempo.

## Arquivos principais alterados

```text
scripts/save/SaveManager.gd
scripts/save/SaveMigrator.gd
scripts/events/EventSystem.gd
scripts/world/TerrainView.gd
scripts/buildings/Building.gd
scripts/resources/ResourceNode.gd
scripts/agents/Villager.gd
scripts/ui/HUD.gd
scripts/core/Main.gd
data/events/event_chains.json
project.godot
```

## Próxima etapa recomendada

Etapa 7A — balanceamento, performance e teste de sessão longa.

Não recomendo adicionar novas grandes mecânicas antes de rodar sessões de 15 a 30 minutos e ajustar:

- fome;
- produção;
- custo de Essência;
- frequência de eventos;
- crescimento vegetal;
- geração de água;
- número de habitantes;
- impacto cultural das tragédias.
