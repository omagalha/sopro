# SOPRO: O Mundo Recorda — Etapa 4

## Objetivo

Esta etapa transforma a aldeia em um sistema mais legível e produtivo.

A partir de agora, os habitantes não apenas coletam recursos. Eles também:

- Constroem obras.
- Cuidam de plantações.
- Usam poços para aliviar períodos secos.
- Participam de rituais no santuário.
- Ajudam a gerar Essência sem depender somente de milagres.
- Criam novas memórias culturais a partir da rotina da aldeia.

O foco continua sendo pequeno: uma ilha, uma aldeia, poucos sistemas fortes e testáveis.

## O que entrou nesta etapa

- Plantação funcional.
- Poço funcional.
- Santuário funcional.
- Sistema de obras com progresso.
- Casas novas via sinal de construção.
- Construções com custo em madeira, alimento e pedra.
- Habitantes com nova IA de trabalho:
  - construir;
  - cuidar da plantação;
  - puxar água do poço;
  - realizar ritual;
  - continuar coletando, comendo e descansando.
- Produção de alimento por plantação.
- Irrigação local por poço.
- Geração de Essência por ritual.
- Capacidade populacional baseada em casas.
- Chegada gradual de novos habitantes se houver casa, comida, saúde e confiança.
- HUD com resumo da aldeia.
- Botões mobile para sinalizar novas construções.
- Memória do Mundo ampliada para registrar obras, plantações, poços, santuários e rituais.

## Correções herdadas

- Corrigido erro no sistema de cura da Etapa 3.
  - O método `get_villagers_near_coord()` usava uma variável inexistente.
  - Agora ele calcula distância usando `villager.coord`.
- Construções agora bloqueiam células para evitar que recursos naturais apareçam em cima delas.
- Poderes de construção são de uso único por toque/clique, evitando criar várias obras ao arrastar sem querer.

## O que continua funcionando das etapas anteriores

- Ilha isométrica.
- Câmera com pan e zoom.
- Controles responsivos para PC e mobile.
- Terreno moldável: elevar, abaixar e suavizar.
- Água simplificada reagindo à altura.
- Chuva, seca e ciclo de dia/noite.
- Vegetação crescendo e secando.
- 22 habitantes autônomos iniciais.
- Recursos naturais: madeira, alimento e pedra.
- Coleta e entrega no depósito.
- Inspeção de habitantes, recursos, construções e terreno.
- Fé individual.
- Confiança, temor e dúvida.
- Memória do Mundo básica.

## Arquivos criados

```text
data/
  buildings/
    buildings.json
```

## Arquivos alterados

```text
project.godot

scripts/core/
  Main.gd

scripts/buildings/
  Building.gd
  BuildingManager.gd

scripts/resources/
  ResourceManager.gd

scripts/agents/
  Villager.gd
  VillagerBrain.gd
  VillagerManager.gd

scripts/miracles/
  MiracleSystem.gd

scripts/culture/
  WorldMemorySystem.gd

scripts/ui/
  HUD.gd
```

## Como rodar

1. Abra o Godot 4.x.
2. Clique em **Import**.
3. Selecione a pasta `sopro_etapa_4`.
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
- **8:** Sinalizar Casa.
- **9:** Sinalizar Plantação.
- **0:** Sinalizar Poço.
- **Q:** Sinalizar Santuário.
- **Mouse esquerdo no modo Câmera:** selecionar/inspecionar.
- **Mouse esquerdo com poder ativo:** aplicar poder ou sinal.
- **Botão direito ou botão do meio:** mover câmera.
- **Roda do mouse:** zoom.

## Controles mobile

- **Modo Câmera:** arrastar com um dedo move a câmera.
- **Modo de poder:** pressionar e arrastar aplica o poder.
- **Modo de construção:** um toque sinaliza uma obra.
- **Pinça:** zoom.
- Interface pensada para tela em modo paisagem.

## Teste 1 — Obras iniciais

1. Rode o jogo.
2. Observe a aldeia perto do depósito.
3. Procure o poço e o santuário em construção.
4. Deixe os habitantes trabalharem por 1 a 3 minutos.

Resultado esperado:

- Construtores e outros habitantes começam a trabalhar nas obras.
- A barra de progresso aparece sobre a obra.
- Quando a construção termina, o HUD muda.
- A Memória do Mundo registra a conclusão.

## Teste 2 — Criar nova obra

1. Selecione **Casa**, **Plant.**, **Poço** ou **Santuário** no HUD.
2. Clique/toque em uma terra livre.
3. Observe os recursos.

Resultado esperado:

- Se houver recursos suficientes, uma obra aparece.
- Madeira, alimento ou pedra são consumidos.
- Habitantes podem trabalhar nela.
- Se faltar recurso, o HUD explica o problema.

## Teste 3 — Plantação

1. Aguarde um agricultor trabalhar na plantação.
2. Inspecione a plantação.
3. Use chuva ou poço para manter a terra úmida.

Resultado esperado:

- O progresso da colheita aumenta.
- Quando chega a 100%, alimento é adicionado ao depósito.
- Solo seco ou alagado reduz a eficiência.

## Teste 4 — Poço

1. Espere o poço ficar pronto.
2. Aguarde seca ou baixo alimento.
3. Observe habitantes usando o poço.
4. Inspecione o terreno ao redor.

Resultado esperado:

- O poço adiciona água a células próximas.
- O poço entra em recarga por alguns segundos.
- A Memória registra que a aldeia encontrou água escondida.

## Teste 5 — Santuário e rituais

1. Espere o santuário ficar pronto.
2. Aguarde habitantes devotos, líderes espirituais ou curandeiros visitarem o santuário.
3. Observe a Essência.

Resultado esperado:

- Um ritual gera Essência.
- A confiança tende a aumentar.
- A dúvida tende a cair um pouco.
- A Memória registra o ritual.
- O título divino pode mudar com o tempo.

## Teste 6 — População e casas

1. Verifique o HUD: `População atual/capacidade`.
2. Construa uma nova casa.
3. Mantenha alimento, confiança e saúde em bons níveis.

Resultado esperado:

- A capacidade populacional aumenta.
- Com tempo e boas condições, um novo habitante pode chegar.
- O limite do protótipo é 40 habitantes.

## Teste 7 — Compatibilidade com etapas anteriores

1. Use Elevar, Abaixar e Suavizar.
2. Use Chuva, Verde e Cura.
3. Inspecione habitantes, construções, recursos e terreno.

Resultado esperado:

- A câmera continua funcionando.
- O terreno continua moldável.
- A água continua reagindo.
- Os habitantes continuam coletando, comendo e descansando.
- A Cura agora encontra habitantes próximos corretamente.

## Critério de conclusão

A Etapa 4 está concluída quando:

- A aldeia possui casas, depósito, plantação, poço e santuário.
- Pelo menos uma obra é concluída por habitantes.
- Uma plantação gera alimento.
- Um poço irriga terra próxima.
- Um ritual gera Essência.
- O HUD mostra população, capacidade e obras.
- A Memória do Mundo registra cultura e rotina da aldeia.
- Os sistemas antigos continuam funcionando.

## Ainda fora do escopo

Ainda não foram implementados nesta etapa:

- Save/load.
- Eventos dinâmicos completos.
- Ruínas exploráveis.
- Entidade rival.
- Famílias detalhadas.
- Religiões rivais.
- Sistema completo de eras.

## Próxima etapa recomendada

A próxima etapa deve ser:

**Etapa 5 — Eventos Dinâmicos, Tutorial e Save/Load**

Objetivo:

- Criar eventos jogáveis de seca, doença, incêndio, pedido coletivo e descoberta de ruína.
- Criar tutorial integrado.
- Criar save/load com versionamento.
- Preparar o protótipo para uma sessão completa de 15 minutos.
