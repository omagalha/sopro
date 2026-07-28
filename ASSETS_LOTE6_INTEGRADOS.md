# Assets do Lote 6 Integrados

## Origem

Arquivo recebido do usuário:

```text
sopro assets lote6.zip
```

Conteúdo integrado em:

```text
res://art/sopro_assets/
```

## Assets ligados ao gameplay

### Terreno

Usado em:

```text
scripts/world/TerrainView.gd
```

Pasta:

```text
res://art/sopro_assets/assets/terrain/iso_terrain/
```

Integração:

- planície;
- solo seco;
- solo de floresta;
- água;
- vegetação baixa;
- arbustos;
- árvore morta;
- fallback procedural mantido.

### Construções

Usado em:

```text
scripts/buildings/Building.gd
```

Pasta:

```text
res://art/sopro_assets/assets/buildings/iso_kit/
```

Integração:

- casa;
- depósito;
- plantação;
- poço;
- santuário;
- obra em construção.

### Recursos

Usado em:

```text
scripts/resources/ResourceNode.gd
```

Integração:

- madeira/árvores;
- pedra;
- alimento/plantações;
- sombra simples;
- fallback procedural mantido.

### Habitantes

Usado em:

```text
scripts/agents/Villager.gd
```

Pasta:

```text
res://art/sopro_assets/assets/villagers/lpc_base/
```

Integração:

- `male_walkcycle.png`;
- `female_walkcycle.png`;
- frame 64x64;
- variação visual por profissão;
- marcador cultural mantido;
- recurso carregado mantido.

### HUD

Usado em:

```text
scripts/ui/HUD.gd
```

Pasta:

```text
res://art/sopro_assets/assets/ui/cursores/
```

Integração:

- ícone de câmera;
- ícones de terreno;
- ícones de milagres;
- ícones de construção;
- ícones de salvar/carregar/diário/cultura/ajuda/evento.

## Assets copiados mas ainda não ligados

### Áudio

Pasta:

```text
res://art/sopro_assets/assets/audio/
```

Status:

- arquivos copiados;
- ainda não usados por código;
- origem/licença pendente em `CREDITOS.md`.

## Observação de licença

Antes de publicação pública ou comercial, revisar:

```text
res://art/sopro_assets/CREDITOS.md
```

Pendências conhecidas:

- confirmar autor/licença do terreno isométrico;
- confirmar autor/licença do kit de construção;
- confirmar origem/licença do áudio;
- manter créditos LPC das plantações e aldeões;
- Kenney Cursor Pixel Pack está indicado como CC0.
