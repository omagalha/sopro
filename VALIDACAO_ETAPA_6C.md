# Validação Técnica — Etapa 6C

## Validações feitas no ambiente

O editor Godot não está instalado neste sandbox, então a validação foi estática.

Foram verificados:

- JSONs válidos;
- referências de `preload("res://...")`;
- existência dos arquivos de textura usados pelos scripts;
- balanceamento simples de parênteses, colchetes e chaves nos GDScripts;
- presença dos novos assets na pasta do projeto;
- correções dos bugs relatados no sistema de eventos;
- correção de escrita atômica no save;
- recusa de saves de versão futura.

## Resultado

```text
GDScripts verificados: 38
Erros simples de parênteses/chaves: 0
Preloads encontrados: 45
Preloads faltando arquivo: 0
JSONs verificados: 12
JSONs inválidos: 0
PNGs integrados: 590
OGGs copiados: 4
Arquivos totais em art/sopro_assets/assets: 604
```

## Pontos que ainda exigem teste no Godot

- Import automático dos PNGs ao abrir o projeto.
- Aparência final do terreno em runtime.
- Se os offsets visuais dos sprites precisam de ajuste fino.
- Se algum ícone fica pequeno demais no mobile.
- Se `rename_absolute()` se comporta no dispositivo alvo exatamente como no desktop.
- Se o uso de spritesheets LPC precisa de recorte mais refinado por direção.
- Performance em celular intermediário.

## Teste mínimo obrigatório no Godot

1. Rodar com F5.
2. Ver ilha texturizada.
3. Ver habitantes como sprites.
4. Ver recursos e construções como sprites.
5. Usar todos os poderes.
6. Forçar eventos com E.
7. Salvar com S.
8. Carregar com L.
9. Abrir Diário com J.
10. Abrir Cultura com C.
