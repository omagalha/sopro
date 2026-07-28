# Guia — Polimento Cultural da Etapa 6B

## Visão

A Cultura Viva agora tem três formas de aparecer para o jogador:

1. **Texto estruturado** no painel de Cultura.
2. **Diário do Mundo** com memória e eventos.
3. **Feedback visual** no mapa.

A intenção é evitar que a cultura pareça apenas um número escondido.

## Sistema visual

Arquivo principal:

```text
scripts/ui/VisualFeedbackSystem.gd
```

Cena:

```text
World/VisualFeedbackSystem
```

Responsabilidades:

- desenhar pulsos temporários no mundo;
- marcar eventos iniciados;
- marcar memórias ocasionais;
- desenhar sinais culturais sobre construções;
- mostrar marcador de confirmação destrutiva;
- pedir ao HUD que exiba banners.

## Regras visuais configuráveis

Arquivo:

```text
data/culture/visual_traditions.json
```

Exemplo:

```json
{
  "settings": {
    "max_tradition_marks": 12
  },
  "colors": {
    "water": "#5CB8FFFF",
    "green": "#76F27AFF",
    "healing": "#E6B3FFFF"
  }
}
```

### O que pode ser alterado sem mexer em código

- Limite de marcas culturais.
- Cores de pulsos.
- Cores de aspectos culturais.
- Descrições de significado.

## Aspectos visuais

| Aspecto | Marca visual |
|---|---|
| water | ondas |
| green | folhas |
| healing | cruz simples |
| earth | triângulo de pedra |
| ritual | círculo |
| silence | três pontos |
| shelter | telhado/casa simples |

## Confirmação destrutiva

Arquivo principal:

```text
scripts/core/Main.gd
```

A confirmação é exigida ao usar:

- **Baixar terreno** em terra baixa;
- **Baixar terreno** em terra muito molhada;
- **Baixar terreno** sobre recurso ou construção;
- **Suavizar terreno** perto de recurso ou construção.

O primeiro toque apenas avisa. O segundo toque na mesma célula, dentro de uma janela curta, confirma.

## Diário melhorado

Arquivo principal:

```text
scripts/ui/HUD.gd
```

O HUD agora cria um painel grande com `RichTextLabel`.

O Diário mostra:

- estado atual;
- título divino;
- última memória;
- memórias recentes;
- eventos ativos/pendentes;
- timeline de cadeias;
- leitura cultural resumida.

## Cultura melhorada

O painel de Cultura mostra:

- título divino;
- aspecto dominante;
- tom cultural;
- símbolo;
- ritual principal;
- feriado;
- doutrina;
- ensinamento;
- tabu;
- dependência do milagre;
- grupos de crença;
- histórico cultural.

## Como expandir

Para adicionar um novo aspecto cultural no futuro:

1. Adicione o aspecto em `data/culture/culture_rules.json`.
2. Adicione uma cor em `data/culture/visual_traditions.json`.
3. Adicione desenho do símbolo em `_draw_aspect_glyph()` no `VisualFeedbackSystem.gd`.
4. Adicione frases culturais para que habitantes falem sobre ele.

## Regra de design

Não transforme cultura em uma tela de estatísticas.

Sempre que adicionar um número, tente adicionar também:

- uma fala;
- uma cor;
- um símbolo;
- um ritual;
- uma consequência no comportamento.
