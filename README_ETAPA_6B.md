# SOPRO: O Mundo Recorda — Etapa 6B

## Objetivo

A Etapa 6B transforma a Cultura Viva em algo mais visível e legível para o jogador.

Esta entrega não adiciona novas simulações grandes. Ela melhora a experiência de leitura, feedback e segurança de interação para que o jogo pareça mais próprio, contemplativo e compreensível.

## O que entrou

- Painel próprio de **Diário do Mundo**.
- Painel próprio de **Cultura Viva**.
- Texto rico com seções, destaque e melhor leitura.
- Banner temporário quando eventos e mudanças culturais acontecem.
- Sistema visual de pulsos no mundo.
- Marcas culturais desenhadas sobre construções importantes.
- Feedback visual em eventos, memórias, milagres e alterações culturais.
- Confirmação antes de mudanças perigosas no terreno.
- Mais frases culturais em JSON.
- Mais pensamentos contextuais nos habitantes.
- Save versionado atualizado para versão 3.
- Arquivo JSON para configurar cores e limites de marcas visuais culturais.

## Arquivos principais criados

```text
scripts/ui/VisualFeedbackSystem.gd
data/culture/visual_traditions.json

README_ETAPA_6B.md
POLIMENTO_CULTURAL.md
CHANGELOG_ETAPA_6B.md
VALIDACAO_ETAPA_6B.md
PROMPT_CODEX_ETAPA_6B.md
PROMPT_CLAUDE_CODE_ETAPA_6B.md
```

## Arquivos principais alterados

```text
scenes/main/Main.tscn
scripts/core/Main.gd
scripts/ui/HUD.gd
scripts/agents/Villager.gd
scripts/save/SaveManager.gd
scripts/save/SaveMigrator.gd
data/culture/culture_rules.json
data/tutorial/tutorial_steps.json
project.godot
CONTEXTO_PROJETO_SOPRO.md
```

## Controles novos ou relevantes

```text
J — abrir Diário do Mundo
C — abrir Cultura Viva
S — salvar
L — carregar
E — forçar evento de teste
H — repetir tutorial atual
```

No HUD:

- **Diário** abre o painel maior de memória.
- **Cultura** abre o painel maior de cultura.
- Ao tentar abaixar/suavizar terreno perigoso, aparece aviso.
- Toque/click novamente na mesma célula para confirmar.

## Como testar

1. Abra o projeto no Godot 4.x.
2. Rode com **F5**.
3. Use chuva, cura, crescimento vegetal e moldagem de terreno.
4. Pressione **E** para forçar eventos.
5. Pressione **J** para abrir o Diário.
6. Pressione **C** para abrir Cultura Viva.
7. Tente usar **Baixar** sobre:
   - terra baixa;
   - terra molhada;
   - recurso natural;
   - célula com construção.
8. O jogo deve pedir confirmação antes de aplicar.
9. Salve com **S**.
10. Carregue com **L**.

## Resultado esperado

- O jogo continua funcionando como a Etapa 6A.
- O Diário não aparece mais apenas no painel lateral.
- Cultura tem leitura própria.
- Eventos geram banners.
- Mudanças culturais geram banners.
- Milagres criam pulsos visuais no mapa.
- Construções importantes exibem marcas culturais discretas.
- Abaixar/suavizar terreno perigoso exige segundo toque.
- Saves antigos da versão 2 são migrados para versão 3.

## Escopo controlado

Não foram adicionados:

- guerra religiosa;
- múltiplas aldeias;
- diplomacia;
- entidade rival;
- sistema familiar profundo;
- árvore tecnológica grande;
- assets externos.

Esses sistemas ficam para fases futuras.
