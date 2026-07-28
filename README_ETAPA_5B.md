# SOPRO: O Mundo Recorda — Etapa 5B

## Objetivo da etapa

Esta etapa transforma o protótipo em uma sessão persistente: o mundo pode ser salvo, carregado, explicado por um tutorial integrado e lido por um Diário do Mundo.

A regra de design continua a mesma: o jogo não deve apagar tragédias. Se uma seca começou, se um evento ficou pendente, se habitantes ficaram doentes, se uma obra estava incompleta ou se a aldeia criou uma memória sobre o Sopro, tudo isso deve continuar depois do carregamento.

## O que foi adicionado

- Save/load em JSON com versionamento.
- Caminho de save em `user://sopro_autosave.save.json`.
- `SaveManager` separado da cena principal.
- `SaveMigrator` preparado para futuras versões de save.
- Tutorial integrado por passos configuráveis em JSON.
- Botões novos no HUD: Salvar, Carregar, Diário, Ajuda e Evento.
- Atalhos novos no teclado: S, L, J, H e E.
- Diário do Mundo com memórias, título divino, estado da aldeia e histórico das cadeias de eventos.
- Salvamento dos eventos ativos, eventos pendentes, cooldowns e timeline.
- Salvamento de terreno, água, vegetação, clima, habitantes, recursos, construções, fé, memória, câmera e poder ativo.
- Habitantes voltam à rotina após carregar, sem tentar preservar uma microtarefa temporária que poderia ficar inválida.

## O que já vinha das etapas anteriores e continua funcionando

- Ilha isométrica.
- Terreno moldável.
- Câmera responsiva para PC e mobile.
- Habitantes autônomos.
- Coleta de madeira, alimento e pedra.
- Casas, depósito, plantação, poço e santuário.
- Chuva, seca, água acumulada e alagamento.
- Crescimento vegetal.
- Cura.
- Fé, Essência, confiança, temor e dúvida.
- Memória do Mundo.
- Eventos encadeáveis da Etapa 5A.

## Controles no computador

- `1` — Câmera.
- `2` — Elevar terreno.
- `3` — Abaixar terreno.
- `4` — Suavizar terreno.
- `5` — Chuva.
- `6` — Crescimento vegetal.
- `7` — Cura.
- `8` — Sinalizar casa.
- `9` — Sinalizar plantação.
- `0` — Sinalizar poço.
- `Q` — Sinalizar santuário.
- `S` — Salvar.
- `L` — Carregar.
- `J` — Abrir Diário do Mundo.
- `H` — Repetir etapa atual do tutorial.
- `E` — Forçar evento de teste.

## Controles mobile

- Modo Câmera: arrastar move o mundo.
- Pinça: zoom.
- Modo poder ativo: tocar aplica o poder.
- Botões inferiores: alternam poderes e ações.
- Botões utilitários: Salvar, Carregar, Diário, Ajuda e Evento.
- O jogo continua pensado para orientação paisagem, ou seja, celular deitado.

## Como testar a Etapa 5B

1. Abra o projeto no Godot 4.x.
2. Rode com F5.
3. Espere o tutorial aparecer no topo do HUD.
4. Use alguns poderes.
5. Crie uma obra.
6. Pressione E para forçar um evento.
7. Pressione J para abrir o Diário do Mundo.
8. Pressione S para salvar.
9. Altere o mundo: gaste Essência, force outro evento, mude terreno ou deixe habitantes trabalharem.
10. Pressione L para carregar.
11. Confirme se o mundo voltou ao estado salvo.

## Teste específico de eventos encadeados

1. Pressione E até aparecer um evento com marcador.
2. Espere surgir evento pendente no HUD.
3. Salve com S.
4. Feche e reabra o projeto, ou apenas pressione L depois de alterar o mundo.
5. O evento ativo, o pendente e o histórico do Diário devem ser restaurados.

## Teste específico de construções

1. Crie uma Casa, Plantação, Poço ou Santuário.
2. Salve enquanto a obra ainda estiver incompleta.
3. Carregue.
4. A obra deve voltar com o mesmo progresso aproximado.
5. Habitantes devem retomar trabalho depois de alguns segundos.

## Teste específico de habitantes

1. Clique em habitantes diferentes e observe nome, idade, profissão, fome, energia, saúde, fé e pensamento.
2. Salve.
3. Carregue.
4. Clique nos mesmos habitantes ou nos habitantes restaurados.
5. Os atributos devem persistir.
6. A tarefa atual pode mudar; isso é intencional para evitar restaurar uma ordem inválida.

## Limitações conhecidas

- Não há menu principal ainda.
- Existe apenas um slot de save: `autosave`.
- O save é JSON legível e fácil de depurar, mas não é criptografado.
- O tutorial ainda é linear e simples.
- O Diário ainda é textual; no futuro ele deve ganhar abas, filtros e símbolos culturais.
- Marcadores temporários puramente visuais de efeitos não são persistidos. Eventos reais ativos são persistidos.

## Critério de conclusão

A etapa está concluída quando:

- Salvar funciona.
- Carregar funciona.
- Eventos ativos e pendentes continuam depois do load.
- Terreno, recursos, habitantes, construções, clima e memória retornam ao estado salvo.
- Tutorial aparece e avança.
- Diário mostra memórias e cadeias de eventos.
