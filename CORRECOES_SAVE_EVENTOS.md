# Correções de Save e Eventos — Etapa 6C

## 1. Escrita atômica do save

Antes:

```gdscript
var file := FileAccess.open(path, FileAccess.WRITE)
file.store_string(text)
```

Problema: se o app fechasse durante a escrita, o save definitivo poderia ficar truncado.

Agora:

```gdscript
var temp_path := "%s.tmp" % path
var file := FileAccess.open(temp_path, FileAccess.WRITE)
file.store_string(text)
file.flush()
file.close()

var rename_error := DirAccess.rename_absolute(temp_path, path)
```

Resultado: o save só substitui o anterior depois que o temporário foi escrito.

## 2. Recusa de save de versão futura

Antes:

```gdscript
while version < current_version:
    ...
```

Se o save fosse v4 ou v5 em uma build v3, o migrador não rodava e o loader tentava restaurar dados incompatíveis.

Agora:

```gdscript
if raw_version > CURRENT_SAVE_VERSION:
    _fail_load("Este save é da versão ...")
    return false
```

O migrador também recusa versões futuras por segurança.

## 3. Timeout não dispara chains duplicadas

Antes, eventos que expiravam podiam disparar:

- `timeout_chains`;
- `chains`.

Isso misturava consequência de falha com consequência genérica.

Agora, timeout usa apenas:

```gdscript
_schedule_chains(definition.get("timeout_chains", []), event_id)
```

## 4. Event queue sem spam por frame

Antes, `_emit_queue_changed()` podia emitir sinal todo frame enquanto havia evento ativo.

Agora ela monta uma assinatura simples:

```gdscript
active|pending|primary_id|severity|time_left|timeline
```

Se a assinatura não mudou, o sinal não é emitido.

## 5. Ação divina não para no primeiro evento

Antes, `on_divine_action()` podia encerrar o método dentro do loop.

Agora ele percorre os eventos ativos duplicados e só pula para o próximo evento depois de resolver o atual.

## 6. Pendentes com limite de tentativa

Antes, se um evento pendente não pudesse iniciar, ele recebia novo delay sem limite.

Agora cada pendente carrega:

```gdscript
attempts
max_attempts
```

Se passar do limite, ele é registrado como `dropped` no histórico.
