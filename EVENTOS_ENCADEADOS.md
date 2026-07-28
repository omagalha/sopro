# SOPRO — Guia de Eventos Encadeáveis

Este documento explica como criar novos eventos para o sistema da Etapa 5A.

O arquivo principal é:

```text
res://data/events/event_chains.json
```

---

## Estrutura mínima de um evento

```json
{
  "meu_evento": {
    "title": "Título do Evento",
    "description": "Texto curto mostrado ao jogador.",
    "memory_text": "Texto registrado na Memória do Mundo.",
    "chain": "drought",
    "family": "drought",
    "marker": "drought",
    "location": "plain",
    "severity": 1,
    "duration": 16.0,
    "cooldown": 48.0,
    "weight": 1.0,
    "random_entry": true,
    "triggers": {
      "min_day": 1
    },
    "effects": [],
    "ongoing_effects": [],
    "responses": [],
    "chains": [],
    "timeout_effects": [],
    "timeout_chains": []
  }
}
```

---

## Campos principais

### `title`

Nome do evento.

### `description`

Descrição curta para o HUD.

### `memory_text`

Texto que entra na Memória do Mundo quando o evento começa.

### `chain`

Cadeia narrativa/sistêmica.

Exemplos:

```text
drought
flood
fire
sickness
memory
faith
```

### `family`

Grupo de exclusividade. Por padrão, eventos da mesma família evitam acontecer ao mesmo tempo.

### `marker`

Visual do marcador.

Exemplos:

```text
drought
flood
fire
sickness
ruin
prayer
spirit
```

### `location`

Como escolher o local do evento.

Valores suportados:

```text
random_land
driest
wettest
forest
plain
farm
well
shrine
storage
village
```

### `severity`

Gravidade visual e textual. Use de 1 a 4 no protótipo.

### `duration`

Tempo em segundos até o evento expirar.

### `cooldown`

Tempo em segundos antes do mesmo evento poder aparecer de novo.

### `weight`

Peso no sorteio aleatório.

### `random_entry`

Se `true`, o evento pode começar sozinho.

### `chain_only`

Se `true`, o evento só começa quando outro evento o agendar.

---

## Triggers disponíveis

```json
{
  "min_day": 1,
  "max_day": 99,
  "min_nature_balance": 40,
  "max_nature_balance": 70,
  "min_trust": 20,
  "max_trust": 80,
  "min_fear": 10,
  "max_fear": 90,
  "min_doubt": 10,
  "max_doubt": 90,
  "min_dry_ratio": 0.12,
  "max_dry_ratio": 0.30,
  "min_flooded_ratio": 0.08,
  "max_flooded_ratio": 0.20,
  "min_population": 10,
  "max_population": 50,
  "min_wood": 5,
  "max_wood": 80,
  "min_food": 5,
  "max_food": 80,
  "min_stone": 5,
  "max_stone": 80,
  "required_building": "shrine",
  "weather": "drought",
  "not_weather": "rain"
}
```

Também existe:

```json
{
  "min_action_count": {
    "rain": 3,
    "heal": 2,
    "terrain": 4
  }
}
```

Isso permite eventos baseados na forma como o jogador age.

---

## Effects disponíveis

### Mudar confiança, temor e dúvida

```json
{
  "type": "trust",
  "trust": 1.5,
  "fear": 0.0,
  "doubt": -0.5
}
```

### Mudar Essência

```json
{
  "type": "essence",
  "amount": 8
}
```

### Mudar clima

```json
{
  "type": "weather",
  "id": "drought",
  "duration": 18
}
```

Também aceita:

```text
rain
local_rain
blessing_rain
clear
drought
```

### Água em área

```json
{
  "type": "water_area",
  "radius": 4,
  "amount": 0.15
}
```

### Água no mundo inteiro

```json
{
  "type": "water_global",
  "amount": -0.1
}
```

Valor negativo evapora água.

### Vegetação em área

```json
{
  "type": "vegetation_area",
  "radius": 4,
  "amount": 0.12,
  "fertility": 0.04
}
```

### Recursos no depósito

```json
{
  "type": "resource_delta",
  "values": {
    "wood": -5,
    "food": 10,
    "stone": 0
  }
}
```

### Gerar recurso no mapa

```json
{
  "type": "spawn_resource",
  "resource": "food",
  "count": 4,
  "radius": 5,
  "amount_min": 2,
  "amount_max": 6
}
```

### Alterar saúde da população

```json
{
  "type": "population_health",
  "amount": -5,
  "chance": 0.4,
  "reason": "A doença deixou marcas."
}
```

Com raio:

```json
{
  "type": "population_health",
  "amount": -8,
  "chance": 0.6,
  "radius": 5,
  "reason": "A enchente adoeceu os moradores próximos."
}
```

### Alterar fé da população

```json
{
  "type": "population_faith",
  "amount": 4,
  "chance": 0.7,
  "reason": "O povo viu um sinal."
}
```

### Fazer todos lembrarem

```json
{
  "type": "remember_all",
  "text": "A aldeia passou a contar essa história à noite.",
  "chance": 0.75
}
```

### Gerar novos habitantes

```json
{
  "type": "spawn_migrants",
  "count": 2,
  "reason": "foram atraídos por histórias da aldeia"
}
```

### Registrar memória

```json
{
  "type": "memory",
  "source": "village",
  "action": "event",
  "text": "A aldeia deu nome a este dia."
}
```

`source` pode ser:

```text
village
divine
```

---

## Responses

Eventos podem reagir aos poderes do jogador.

Exemplo:

```json
{
  "actions": ["rain"],
  "radius": 5,
  "resolve_text": "A chuva respondeu antes que a terra quebrasse.",
  "effects": [
    {
      "type": "trust",
      "trust": 2,
      "fear": 0,
      "doubt": -1
    }
  ],
  "chains": [
    {
      "id": "water_rite",
      "probability": 0.7,
      "delay_min": 8,
      "delay_max": 16
    }
  ]
}
```

`actions` pode usar o ID do poder:

```text
rain
heal
growth
raise
lower
smooth
```

Ou o tipo de memória enviado pelo poder:

```text
terrain
rain
growth
heal
build
```

---

## Chains

Um evento pode agendar outro:

```json
{
  "id": "hungry_murmurs",
  "probability": 0.7,
  "delay_min": 8,
  "delay_max": 15,
  "conditions": {
    "max_food": 20
  }
}
```

Se `conditions` falhar, a cadeia não continua por esse caminho.

---

## Timeout

Se o jogador não responder, o evento aplica `timeout_effects` e agenda `timeout_chains`.

```json
"timeout_effects": [
  {
    "type": "trust",
    "trust": -2,
    "fear": 1,
    "doubt": 1
  }
],
"timeout_chains": [
  {
    "id": "mourning_day",
    "probability": 0.5,
    "delay_min": 5,
    "delay_max": 12
  }
]
```

---

## Boa regra de design

Todo evento deve responder a uma pergunta:

> "Esse acontecimento cria uma decisão interessante ou uma consequência memorável?"

Se a resposta for não, ele provavelmente é só ruído.

