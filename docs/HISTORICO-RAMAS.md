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
| 2026-11-30 | `feature/notch-agente-activo-plegado` | Merge en `main` del fork | Ajuste nuevo en Notch → "Show on hover": "Show the agent in use while folded" (desactivado por defecto). Con el notch plegado, una píldora negra muestra el icono de cada proveedor cuyo agente trabaja (blanco) o espera (ámbar), máx. 4, uno por proveedor; unida a la cámara sale junto al recorte. `Sources/Notch/FoldedActivityBadge.swift`, 12 tests en `Tests/FoldedActivityBadgeTests.swift`; `make test`: 2889 tests, 0 fallos. Textos traducidos al español en el catálogo. |
| 2026-11-30 | `fix/notch-isla` | Merge en `main` del fork | Unida a la cámara, la píldora del agente activo ya no sale al lado del recorte (tapaba los menús de la app activa): cuelga por debajo, con el ancho del recorte y la parte superior escondida en él, como la isla del iPhone. `make test`: 2889 tests, 0 fallos. Ajustes del usuario: notch arriba (`notchEdge=top`) y sin límites en la barra de menús. |
