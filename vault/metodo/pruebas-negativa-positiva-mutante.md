# Prueba negativa, positiva y mutante

Vuelve a [[Home]]. Relacionado: [[oraculo-funcional]], [[trazabilidad-y-evidencia]], [[LINEAMIENTOS]] (punto 1).

## La idea

Un arreglo no se da por bueno solo porque "parece que funciona". Por cada reto corregido del curso se corrieron **tres pruebas con la misma aserción de comportamiento real**:

1. **Negativa:** el archivo ORIGINAL del curso (el roto, antes de corregir) debe **fallar** la aserción. Si el original ya pasa, la prueba no sirve para nada — no está detectando el problema real.
2. **Positiva:** la solución corregida debe **pasar** la misma aserción.
3. **Mutante:** se reintroduce el defecto original en una copia de la solución YA corregida, y se exige que vuelva a fallar. Si el mutante sigue pasando, la prueba estaba "ciega": no distingue entre lo que funciona y lo que no.

La aserción mide **comportamiento real**, nunca el texto del archivo: si el contenedor sigue corriendo, si `id -u` no es 0, si el `.env` no quedó dentro de la imagen, si `curl` devuelve 200, si `kubectl get endpoints` tiene IPs, si `kubectl auth can-i` responde `yes`.

## Ejemplo real: semana 00, reto 01 (dockerfile-roto)

De `docs/semana-00/matriz-trazabilidad.md`:

| Caso | Comando | Esperado | Obtenido | Estado |
|---|---|---|---|---|
| negativa | `docker run -d -p 18001:80 kcqa-01-orig; sleep 3; docker inspect -f {{.State.Running}}` | NO CUMPLE (se espera que el original se apague solo) | NO CUMPLE | PASA |
| positiva | `docker run -d -p 18001:80 kcqa-01-fix; sleep 3; docker inspect -f {{.State.Running}}` | CUMPLE | CUMPLE | PASA |
| mutante | revertir `CMD` a `["nginx"]` en copia temporal; build+run; medir | NO CUMPLE (mutante debe quedar MUERTO/detectado) | NO CUMPLE | PASA |

La utilidad `bin/mutate_line.py` reintroduce el defecto por coincidencia exacta de una línea completa (tras `strip()`), para no mutar comentarios ni texto de prosa que por casualidad contenga la misma cadena, y para fallar fuerte (`exit 1`, sin tocar el archivo) si la línea objetivo no aparece — mejor un error explícito que un "mutante muerto" falso por no haber mutado nada.

## El mismo patrón aplicado al validador del bot, no solo al código del curso

El método no se limitó a los retos: se aplicó también al **validador automático del curso** (ver [[validador-26-bugs]]), con una suite de 37 mutantes en `qa/validador/mutantes.cjs` organizados en seis familias:

- **Inyección de defectos (V):** un archivo que sigue roto pero contiene las palabras que busca el regex del validador.
- **Valores límite (B):** el borde exacto de cada regla (ej. `nodePort` en 29999/30000/32767/32768).
- **Arreglos válidos alternativos (N):** soluciones correctas escritas de otra forma (ej. `USER nobody` en vez de `USER appuser`).
- **Copia literal:** la carpeta del reto copiada tal cual, sin arreglar nada, como indica el curso.
- **Escenarios inconsistentes:** manifiestos cuyo texto engaña al regex pero cuyos recursos no se resuelven entre sí.

Cada mutante del validador se confirmó con el [[oraculo-funcional]] (Docker o el clúster real), no solo con el código del propio validador — exactamente la misma disciplina de "negativa/positiva/mutante", aplicada un nivel más arriba: probar al que prueba.

## Dónde se aplicó

Las 7 semanas ([[semana-00]] a [[semana-06]]) y la caza de bugs del validador ([[validador-26-bugs]]). El detalle de cuántos mutantes y en qué estado quedaron, semana por semana, está en cada nota de semana y en `docs/semana-*/matriz-trazabilidad.md`.
