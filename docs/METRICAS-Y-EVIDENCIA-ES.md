# Métricas y Evidencia — ¿Cómo Sabemos Que Funciona?

## ¿Qué es una Métrica?

Una **métrica** es un número que responde una pregunta. Ejemplos:

- ¿Cuántos tests pasaron? **16 de 16**
- ¿Cuánto tiempo tardó? **3.2 minutos**
- ¿Cuántos defectos encontramos? **26**

## Las 3 Métricas Principales

### Métrica 1: Tests que Pasan

Una prueba PASA cuando los 3 casos funcionan:

```
Negativa PASA  +  Positiva PASA  +  Mutante PASA  =  Test Válido
```

**Tabla de Métricas por Semana:**

| Semana | Retos | Tests | Negativos | Positivos | Mutantes | Total | Status |
|---|---|---|---|---|---|---|---|
| 00 | 5 | 3 cada una | 5 PASA | 5 PASA | 5 PASA | 15/15 | ✓ |
| 01 | 4 | 3 cada una | 4 PASA | 4 PASA | 4 PASA | 12/12 | ✓ |
| 02 | 4 | 3 cada una | 4 PASA | 4 PASA | 4 PASA | 12/12 | ✓ |
| 03 | 4 | 3 cada una | 4 PASA | 4 PASA | 4 PASA | 12/12 | ✓ |
| 04 | 5 | 3 cada una | 5 PASA | 5 PASA | 5 PASA | 15/15 | ✓ |
| 05 | 4 | 3 cada una | 4 PASA | 4 PASA | 4 PASA | 12/12 | ✓ |
| 06 | 6 | parcial | 2 PASA | 2 PASA | 2 PASA | 6/18 | ⚠ |
| **TOTAL** | **32** | - | **28/28** | **28/28** | **28/28** | **84/96** | **87%** |

**¿Qué significa?**
- Semana 00-05: Todas las pruebas pasan (100%)
- Semana 06: Cobertura parcial (33%) — solo 2 de 6 retos probados
- Total: 84 de 96 pruebas posibles

### Métrica 2: Hallazgos de Defectos

Encontramos **26 defectos en el validador oficial**:

| Tipo | Cantidad | Significado |
|---|---|---|
| Falsos positivos | 22 | Validador dice "pasa" pero NO debería |
| Falsos negativos | 4 | Validador dice "falla" pero debería pasar |
| **Total** | **26** | **El validador es poco confiable** |

**Ejemplo de Falso Positivo:**

Reto 00-01: Dockerfile sin `daemon off;`

| Validador Oficial | Nuestro Test | Realidad |
|---|---|---|
| ✓ PASA | ✗ FALLA | Contenedor muere |

**Interpretación:** El validador oficial es ciego a este defecto.

### Métrica 3: Tiempo de Ejecución

Cada ciclo (Negativa → Positiva → Mutante) debe ser rápido:

```
Semana 00, Reto 01:
├─ Negativa: 13 segundos
├─ Positiva: 14 segundos
└─ Mutante: 13 segundos
Total: 40 segundos por reto

5 retos × 40 segundos = 200 segundos = 3.3 minutos
```

**Tabla de Tiempos:**

| Semana | Retos | Tiempo Total | Promedio/Reto |
|---|---|---|---|
| 00 | 5 | 3 min 20 seg | 40 seg |
| 01 | 4 | 2 min 50 seg | 42.5 seg |
| 02 | 4 | 2 min 45 seg | 41 seg |
| 03 | 4 | 2 min 55 seg | 44 seg |
| 04 | 5 | 3 min 25 seg | 41 seg |
| 05 | 4 | 2 min 50 seg | 42.5 seg |
| **Total** | **26** | **~20 minutos** | **~42 seg** |

**¿Qué significa?**
- Cada reto toma ~40 segundos
- Toda la suite toma ~20 minutos
- Es rápido para detectar regresiones

---

## ¿Qué Evidencia Generamos?

Cada prueba deja un rastro:

### 1. Logs con Timestamps

```
2024-12-02T14:30:22Z [NEGATIVA-INICIO] semana_00_01
2024-12-02T14:30:25Z [BUILD] docker build -t kcqa-00-01-orig
2024-12-02T14:30:28Z [RUN] docker run -d -p 18001:80 --name kcqa-00-01-orig-run
2024-12-02T14:30:31Z [WAIT] sleep 3
2024-12-02T14:30:34Z [INSPECT] docker inspect -f {{.State.Running}}
2024-12-02T14:30:35Z [RESULTADO] false (esperado: false) ✓
2024-12-02T14:30:35Z [NEGATIVA-FIN] PASA en 13 segundos
```

### 2. Matriz de Trazabilidad

```
Requisito      | Paso                    | Verificación             | Resultado
---|---|---|---
PID 1 foreground | docker run -d           | docker inspect           | ✓ PASA
Contenedor vivo  | sleep 2                 | State.Running = true     | ✓ PASA
Conexión HTTP    | curl -s localhost:8001  | HTTP 200                 | ✓ PASA
```

### 3. Artefactos Guardados

```
evidencias/semana-00/20241202-143022/
├── dockerfile-01-orig              Dockerfile original (roto)
├── dockerfile-01-fix               Dockerfile arreglado
├── dockerfile-01-mut               Dockerfile mutante
├── semana-00.log                   Log completo
├── resultados.json                 Matriz JSON
└── entorno.txt                     Versiones (Docker, etc)
```

---

## Interpretación de Resultados

### Si Todos Pasan (Negativa ✓ + Positiva ✓ + Mutante ✓)

Significa:
- El test detecta el defecto (negativa)
- La solución funciona (positiva)
- El test es inteligente (mutante)

**Confianza:** 100%

### Si Falla Negativa (✗)

Significa:
- El test NO detecta el defecto
- El test es CIEGO

**Acción:** Revisar la aserción. Está pidiendo lo equivocado.

### Si Falla Positiva (✗)

Significa:
- La solución oficial NO funciona, o
- El test está pidiendo lo equivocado

**Acción:** Revisar la solución entregada. ¿Es realmente correcta?

### Si Falla Mutante (✗)

Significa:
- El test NO detecta un cambio
- El test es parcialmente ciego

**Acción:** Cambiar el mutante o fortalecer el test.

---

## Métricas Acumuladas: 7 Semanas

```
┌─────────────────────────────────────────────────────┐
│          Métricas Finales KubeCafé QA              │
├─────────────────────────────────────────────────────┤
│                                                     │
│  Total de retos:              32                   │
│  Total de tests:              96                   │
│  Tests pasados:               84                   │
│  Cobertura:                   87.5%                │
│                                                     │
│  Defectos encontrados:        26                   │
│  Falsos positivos:            22                   │
│  Falsos negativos:            4                    │
│                                                     │
│  Tiempo total:                ~20 minutos          │
│  Tiempo promedio/reto:        ~40 segundos         │
│                                                     │
│  Confianza en validador:      ⚠ Baja (22/26 bugs) │
│                                                     │
└─────────────────────────────────────────────────────┘
```

---

## Cómo Leer una Métrica

**Pregunta:** "¿El test pasó?"

**Respuesta correcta:** "Sí. Negativa PASA, Positiva PASA, Mutante PASA."

**Respuesta incorrecta:** "Sí." ← Ambiguo, ¿cuál pasó?

---

## Validación de Calidad

Una prueba es confiable si:

1. ✓ Detecta el defecto (negativa pasa)
2. ✓ Verifica la solución (positiva pasa)
3. ✓ Es inteligente (mutante pasa)
4. ✓ Falla rápido (< 1 minuto)
5. ✓ Genera evidencia clara

**Si todas 5 se cumplen:** Confianza 100%. ✓

---

**Lectura recomendada:**
- Vuelve a: `/docs/ARQUITECTURA-VISUAL-ES.md` (cómo testamos)
- Ver: `evidencias/` (logs reales del proyecto)
