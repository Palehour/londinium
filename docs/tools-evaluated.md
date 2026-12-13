# Herramientas evaluadas

Registro de herramientas, skills e ideas que se evaluaron para Londinium, con su veredicto.

> **Nota:** una señal de X es una pista, no evidencia. Cada herramienta se juzgó por su fuente real (repo, licencia, alcance). **Nada de esta lista está adoptado**: ninguna herramienta se adopta, instala o implementa sin el OK de Cristian.

Veredictos posibles: **aplica**, **no aplica (parking lot)**, **issue de análisis**.

## Lista

| Herramienta | Link | Fecha | Veredicto | Motivo corto | Riesgos |
|---|---|---|---|---|---|
| Sparkwright (toolkit de VFX para Godot 4) | https://github.com/cobanov/sparkwright | 2026-12-13 | no aplica (parking lot) | Son efectos visuales y solo 3D; el hito actual es el loop económico de Whitechapel. #385 (D-197) deja fuera addons y MCP nuevos. Licencias: código MIT y assets CC0. Volver a mirarlo si hay una etapa de feedback visual 3D. | 12 de las 121 entradas de assets son de IA y el repo no dice con qué datos se entrenó el modelo. Proyecto inmaduro (formato v0, 1 contributor, 23 estrellas). Scope creep si se mete arte ahora. |
| awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | 2026-12-13 | no aplica (parking lot) | Guías genéricas para agentes de código (licencia Apache-2.0; 79 skills, 16 de Godot). No hay skills de Godot para simulación o economía. Como referencia sirven solo `godot-resources` y `godot-gdscript-headless-testing`. | Las skills de economía de otros géneros traen números de otros juegos: no copiarlos. Suma configuración sin beneficio para el hito. |
| Eval API local por TCP + runner headless `--ai-play` (@bzltl) | https://x.com/bzltl/status/2131018603382059176 | 2026-12-13 | issue de análisis: #409 | Solo la idea de playtests headless con semilla. No hay repo público (parece tooling interno de Sporestorm); licencia y madurez sin verificar. Comparar con #385 cuando estén T2 a T4, no antes. Señal de X, no evidencia. | No hay licencia que revisar. Meter un servidor TCP ahora duplicaría #385. |
| Invariantes del loop económico (post de @poteto) | https://x.com/poteto/status/2131783153215766591 | 2026-12-13 | issue de análisis: #410 | Solo la idea: invariantes del loop económico (sin duplicación, sin bloqueos sin salida) y cada bug convertido en un test de propiedad en el harness o en #385. Es un prompt, no una herramienta. Señal de X, no evidencia. | Scope creep si se toma literal el enjambre de bots (queda fuera). Sin licencia. Los invariantes concretos los definen Mason y Lead. |

## Referencias
- #385: verificación del juego por agentes con CLI headless (D-197).
- #409: análisis de playtests headless con semilla.
- #410: análisis de invariantes del loop económico como tests de propiedad.
