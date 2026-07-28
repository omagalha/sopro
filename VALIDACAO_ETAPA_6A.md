# Validação Técnica — Etapa 6A

## Validação feita no sandbox

Como o ambiente não possui o binário do Godot, não foi possível rodar o jogo no editor.

Foi validado:

- existência dos recursos externos referenciados em `Main.tscn`;
- JSON válido em todos os arquivos `data/**/*.json`;
- estrutura básica dos scripts GDScript;
- empacotamento completo do projeto;
- presença dos arquivos novos e alterados;
- integração textual entre Main, HUD, Save, Tutorial, Villagers e Culture.

## Pontos que precisam ser testados no Godot

1. Abrir o projeto.
2. Rodar com `F5`.
3. Conferir se `CultureSystem` inicializa sem erro.
4. Pressionar `C`.
5. Clicar em habitantes e verificar campos culturais.
6. Usar poderes até a cultura mudar.
7. Salvar e carregar.
8. Verificar se o perfil cultural permanece.

## Teste de regressão

Confirmar que continuam funcionando:

- câmera;
- zoom;
- moldagem de terreno;
- chuva;
- crescimento vegetal;
- cura;
- construções;
- coleta de recursos;
- plantações;
- poços;
- rituais;
- eventos encadeáveis;
- diário;
- tutorial;
- save/load.

## Possíveis pontos de ajuste

- Se a cultura mudar rápido demais, aumente `evaluation_interval` em `data/culture/culture_rules.json`.
- Se o sistema registrar tradições demais no Diário, aumente `min_records_for_culture_record`.
- Se grupos ficarem muito extremos, ajuste `_choose_culture_group()` em `VillagerManager.gd`.
