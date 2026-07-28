# SOPRO: O Mundo Recorda — Etapa 2

Protótipo em Godot 4.x com habitantes autônomos e recursos básicos.

## Objetivo da etapa

Fazer a primeira aldeia parecer viva sem microgerenciamento.

Nesta etapa, o jogador observa habitantes que:
- caminham pela ilha;
- sentem fome, cansaço e perda de saúde;
- escolhem tarefas simples por prioridade;
- coletam madeira, alimento e pedra;
- levam recursos ao depósito;
- comem quando estão com fome;
- descansam nas casas;
- podem ser inspecionados com toque/clique curto.

## O que foi adicionado

- 22 habitantes iniciais.
- Nome, idade, profissão, personalidade, fé básica e memória individual.
- Necessidades: fome, energia e saúde.
- IA simples por prioridade.
- Recursos do mundo:
  - madeira;
  - alimento;
  - pedra.
- Estoque global no depósito.
- Construções iniciais:
  - depósito;
  - casas.
- Painel de inspeção para:
  - habitantes;
  - construções;
  - recursos;
  - terreno.
- HUD com:
  - Essência;
  - população;
  - recursos;
  - poder ativo;
  - mensagem contextual.

## Como rodar

1. Abra o Godot 4.x.
2. Clique em Import.
3. Selecione a pasta `sopro_etapa_2`.
4. Abra o projeto.
5. Rode a cena principal com F5.

## Controles no computador

- Modo Câmera:
  - clique curto: inspeciona habitante, construção, recurso ou terreno;
  - arrastar: move a câmera.
- Botão direito ou botão do meio:
  - move a câmera.
- Roda do mouse:
  - zoom.
- Modo Elevar/Abaixar/Suavizar:
  - botão esquerdo pressionado e arrastado molda o terreno.

## Controles mobile

- Modo Câmera:
  - toque curto: inspeciona;
  - arrastar: move a câmera.
- Pinça com dois dedos:
  - zoom.
- Modo Elevar/Abaixar/Suavizar:
  - pressionar e arrastar molda o terreno.

## Como testar

### Teste 1 — Aldeia viva

1. Rode o projeto.
2. Não clique em nada por 30 segundos.
3. Observe os habitantes caminhando, coletando e voltando ao depósito.

Resultado esperado:
- a população aparece no HUD;
- os recursos do depósito mudam com o tempo;
- habitantes se movimentam sem ordens diretas.

### Teste 2 — Inspeção

1. Deixe o poder em `Câmera`.
2. Clique em um habitante.
3. Clique em uma árvore/recurso.
4. Clique em uma casa ou depósito.
5. Clique no terreno.

Resultado esperado:
- o painel direito mostra informações diferentes para cada alvo;
- habitantes mostram nome, idade, profissão, necessidade, personalidade, crença e pensamento.

### Teste 3 — Terreno continua funcionando

1. Troque para `Elevar`.
2. Eleve algumas células.
3. Troque para `Abaixar`.
4. Abaixe outras células.
5. Troque para `Suavizar`.

Resultado esperado:
- o terreno da Etapa 1 ainda funciona;
- a Essência continua diminuindo;
- construções e recursos acompanham a altura visual quando o terreno muda.

## Limitações intencionais

Esta etapa ainda não possui:
- chuva;
- seca;
- água fluindo;
- plantações funcionais;
- santuário;
- fé coletiva;
- Memória do Mundo;
- save/load.

A movimentação dos habitantes ainda é em linha reta. Navegação por grid com obstáculos entra depois, quando água e terreno passarem a bloquear rotas.

## Critério de conclusão

A etapa está concluída quando:
- 15 a 40 habitantes aparecem;
- eles agem sozinhos;
- coletam recursos;
- levam recursos ao depósito;
- comem;
- descansam;
- podem ser inspecionados;
- o terreno moldável da Etapa 1 continua funcionando.
