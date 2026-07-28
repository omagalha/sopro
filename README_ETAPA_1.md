# SOPRO: O Mundo Recorda — Etapa 1

Protótipo inicial em Godot 4.x.

## O que existe nesta etapa

- Janela base 1280x720, responsiva.
- Estrutura inicial de projeto.
- Ilha isométrica gerada por código.
- Terreno com altura.
- Câmera com pan e zoom.
- HUD mínimo.
- Essência.
- Poderes de terreno:
  - Elevar.
  - Abaixar.
  - Suavizar.

## Como rodar

1. Abra o Godot 4.x.
2. Clique em Import.
3. Selecione a pasta `sopro_etapa_1`.
4. Abra o projeto.
5. Rode a cena principal com F5.

## Controles no computador

- Botão esquerdo com poder ativo: molda terreno.
- Botão direito ou do meio: move a câmera.
- Roda do mouse: zoom.
- Botões inferiores: troca o modo ativo.

## Controles mobile

- Se o modo for Câmera: arrastar move a câmera.
- Se o modo for Elevar/Abaixar/Suavizar: pressionar e arrastar molda o terreno.
- Pinça com dois dedos: zoom.

## Configuração mobile recomendada

Em Project Settings:

- Display > Window > Size: base 1280x720.
- Display > Window > Stretch > Mode: canvas_items.
- Display > Window > Stretch > Aspect: expand.
- Display > Window > Handheld > Orientation: Landscape ou Sensor Landscape.

## Critério de conclusão

A etapa está concluída quando você consegue:
- Abrir o projeto.
- Ver a ilha.
- Mover a câmera.
- Dar zoom.
- Elevar, abaixar e suavizar o terreno.
- Ver a Essência diminuir.
