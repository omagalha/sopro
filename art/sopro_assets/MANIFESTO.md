# Manifesto de Assets — SOPRO

## DIREÇÃO DE ARTE: pixel art isométrico  (mudou no lote 2)

No lote 1 a direção era "renderizado 3D estilo Flare". **Foi revertida.**
Motivo: não existe elenco de personagens isométricos renderizados
compatível com o grassland. Sem aldeões, o tileset mais bonito do mundo
não fecha um jogo. Pixel art isométrico tem elenco.

Todo asset novo precisa ser: **pixel art, isométrico 2:1, célula base 64px.**

---

## Lote 1 — 27/07/2026

| Arquivo | Veredito |
|---|---|
| `grassland_tiles.png` | **DESCARTADO no lote 2** — renderizado 3D, virou linha morta |
| `grassland_blend.zip` | Arquivo-fonte, guardar fora do jogo |
| `plant_repack.png` | Rejeitado — ortogonal |
| `lpc_entry.zip` | Rejeitado — ortogonal, combate |
| `expansion_pack-0_04.zip` | Rejeitado — ortogonal, combate |

## Lote 2 — 27/07/2026

| Arquivo | Veredito | Motivo |
|---|---|---|
| `iso-64x64-building.png` | **APROVADO — peça central** | Isométrico real, grade 64x64, 80 tiles |
| `chicken_*` `cow_*` `llama_*` `pig_*` `sheep_*` | **APROVADO com ressalva** | Ortogonal 4 direções, mas quadrúpede lê bem em ISO |
| `dirt-tiles.png` | **REJEITADO** | Ortogonal top-down, não é isométrico |

---

## Conteúdo atual

```
assets/buildings/iso_kit/       80 tiles 64x64 + _kit.json
assets/villagers/animais/       5 animais x (walk + eat) + 3 sombras + _animais.json
_descartado_estilo_renderizado/ grassland (fora da direção atual)
```

### Kit de construção
Grade limpa de 10x8 células de 64x64, todas preenchidas. Contém paredes,
telhados, pisos de madeira, escadas, portas, estantes, mesa, banquetas e
blocos de pedra. Cobre `house`, `storage` e `shrine` do `buildings.json`.

### Animais — dimensões conferidas

| Animal | Quadro | Bicho ocupa | Em tiles |
|---|---|---|---|
| chicken | 32px | 32x28 | 0.50 |
| cow | 128px | 71x71 | 1.11 |
| llama | 128px | 65x67 | 1.02 |
| pig | 128px | 57x47 | 0.89 |
| sheep | 128px | 53x47 | 0.83 |

**Usar no tamanho nativo. Não reduzir.** Os quadros de 128px têm muita
margem vazia, mas o bicho desenhado dentro já sai na escala certa para
uma célula de 64px de largura.

Layout de cada folha: 4 linhas (norte, leste, sul, oeste) x 4 quadros.

**Ressalvas:**
- Direções são cardeais, não diagonais. Mapear as 4 linhas nas 4 diagonais
  da tela. Em quadrúpede visto de lado isso lê bem; em bípede não leria.
- `pig` e `sheep` não têm folha de sombra. As outras três têm.
- SOPRO não tem sistema de criação animal. Estes assets não têm código
  que os use ainda.

## Lote 3 — 27/07/2026

| Arquivo | Veredito | Motivo |
|---|---|---|
| `crops-v2_1.zip` | **APROVADO** | LPC Crops, grade 32, e veio com créditos completos |
| `crops.zip` | **DESCARTADO** | Versão antiga do mesmo pacote; v2 substitui |
| `Winter_Birds.png` | **APROVADO — enfeite** | 3x3 de 16px, vista lateral, serve em qualquer projeção |
| `foresttiles.gif` | **REJEITADO** | Ortogonal, 80x112, e GIF paletizado sem alpha real |

### Plantações
Folha 1024x1024 em grade de 32px, 385 células com conteúdo, organizadas em
3 blocos de 9 linhas. Projeção ortogonal — **usar as plantas individuais em
pé, não os tiles de solo**, que não assentam num losango.

Primeiro pacote que chegou com licença embutida: CC-BY-SA 3.0+ ou GPL 3.0+,
por bluecarrot16, Daniel Eddeland, Joshua Taylor e Richard Kettering.

## Lote 4 — 27/07/2026 (não incorporado)

`set.gif` e `snowtiles.gif` — rejeitados. Ortogonais e **100% opacos**,
sem canal alpha nem índice de transparência.

## Lote 5 — 27/07/2026

| Arquivo | Veredito | Motivo |
|---|---|---|
| `kenney_cursor-pixel-pack.zip` | **APROVADO** | 220 ícones 16x16, pixel art, **CC0** |
| `isometric-nature-pack.rar` | **PARADO** | Isométrico e bom, mas estilo suave/renderizado |

### Cursores Kenney
220 tiles de 16x16, CC0 — sem atribuição obrigatória e sem share-alike.
É a licença mais limpa que entrou até agora. Resolve os ícones do HUD:
6 poderes, modo câmera e os 4 sinais de construção.

### Pacote de natureza — por que ficou parado

Tecnicamente é o melhor terreno que chegou: isométrico de verdade, com
alpha, e o losango do topo mede 128x64 — exatamente **2x** a célula do
jogo, então reduz a 50% sem distorcer.

O problema é estilo. Medi a densidade de cor:

| Asset | px visíveis | cores únicas | razão |
|---|---|---|---|
| kit iso construção | 158.808 | 21 | 0,000 |
| animais LPC | 25.771 | 10 | 0,000 |
| plantações LPC | 124.304 | 232 | 0,002 |
| **natureza Kenney** | **10.174** | **945** | **0,093** |
| grassland renderizado | 418.733 | 47.406 | 0,113 |

Pixel art vive na casa do 0,00. O pacote de natureza está na casa do 0,09
— ou seja, é arte com gradiente, do mesmo lado da tabela que o grassland
que já foi descartado. Não é pixel art.

Fica em `_parado_estilo_suave/`. Se a direção mudar, ele é o terreno.

## Lote 6 — 27/07/2026 — **o lote que fechou o projeto**

| Arquivo | Veredito | Motivo |
|---|---|---|
| `terrain_0.png` | **APROVADO — peça que faltava** | Pixel art isométrico, 109 cores, 135 tiles |
| `iso-64x64-outside.png` | **APROVADO** | Pixel art isométrico, 83 cores, 130 tiles |
| `lpc_base_assets.zip` | **APROVADO** | Aldeões enfim: walkcycle 9x4, 10 cores |
| `MusicAndSFX.zip` | **APROVADO** | 1 trilha + 3 efeitos, .ogg |
| `Sprites.zip` | **A AVALIAR** | CitizenSheet é pixel art, mas grade irregular |
| `iso-64x64-building__1_.png` | **DUPLICATA** | MD5 idêntico ao já aprovado no lote 2 |
| `isometric_houses_v1.zip` | **REJEITADO** | Renderizado (razão 0,22), não é pixel art |
| `isometric_vehicles.zip` | **REJEITADO** | 20 MB de veículos e cisternas; cenário errado |
| `Dungeon_Pack__2_3_.zip` | **REJEITADO** | 14 MB de masmorra renderizada; cenário e estilo errados |
| `free_space_isometric...zip` | **REJEITADO** | Temática espacial |

### Terreno — resolvido
Os dois tilesets são grade limpa de 10x16 células de 64x64, pixel art de
paleta travada, e batem com o kit de construção do lote 2. Provavelmente
do mesmo autor — as três folhas têm 640px de largura e o mesmo tratamento.

Cobrem os três biomas do `TerrainSystem`: `plain`, `forest` e `water`,
mais falésias, cachoeiras, rochas, tufos de grama, arbustos e árvores.

### Aldeões — resolvido
`male_walkcycle.png` e `female_walkcycle.png`, 576x256 = 9 quadros x 4
direções de 64x64. Mais cabelo masculino e feminino, calças e duas
variantes vestidas (princess, soldier) para diversificar os 22 habitantes.

Descartei as pastas de combate (`slash`, `spellcast`, `hurt`) e os `.xcf`.

Licença: além de CC-BY-SA 3.0 / GPL 3.0, os assets de Lanea Zimmerman
(Sharm) também estão disponíveis sob **OGA-BY 3.0**, que é bem mais
folgada — sem share-alike.

### Áudio
`Music.ogg` (1,8 MB) e três efeitos curtos. É pouco: dá pra tema de fundo
e uns cliques, não cobre chuva, cura, construção nem eventos.

## Ainda falta

- Poço e santuário dedicados (o kit de construção improvisa, mas não tem peça própria)
- Marcadores de evento (podem sair dos cursores Kenney)
- Efeitos sonoros para chuva, cura, construção e eventos
- Nada mais bloqueia: terreno, aldeões, casas, animais, plantação e UI estão cobertos
