# SOPRO: O Mundo Recorda — Etapa 5A

## Tema da etapa

Esta etapa adiciona o primeiro sistema de **eventos encadeáveis** do protótipo.

A ideia é simples: um acontecimento não termina sozinho. Ele pode virar outro acontecimento, deixar uma consequência social, abrir um pedido coletivo ou mudar a memória cultural da aldeia.

Exemplo:

```text
Seca leve → solo rachado → murmúrios de fome → juramento do celeiro ou migração
```

O objetivo não é criar muitos eventos isolados. O objetivo é criar um sistema onde o mundo pareça lembrar e reagir.

---

## O que foi adicionado

- Sistema `SoproEventSystem`.
- Marcadores visuais de evento no mundo.
- Configuração de eventos por JSON.
- Eventos ativos com tempo de duração.
- Eventos pendentes que aparecem depois de alguns segundos.
- Eventos com efeitos contínuos.
- Eventos que expiram e geram consequências.
- Eventos que podem ser respondidos com milagres.
- Eventos que podem encadear novas crises, rituais ou mudanças culturais.
- Registro dos eventos na Memória do Mundo.
- HUD mostrando evento ativo, tempo restante e eventos pendentes.
- Inspeção de marcadores de evento no modo Câmera.
- Tecla de debug para forçar evento.

---

## Cadeias criadas

### Cadeia da Seca

```text
Vento Sem Orvalho
  → Solo Rachado
      → Murmúrios de Fome
          → Juramento do Celeiro
          → Sombras na Trilha
```

Também pode gerar:

```text
Pedido de Chuva
  → Rito das Águas
```

### Cadeia da Água Alta

```text
Água Subindo
  → Febre da Água Parada
      → Dia dos Ausentes
      → Círculo dos Curandeiros
```

Também pode gerar:

```text
História da Passagem de Pedra
```

### Cadeia do Fogo

```text
Fagulha na Mata
  → Incêndio na Floresta
      → Jardim de Cinzas
      → Sombras na Trilha
```

### Cadeia da Febre

```text
Sussurro de Febre
  → Acampamento dos Doentes
      → Dependência do Milagre
      → Dia dos Ausentes
```

Se o jogador cura rapidamente, pode virar:

```text
Círculo dos Curandeiros
```

### Cadeia das Ruínas

```text
Pedra Antiga Exposta
  → Discussão do Relicário
      → Nascimento de um Profeta
      → Círculo dos Céticos
```

---

## Como os eventos funcionam

Cada evento pode ter:

- `triggers`: condições para começar.
- `effects`: efeitos aplicados quando começa.
- `ongoing_effects`: efeitos repetidos enquanto está ativo.
- `responses`: reações possíveis do jogador usando poderes.
- `chains`: eventos que podem surgir depois.
- `timeout_effects`: consequências se o jogador não responder.
- `timeout_chains`: eventos que surgem quando o evento expira.
- `cooldown`: tempo antes de poder aparecer de novo.
- `weight`: peso para sorteio dinâmico.

Os eventos ficam no arquivo:

```text
res://data/events/event_chains.json
```

---

## Arquivos novos

```text
scripts/events/
  EventSystem.gd
  EventMarker.gd
  GameEventData.gd

data/events/
  event_chains.json
```

---

## Arquivos alterados

```text
project.godot
scenes/main/Main.tscn

scripts/core/Main.gd
scripts/ui/HUD.gd

scripts/miracles/MiracleSystem.gd
scripts/culture/WorldMemorySystem.gd

scripts/weather/WeatherSystem.gd
scripts/world/TerrainSystem.gd

scripts/resources/ResourceManager.gd
scripts/buildings/BuildingManager.gd

scripts/agents/VillagerManager.gd
```

---

## Controles

### Computador

```text
1 — Câmera
2 — Elevar terreno
3 — Abaixar terreno
4 — Suavizar terreno
5 — Chuva
6 — Crescimento vegetal
7 — Cura
8 — Sinalizar Casa
9 — Sinalizar Plantação
0 — Sinalizar Poço
Q — Sinalizar Santuário
E — Forçar evento aleatório para teste
```

### Mobile

- Botões do HUD para selecionar poderes.
- Toque no modo Câmera seleciona habitantes, recursos, construções, terreno ou eventos.
- Toque com poder ativo aplica o poder.
- Pinça controla zoom.
- Projeto pensado para modo paisagem.

---

## Como testar rápido

1. Abra o projeto no Godot 4.x.
2. Rode com F5.
3. Espere alguns segundos ou pressione `E`.
4. Quando um evento aparecer, clique no marcador no modo Câmera.
5. Leia a descrição.
6. Deixe o evento terminar sozinho para ver a consequência.
7. Pressione `E` mais vezes para testar outras cadeias.
8. Use poderes perto do marcador para tentar responder.

Exemplos de resposta:

- Evento de seca: use Chuva perto do marcador.
- Evento de doença: use Cura perto do marcador.
- Evento de incêndio/floresta: use Chuva ou Crescimento.
- Evento de enchente: use Abaixar ou Suavizar terreno.
- Evento de ruína: use Suavizar ou Elevar terreno perto do marcador.

---

## Como validar se a etapa está funcionando

A etapa está funcionando se:

- Eventos aparecem sozinhos após algum tempo.
- A tecla `E` força eventos elegíveis.
- Marcadores aparecem no mundo.
- O HUD mostra evento ativo e tempo restante.
- Eventos expiram e geram novos eventos.
- Usar poderes perto do evento pode resolver ou alterar a cadeia.
- A Memória do Mundo registra os acontecimentos.
- Recursos, fé, saúde, água, clima e vegetação mudam como consequência.

---

## O que ainda não entrou

Ainda não entrou nesta etapa:

- Save/load.
- Tutorial integrado.
- Tela de histórico completa.
- Interface avançada de decisão.
- Sistema de notícias/anais da aldeia.
- Balanceamento final.

Esses sistemas devem entrar na Etapa 5B.

---

## Próxima etapa recomendada

### Etapa 5B — Save/Load, Tutorial e Diário do Mundo

Objetivo:

- Salvar e carregar mundo, habitantes, construções, recursos, clima, fé, memória e eventos.
- Criar tutorial curto integrado.
- Criar um painel simples de histórico dos últimos acontecimentos.
- Preparar o projeto para sessões de teste maiores.

