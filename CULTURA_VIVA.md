# Guia — Cultura Viva

## Ideia central

A Cultura Viva é o sistema que interpreta a Memória do Mundo.

Ela observa:

- ações divinas;
- obras da aldeia;
- rituais;
- eventos;
- confiança;
- temor;
- dúvida;
- equilíbrio natural;
- saúde social dos habitantes.

Com isso, gera um perfil cultural.

## Perfil cultural

O perfil cultural atual contém:

```text
divine_title
aspect
aspect_label
tone
tone_label
symbol
symbol_glyph
doctrine
ritual_name
holiday_name
taboo
teaching
dependency
factions
sayings
```

## Aspecto dominante

O aspecto dominante responde à pergunta:

> Que tipo de presença a aldeia acha que governa o mundo?

### Aspectos disponíveis

| Aspecto | Surge quando |
|---|---|
| `water` | chuva, poços, seca, enchentes |
| `green` | crescimento vegetal, plantações, floresta |
| `healing` | cura, doença, cuidado |
| `earth` | moldagem de terreno, caminhos, colinas |
| `shelter` | casas, abrigo, construções |
| `ritual` | santuário, rituais, ruínas, memória |
| `silence` | pouca resposta divina, dúvida, medo |

## Tom cultural

O tom responde à pergunta:

> A aldeia fala do Sopro com gratidão, medo, dúvida ou equilíbrio?

### Tons disponíveis

| Tom | Condição típica |
|---|---|
| `gratidao` | confiança alta e pouco medo |
| `temor` | temor maior que confiança |
| `duvida` | dúvida maior que confiança |
| `harmonia` | confiança e equilíbrio natural altos |
| `sobrevivencia` | equilíbrio natural muito baixo |
| `equilibrio` | estado intermediário |

## Grupos de crença

Cada habitante recebe um grupo cultural:

| Grupo | Perfil |
|---|---|
| `devotees` | alta fé, devotos, líderes espirituais |
| `caretakers` | zeladores práticos, agricultores, curandeiros, guardiões |
| `fearful` | pessoas marcadas por medo e presságio |
| `skeptics` | céticos, curiosos desconfiados, baixa fé |
| `wanderers` | maioria comum ainda sem posição forte |

## Papéis culturais

O sistema também cria um papel para cada habitante, por exemplo:

- voz do santuário;
- guardião de rito;
- zelador das águas;
- zelador das sementes;
- mão de cuidado;
- medidor de caminhos;
- testemunha cética;
- vigia de presságio;
- contador de memórias.

Esses papéis ainda são textuais, mas já preparam espaço para futuras mecânicas sociais.

## Frases culturais

O arquivo `data/culture/culture_rules.json` possui frases por aspecto e tom.

Exemplo:

```json
"water": {
  "sayings": [
    "O poço fala baixo, mas sustenta muitos.",
    "A chuva que salva também testa a aldeia."
  ]
}
```

Habitantes passam a repetir essas frases quando são inspecionados.

## Como criar um novo aspecto cultural

1. Abra `data/culture/culture_rules.json`.
2. Copie um bloco dentro de `aspects`.
3. Crie um novo ID, por exemplo `stars`.
4. Adicione:
   - `label`;
   - `glyph`;
   - `symbols`;
   - `rituals`;
   - `holidays`;
   - `doctrines`;
   - `teachings`;
   - `taboos`;
   - `sayings`.
5. Depois edite `CultureSystem.gd`, função `_choose_dominant_aspect`, para pontuar esse novo aspecto.

## Como equilibrar cultura

A cultura não deve mudar a cada clique. Ela deve parecer uma interpretação social.

Boa regra:

- 1 ação isolada: rumor.
- 3 ações parecidas: padrão percebido.
- 6 ações parecidas: identidade cultural.
- 10+ ações parecidas: doutrina forte.

No protótipo, a cultura recalcula a cada poucos segundos, mas só registra uma grande virada quando o aspecto/tom muda.
