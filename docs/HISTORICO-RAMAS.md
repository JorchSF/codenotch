# Histórico de ramas (fork JorchSF/codenotch)

Registro cronológico de las ramas propias aplicadas sobre el upstream
`vinzdg/codenotch`. Cada actualización del upstream se integra con rebase de
estas ramas sobre `upstream/main`.

| Fecha | Rama | PR / merge | Qué se hizo |
|---|---|---|---|
| 2026-11-01 | `fix/cursor-editor-token-rechazado` | Incluida en el PR de `fix/dock-al-arrancar` | Cursor: si la API rechaza el token del editor (401), se recurre a las credenciales de `cursor-agent`. Tests en `Tests/CursorUsageTests.swift`. |
| 2026-11-03 | `fix/dock-al-arrancar` | PR en JorchSF/codenotch (ver abajo) | La app arranca como agente (`LSUIElement: true` en `project.yml` / `Info.plist`) y fija la política de activación según la preferencia guardada, para que no parpadee el icono del Dock al elegir "solo barra de menús". |
| 2026-11-25 | `fix/dock-al-arrancar` | Merge en `main` del fork | Rebase de ambas ramas sobre upstream 1.26.0 (build 28), sin conflictos. `make test`: 2857 tests, 0 fallos, 9 omitidos. Instalada en /Applications con `make install`. Creación del fork y de este histórico. |
| 2026-11-30 | `fix/upstream-1.27.0` | Merge en `main` del fork | Merge de upstream 1.27.0 (build 29, "Codedock") sin conflictos; se mantienen el arranque sin Dock y el fallback de Cursor. `make test`: 2877 tests, 0 fallos, 9 omitidos. Instalada en /Applications con `make install`. |
| 2026-11-30 | `fix/revertir-notch` | Merge en `main` del fork | Revertidos los PR #3 (agente activo con el notch plegado) y #4 (versión isla): el código vuelve a ser el del PR #2. Ajustes del usuario restaurados desde la copia previa: notch en el borde derecho y límites en la barra de menús. `make test`: 2877 tests, 0 fallos. |
| 2026-11-30 | `fix/cursor-token-rechazado-memo` | Merge en `main` del fork | Cursor: se recuerda (en memoria) el token del editor que la API rechazó y, mientras el almacén siga devolviendo el mismo, se va directo a `cursor-agent`: una petición por refresco en lugar de dos. Se vuelve a probar si el token rota o si el agente también es rechazado. 3 tests nuevos en `CursorLocalProviderTests`; `make test`: 2880 tests, 0 fallos. |
| 2026-12-01 | `fix/upstream-1.28.0` | Merge en `main` del fork | Merge de upstream 1.28.0 (build 30: token sellado de Cursor descifrado con la clave del Llavero, botones de inicio de sesión con ruta completa, anillo del límite más lleno, contraste del marcador de ritmo, etc.) sin conflictos; se mantienen el arranque sin Dock, el fallback de Cursor a `cursor-agent` y el memo del token rechazado (que compara el token ya descifrado). `make test`: 2937 tests, 0 fallos, 9 omitidos. Instalada en /Applications con `make install`. |
