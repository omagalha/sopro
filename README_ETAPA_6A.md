# SOPRO: O Mundo Recorda — Etapa 6A

## Tema da etapa

Cultura Viva e Fé Interpretativa.

Esta etapa transforma a Memória do Mundo em cultura jogável. A aldeia agora interpreta padrões de ações do jogador e cria símbolos, doutrinas, rituais, tabus e grupos de crença.

## Objetivo

Validar o diferencial central do jogo:

> O mundo lembra o que o jogador faz, e o povo transforma essas lembranças em cultura.

## O que foi adicionado

- Sistema `SoproCultureSystem`.
- Arquivo configurável `data/culture/culture_rules.json`.
- Perfil cultural atual da aldeia.
- Aspecto dominante da cultura:
  - água;
  - verde/colheita;
  - cura;
  - terra;
  - abrigo;
  - ritual;
  - silêncio.
- Tom cultural:
  - gratidão;
  - temor;
  - dúvida;
  - harmonia;
  - sobrevivência;
  - equilíbrio.
- Símbolo cultural.
- Doutrina.
- Ensinamento repetido.
- Ritual principal com nome próprio.
- Feriado cultural.
- Tabu.
- Dependência do milagre.
- Grupos de crença entre habitantes.
- Papéis culturais individuais.
- Frases culturais nos pensamentos dos habitantes.
- Marcador visual simples sobre habitantes que pertencem a grupos culturais fortes.
- Botão `Cultura` no HUD.
- Tecla `C` para abrir o painel de cultura.
- Integração da cultura com o Diário do Mundo.
- Save/load da cultura.
- Migração de save da versão 1 para versão 2.

## Arquivos novos

```text
scripts/culture/CultureSystem.gd
data/culture/culture_rules.json

README_ETAPA_6A.md
CULTURA_VIVA.md
CHANGELOG_ETAPA_6A.md
VALIDACAO_ETAPA_6A.md
PROMPT_CODEX_ETAPA_6A.md
PROMPT_CLAUDE_CODE_ETAPA_6A.md
```

## Arquivos alterados

```text
scenes/main/Main.tscn

scripts/core/Main.gd
scripts/ui/HUD.gd
scripts/agents/Villager.gd
scripts/agents/VillagerManager.gd
scripts/culture/WorldMemorySystem.gd
scripts/save/SaveManager.gd
scripts/save/SaveMigrator.gd
scripts/tutorial/TutorialSystem.gd

data/tutorial/tutorial_steps.json
CONTEXTO_PROJETO_SOPRO.md
```

## Controles novos

### PC

```text
C — Abrir painel de Cultura Viva
```

### Mobile

Use o botão `Cultura` no HUD.

## Como testar

1. Abra o projeto no Godot 4.x.
2. Rode com `F5`.
3. Use alguns poderes:
   - chuva;
   - crescimento vegetal;
   - cura;
   - moldar terreno.
4. Construa ou termine:
   - plantação;
   - poço;
   - santuário.
5. Abra o painel `Cultura`.
6. Leia o Diário.
7. Clique em habitantes e observe:
   - grupo cultural;
   - papel cultural;
   - pensamento cultural.

## Testes específicos

### Teste de cultura da água

1. Use Chuva várias vezes.
2. Use o Poço.
3. Abra Cultura.

Resultado esperado:

- Aspecto dominante tende a virar água.
- Doutrina fala sobre chuva, poço, fluxo ou cuidado com água.
- Habitantes podem se organizar em grupos como Devotos, Zeladores ou Vozes do Presságio.

### Teste de cultura do verde

1. Use Crescimento Vegetal várias vezes.
2. Cuide de plantações.
3. Abra Cultura.

Resultado esperado:

- Aspecto dominante tende a virar raiz/colheita.
- Doutrina fala sobre sementes, floresta, partilha e solo.

### Teste de cultura da cura

1. Deixe habitantes ficarem feridos ou doentes por eventos.
2. Use Cura.
3. Abra Cultura.

Resultado esperado:

- Aspecto dominante tende a virar cura.
- Curandeiros e habitantes compassivos tendem a virar Zeladores.
- A dependência do milagre pode subir.

### Teste de dúvida

1. Force eventos com `E`.
2. Deixe alguns eventos terminarem sem resposta.
3. Observe confiança, temor e dúvida.
4. Abra Cultura.

Resultado esperado:

- O tom pode virar dúvida, temor ou sobrevivência.
- Céticos e temerosos devem ganhar mais presença.

### Teste de save/load

1. Faça a cultura mudar.
2. Abra Cultura.
3. Salve com `S`.
4. Feche e carregue com `L`.
5. Abra Cultura novamente.

Resultado esperado:

- Perfil cultural, histórico, grupos de crença e papéis individuais continuam salvos.

## Critério de conclusão da Etapa 6A

A etapa está concluída quando:

- a cultura muda conforme padrões do jogador;
- habitantes mostram grupo cultural e papel cultural na inspeção;
- o Diário inclui a Cultura Viva;
- save/load preserva a cultura;
- o sistema é configurável por JSON;
- eventos, terreno, câmera, habitantes, recursos, construções, milagres, tutorial e save/load da Etapa 5B continuam funcionando.

## Limite de escopo

Esta etapa ainda não adiciona:

- guerra religiosa;
- múltiplas aldeias;
- missões culturais profundas;
- templos visuais complexos;
- geração procedural de idioma;
- finais narrativos.

Esses sistemas ficam para depois. Primeiro precisamos validar se a cultura interpretativa é clara e interessante.
