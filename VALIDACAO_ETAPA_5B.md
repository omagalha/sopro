# Validação Técnica — Etapa 5B

## Validações feitas no ambiente

Como este ambiente não possui o executável do editor Godot, não foi possível rodar a cena com F5 aqui. Mesmo assim, foram feitas validações estáticas úteis antes de empacotar:

- Todos os arquivos JSON foram carregados e validados.
- Todas as referências de script em `scenes/main/Main.tscn` apontam para arquivos existentes.
- Chaves, colchetes e parênteses dos scripts `.gd` foram verificados com uma checagem estática simples.
- O projeto foi empacotado com a estrutura completa.
- A documentação da etapa foi adicionada.

## Validações que precisam ser feitas no Godot

1. Abrir o projeto no Godot 4.x.
2. Rodar com F5.
3. Confirmar que a cena principal carrega sem erro de script.
4. Pressionar S e verificar mensagem de save.
5. Pressionar L e verificar mensagem de load.
6. Forçar evento com E, salvar, carregar e confirmar restauração.
7. Abrir Diário com J.
8. Criar obra, salvar no meio da construção, carregar e confirmar progresso.

## Pontos de atenção

- O save usa um único slot chamado `autosave`.
- Como o save é JSON textual, ele é ótimo para depuração nesta fase, mas futuramente poderemos trocar por `store_var()` ou Resources se o arquivo crescer demais.
- Habitantes não preservam a microtarefa atual; eles recalculam comportamento após carregar. Isso é uma decisão intencional.
