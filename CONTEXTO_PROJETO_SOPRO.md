# Contexto do Projeto — SOPRO: O Mundo Recorda

## Estado atual

Etapa atual: **6C — Correções de Base e Integração Visual**.

O projeto é um god game original em Godot 4.x/GDScript, com foco em administrar uma civilização autônoma e moldar um mundo vivo. O jogador é uma entidade silenciosa que age por terreno, clima, cura, vegetação e sinais.

## Plataforma

- PC.
- Mobile responsivo.
- Orientação mobile: paisagem/landscape.

## Sistemas implementados

### Mundo e terreno

- Ilha isométrica em grid.
- Altura por célula.
- Moldagem: elevar, abaixar e suavizar.
- Terreno agora usa sprites isométricos do lote 6 com fallback procedural.

### Água, clima e vegetação

- Chuva.
- Seca.
- Água acumulada e fluxo simplificado por altura.
- Vegetação crescendo/secando.
- Equilíbrio natural.

### Habitantes

- Habitantes autônomos.
- Nome, idade, profissão, traço, fé, memória, fome, energia e saúde.
- IA por prioridade.
- Sprites LPC integrados com fallback.

### Recursos

- Madeira.
- Alimento.
- Pedra.
- Recursos coletáveis no mapa com sprites.

### Construções

- Casa.
- Depósito.
- Plantação.
- Poço.
- Santuário.
- Obras com progresso.
- Construções agora usam sprites do lote 6.

### Milagres e sinais

- Câmera.
- Elevar terreno.
- Abaixar terreno.
- Suavizar terreno.
- Chuva.
- Crescimento vegetal.
- Cura.
- Sinalizar casa.
- Sinalizar plantação.
- Sinalizar poço.
- Sinalizar santuário.

### Eventos encadeáveis

- 23 eventos configurados em JSON.
- Eventos ativos.
- Eventos pendentes.
- Timeout.
- Respostas por poderes.
- Cadeias de seca, água alta, fogo, febre e ruínas.
- Limite de tentativas para eventos pendentes.
- Eventos descartados entram no histórico como `dropped`.

### Memória e cultura

- Memória do Mundo registra ações e eventos.
- Cultura Viva interpreta padrões da divindade.
- Títulos divinos.
- Aspectos culturais.
- Tons culturais.
- Doutrinas, rituais, feriados e tabus.
- Grupos culturais entre habitantes.

### UI

- HUD responsivo.
- Ícones integrados nos botões.
- Diário do Mundo.
- Painel de Cultura.
- Mensagens e banners.
- Confirmação de ações destrutivas.

### Save/load

- Save JSON em `user://`.
- Versão atual: 4.
- Migração de saves antigos.
- Recusa de save de versão futura.
- Escrita mais segura por arquivo temporário e renomeação.

## Sistemas ainda pendentes

- Teste real prolongado no Godot.
- Balanceamento fino.
- Performance mobile.
- Sons integrados.
- Animações mais refinadas.
- Entidades rivais.
- Conflitos religiosos.
- Múltiplas comunidades.
- Publicação Android/PC.

## Bugs conhecidos ou riscos

- O projeto ainda precisa ser testado no editor Godot, pois o ambiente de geração não possui binário Godot.
- Offsets de alguns sprites podem precisar de ajuste visual.
- Licenças de alguns assets precisam ser confirmadas antes de publicação.
- Áudio foi copiado, mas não ligado ao jogo por pendência de origem/licença.
- O sistema de água é simplificado e ainda não é uma simulação física real.

## Próxima tarefa recomendada

**Etapa 7A — Balanceamento, Performance e Testes de Sessão Longa.**

Objetivo:

- rodar sessões de 15 a 30 minutos;
- medir estabilidade;
- ajustar fome, recursos, eventos e Essência;
- reduzir custo de atualização fora da área visível;
- preparar build mobile inicial.
