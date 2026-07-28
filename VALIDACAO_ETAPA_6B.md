# Validação Técnica — Etapa 6B

## Validações feitas neste ambiente

- Estrutura de pastas conferida.
- Arquivos `.gd` verificados por checagem básica de parênteses, colchetes e chaves.
- Funções duplicadas verificadas de forma simples.
- JSONs validados com parser Python.
- Referências externas da cena `Main.tscn` conferidas.
- Projeto empacotado como `.zip`.

## Arquivos JSON validados

```text
data/buildings/buildings.json
data/culture/culture_rules.json
data/culture/visual_traditions.json
data/events/event_chains.json
data/powers/powers.json
data/tutorial/tutorial_steps.json
```

## Pontos que precisam ser testados no Godot

Este ambiente não possui o editor/binário da Godot instalado. Por isso, o teste real precisa ser feito no seu Godot 4.x.

Teste com **F5**:

1. Abrir o projeto.
2. Confirmar que a cena principal carrega.
3. Confirmar que HUD aparece.
4. Confirmar que habitantes continuam andando.
5. Confirmar que poderes funcionam.
6. Pressionar `J` e abrir Diário.
7. Pressionar `C` e abrir Cultura.
8. Pressionar `E` e observar banner de evento.
9. Usar chuva/cura/verde e observar pulsos.
10. Tentar abaixar terreno perigoso e confirmar segundo toque.
11. Salvar com `S`.
12. Carregar com `L`.

## Riscos técnicos restantes

- Algumas propriedades de UI podem variar entre versões menores da Godot 4.x.
- Sem rodar no editor, ainda pode haver ajuste fino de layout.
- O painel modal pode precisar de refinamento em telas muito pequenas.
- O feedback visual foi desenhado por código; se o mapa ficar muito cheio no futuro, será preciso reduzir quantidade/frequência.

## Critério de aprovação

A etapa está aprovada quando:

- o jogo abre sem erro;
- a Etapa 6A continua funcionando;
- Diário/Cultura aparecem em painéis próprios;
- banners aparecem;
- pulsos aparecem no mapa;
- confirmação destrutiva impede alterações acidentais;
- save/load continua funcionando.
