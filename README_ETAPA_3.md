# SOPRO: O Mundo Recorda — Etapa 3

## Objetivo

Esta etapa adiciona o primeiro sistema vivo da natureza:

- Ciclo de dia e noite.
- Clima dinâmico.
- Chuva natural.
- Seca.
- Água acumulando nas células do terreno.
- Água escorrendo para áreas mais baixas de forma simplificada.
- Alagamento.
- Vegetação crescendo ou secando conforme água, solo e clima.
- Três novos poderes divinos: Chuva, Crescimento Vegetal e Cura.
- Equilíbrio natural no HUD.
- Confiança, temor e dúvida no HUD.
- Primeira versão da Memória do Mundo.
- Dados de balanceamento dos poderes em JSON.

## O que continua funcionando da Etapa 2

- Ilha isométrica.
- Câmera com pan e zoom.
- Terreno moldável: elevar, abaixar e suavizar.
- 22 habitantes autônomos.
- Casas e depósito.
- Recursos: madeira, alimento e pedra.
- Coleta e entrega de recursos.
- Inspeção de habitantes, recursos, construções e terreno.
- HUD responsivo.

## Arquivos criados

```text
scripts/
  core/
    DataLoader.gd
    SimulationClock.gd

  weather/
    DayNightSystem.gd
    WeatherSystem.gd

  world/
    WaterSystem.gd
    VegetationSystem.gd

  miracles/
    RainPower.gd
    GrowthPower.gd
    HealPower.gd

  culture/
    WorldMemorySystem.gd

data/
  powers/
    powers.json
```

## Arquivos alterados

```text
project.godot
scenes/main/Main.tscn

scripts/core/
  Main.gd
  GameState.gd

scripts/world/
  TerrainCell.gd
  TerrainSystem.gd
  TerrainView.gd

scripts/miracles/
  MiracleSystem.gd
  TerrainMoldPower.gd

scripts/agents/
  Villager.gd
  VillagerManager.gd
  NeedsComponent.gd
  FaithComponent.gd

scripts/resources/
  ResourceManager.gd

scripts/ui/
  HUD.gd
```

## Como rodar

1. Abra o Godot 4.x.
2. Clique em **Import**.
3. Selecione a pasta `sopro_etapa_3`.
4. Abra o projeto.
5. Rode com **F5**.

## Controles no computador

- **1:** Câmera.
- **2:** Elevar terreno.
- **3:** Abaixar terreno.
- **4:** Suavizar terreno.
- **5:** Chuva.
- **6:** Crescimento vegetal.
- **7:** Cura.
- **Mouse esquerdo no modo Câmera:** selecionar/inspecionar.
- **Mouse esquerdo com poder ativo:** aplicar poder.
- **Botão direito ou botão do meio:** mover câmera.
- **Roda do mouse:** zoom.

## Controles mobile

- **Modo Câmera:** arrastar com um dedo move a câmera.
- **Modo de poder:** pressionar e arrastar aplica o poder.
- **Pinça:** zoom.
- Interface pensada para tela em modo paisagem.

## Teste 1 — Dia e noite

1. Rode o jogo por alguns minutos.
2. Observe o contador no HUD.
3. Veja a iluminação mudar gradualmente.

Resultado esperado:

- O HUD mostra dia e hora.
- A tela escurece suavemente à noite.
- O jogo continua funcionando durante a noite.

## Teste 2 — Chuva e água

1. Selecione **Chuva**.
2. Clique várias vezes em uma área de planície.
3. Inspecione o terreno no modo Câmera.

Resultado esperado:

- A célula mostra mais água.
- Algumas regiões baixas podem ficar alagadas.
- O Equilíbrio Natural muda.
- A Memória do Mundo começa a associar sua presença à água.

## Teste 3 — Crescimento vegetal

1. Selecione **Verde**.
2. Use o poder em uma área seca ou de planície.
3. Espere alguns segundos.

Resultado esperado:

- A vegetação aumenta.
- Algumas áreas podem virar floresta.
- Novos recursos naturais podem aparecer.
- A fertilidade melhora ao redor do local.

## Teste 4 — Cura

1. Deixe os habitantes perderem um pouco de saúde por fome, seca ou alagamento.
2. Selecione **Cura**.
3. Use próximo a habitantes feridos.

Resultado esperado:

- Habitantes próximos recuperam saúde.
- A fé individual desses habitantes aumenta.
- A confiança geral do povo aumenta.
- A Memória registra a cura.

## Teste 5 — Consequências

1. Use chuva muitas vezes na mesma região.
2. Inspecione o terreno.
3. Observe recursos e habitantes próximos.

Resultado esperado:

- Excesso de água causa alagamento.
- Recursos em área alagada podem desaparecer.
- Habitantes em áreas alagadas sofrem estresse.
- O poder não é apenas benefício imediato.

## Critério de conclusão

A Etapa 3 está concluída quando:

- O terreno reage à chuva.
- A água se acumula e escoa.
- A seca prejudica água/vegetação.
- O crescimento vegetal restaura áreas.
- A cura funciona em habitantes próximos.
- O HUD mostra clima, tempo, equilíbrio, confiança e memória.
- Habitantes continuam coletando e sobrevivendo como na Etapa 2.

## O que NÃO entrou nesta etapa

Ainda não foram adicionados:

- Cinco eventos dinâmicos completos.
- Santuário.
- Construção de plantação, poço e santuário.
- Save/load.
- Tutorial integrado.
- Cultura procedural profunda.
- Entidade rival.

Esses sistemas entram nas próximas etapas para manter o projeto controlado.
