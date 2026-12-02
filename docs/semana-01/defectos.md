# Defectos - Semana 01 (Arquitectura de Kubernetes y Pods) - criguex

Formato: ID, severidad/prioridad, por que es defecto, esperado, obtenido, impacto y
reproduccion. Solo se listan inconsistencias REALES del curso o del validador oficial
(no los bugs sembrados a proposito en `2.reto-roto/`, que son el ejercicio en si).

## KCQA-001: El validador oficial marca el reto 04 como resuelto con un archivo que `kubectl` rechaza de verdad

- **Severidad:** Media. **Prioridad:** Baja (no afecta la nota de nadie que entregue el reto
  bien resuelto; solo afecta la precision del propio validador/gamificacion).
- **Por que es defecto:** `CHALLENGE_VALIDATORS['semana-01'][3]` (reto `04-pod-yaml-molesto`,
  `scripts/generar-asistentes.js`) solo exige que el texto contenga `apiVersion: v1`,
  `image: nginx` y `containerPort: 80`, y que NO contenga `apiVersion: v2` ni `imaeg:`. No
  exige la AUSENCIA del otro campo invalido original (`port:`, el nombre de campo de
  `Service`, no de un contenedor). Un archivo puede tener `containerPort: 80` (correcto) Y
  ademas dejar, sin querer o a proposito, `port: 80` como un segundo item de la lista
  `ports` -> el validador lo marca "resuelto" aunque el manifiesto siga siendo invalido para
  Kubernetes.
- **Esperado:** si el validador dice que un reto esta "resuelto" (4/4, +10 XP), el manifiesto
  deberia poder aplicarse de verdad en un cluster real.
- **Obtenido:** `evaluateUserProgress('criguex-quirktest', ...)` reporta
  `solvedNums: ["04"]` para ese archivo, pero `kubectl apply --dry-run=server` sobre el MISMO
  archivo lo rechaza con: `strict decoding error: unknown field
  "spec.containers[0].ports[1].port"`.
- **Impacto:** bajo en la practica (nadie que resuelva el reto de la forma natural -quitando
  el campo invalido- se topa con esto), pero demuestra que el validador hace coincidencia de
  texto (regex) y no valida el manifiesto contra el esquema real de Kubernetes; un estudiante
  podria "ganar" los +10 XP de este reto sin haber corregido completamente el archivo.
- **Reproduccion:**
  1. Crear (en una carpeta descartable, fuera de `aportes-comunidad/soluciones-retos/criguex/`)
     un `04-pod-yaml-molesto.yaml` con `apiVersion: v1`, `image: nginx:alpine`,
     `containerPort: 80` **y** un item extra `- port: 80` dentro de la misma lista `ports`.
  2. Correr `node -e` con `discoverOfficialChallenges()` + `evaluateUserProgress(<usuario>,
     ...)` sobre esa carpeta -> `solvedNums` incluye `"04"`.
  3. Correr `kubectl apply --dry-run=server -f <el mismo archivo>` -> el API server lo
     rechaza con `unknown field "spec.containers[0].ports[1].port"`.
  4. Carpeta de prueba borrada de inmediato tras la verificacion; no quedo nada fuera de
     `aportes-comunidad/soluciones-retos/criguex/semana-01/`.

## KCQA-002: El README del reto 01 describe un sintoma que no es el que realmente se observa primero

- **Severidad:** Baja. **Prioridad:** Baja (documentacion/pedagogia, no bloquea el ejercicio).
- **Por que es defecto:** `semana-01-arquitectura/README.md` y el encabezado de
  `01-pod-con-errores.yaml` dicen: "Sintoma: Al hacer 'kubectl get pods', el estado se queda
  en ErrImagePull o ImagePullBackOff... Usa 'kubectl describe pod reto-01-imagen' y lee la
  seccion Events". En la practica, con el archivo tal cual viene, el Pod **nunca llega a
  crearse** (el segundo bug, `containerPort: 80809` fuera de rango, hace que el API server
  rechace el manifiesto de inmediato), asi que `kubectl describe pod reto-01-imagen` da
  `Error from server (NotFound): pods "reto-01-imagen" not found` en vez de mostrar Events.
- **Esperado:** el sintoma descrito en la pista deberia coincidir con lo que un estudiante
  observa al seguir esa misma pista con el archivo original.
- **Obtenido:** `kubectl apply -f 01-pod-con-errores.yaml` (original) devuelve de inmediato
  `The Pod "reto-01-imagen" is invalid: spec.containers[0].ports[0].containerPort: Invalid
  value: 80809: must be between 1 and 65535, inclusive`, y el Pod nunca existe.
- **Impacto:** puede confundir a un estudiante que siga la pista al pie de la letra y no
  encuentre ningun Pod para describir; es un buen ejercicio igual (dos bugs reales), pero el
  enunciado solo documenta uno de los dos sintomas posibles.
- **Reproduccion:** namespace de prueba limpio -> `kubectl apply -f
  semana-01-arquitectura/2.reto-roto/01-pod-con-errores.yaml` -> `kubectl get pod
  reto-01-imagen` -> `No resources found`. Evidencia completa en
  `evidencias/semana-01/<timestamp>/01-pod-con-errores/negativa.log`.
