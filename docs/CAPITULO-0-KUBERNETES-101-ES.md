# Capítulo 0: Kubernetes 101 — La Cafetería Automática

**Tiempo de lectura:** ~20 minutos  
**Requisito previo:** Ninguno. No necesitas saber nada de programación.

---

## ¿Qué es Kubernetes?

Imagina que tienes una cafetería pequeña en una esquina. **Tú mismo** haces el café, sirves a los clientes, limpias las máquinas y decides cuándo abrir y cerrar.

Funciona bien... hasta que un día tienes tanto éxito que llegan 1,000 clientes por día.

Ahora tienes un problema:
- Una sola máquina de café **no alcanza**.
- Si la máquina falla, **todo se colapsa**.
- Necesitas abrir más sucursales.
- ¿Quién controla todo? ¿Tú solo? Es imposible.

**Entonces contratas un GERENTE AUTOMÁTICO** que hace esto por ti:
- Decide cuántas máquinas de café necesitas (5, 10, 20)
- Repara máquinas que se dañan
- Redistribuye clientes si una sucursal está llena
- Verifica cada 10 segundos: "¿Todas las máquinas están bien?"
- Si una máquina falla: **la reinicia automáticamente**

**Eso es Kubernetes.**

> **Kubernetes = El gerente automático de tu cafetería.**

No tienes que hacer nada. Solo le dices: "Quiero 5 máquinas de café corriendo siempre" y Kubernetes se encarga del resto.

---

## Los 5 Conceptos Clave

### A. Pod = Máquina de Café

**En la cafetería:**
Una máquina de café es donde ocurre la magia. Dentro de ella:
- Entra agua fría
- Entra grano de café molido
- Sale café caliente

**En Kubernetes:**
Un Pod es el lugar donde corre tu aplicación. Dentro de un Pod:
- Entra una petición HTTP (request)
- Corre tu código (Node.js, Python, Java, etc.)
- Sale una respuesta

**Analogía directa:**
> **Una máquina de café es un Pod. Un Pod es una máquina de café.**

**Ejemplo real:**
Tienes una aplicación web (un servidor Nginx que sirve páginas web). En Kubernetes, esa aplicación corre **dentro de un Pod**. El Pod es el contenedor que empaqueta tu aplicación y la hace correr.

**Dato importante:** Un Pod típicamente contiene **1 aplicación**. Es como tener una máquina de café que solo hace espresso, nada más.

---

### B. Service = Mostrador/Caja

**En la cafetería:**
El mostrador es el punto de acceso. Los clientes no entran a la trastienda para buscar café. Van al mostrador, piden, pagan y reciben.

**En Kubernetes:**
Un Service es el punto de acceso a tu aplicación. Los usuarios no llaman directamente a un Pod. Acceden a través de un Service.

**El flujo:**

```
Cliente
  ↓
Service (mostrador)
  ↓
Pod 1 (máquina 1)
Pod 2 (máquina 2)
Pod 3 (máquina 3)
```

**Pregunta:** ¿Qué pasa si un Pod falla?

**Respuesta:** El Service ve que un Pod está muerto y **automáticamente redistribuye el tráfico a los Pods que siguen vivos**. El cliente ni se entera. Es como si un camarero se enferma, el mostrador simplemente usa otro camarero.

---

### C. Deployment = Jefe de Cocina

**En la cafetería:**
El jefe de cocina es responsable de que haya máquinas funcionando.

Dice: **"Quiero 5 máquinas de café corriendo en todo momento."**

Si una se daña:
- El jefe se da cuenta
- Ordena repararla O compra una nueva
- Se asegura que haya 5 máquinas nuevamente

**En Kubernetes:**
Un Deployment es exactamente esto. Dices:

```
Deployment: "Quiero 5 Pods de Nginx corriendo siempre"
```

¿Qué pasa?

1. Kubernetes crea 5 Pods
2. Los monitorea constantemente
3. Si 1 Pod muere → automáticamente crea 1 nuevo
4. Siempre hay 5

**Ejemplo en tiempo real:**

```
Deployment desea: 5 Pods
Estado actual:    5 Pods ✓ (todo bien)

---

(Se daña 1 Pod)

Estado actual:    4 Pods
Deployment dice:  "Faltan 1 Pod"
Kubernetes acción: Crear 1 Pod nuevo

Estado actual:    5 Pods ✓ (arreglado)
```

**Esto se llama "Autorreparación" o "Self-Healing"** (en inglés). Pero en café es simple: "El jefe se asegura que siempre haya máquinas."

---

### D. ConfigMap = Recetas (Configuración)

**En la cafetería:**
La receta de café está escrita en un papel en la pared:

```
Receta Clásica:
- 30 g de grano
- 90 ml de agua
- Temperatura: 85°C
- Tiempo: 25 segundos
```

Cada máquina de café **lee esta receta y la sigue**.

**En Kubernetes:**
Un ConfigMap es un archivo que almacena configuración. Por ejemplo:

```
ConfigMap: "mi-configuracion"

API_URL = http://base-de-datos.com
PUERTO = 5000
IDIOMA = ES
```

Tu aplicación (que corre en un Pod) **lee este ConfigMap** y lo usa.

**Pregunta:** ¿Y si necesito cambiar la configuración?

**Respuesta:** Cambias el ConfigMap **sin tocar el código**. Es como cambiar la receta en la pared: todas las máquinas ahora siguen la nueva receta.

**Analogía directa:**
> **ConfigMap = Receta visible. ConfigMap = Manual de operación.**

---

### E. Secret = Receta Secreta (Contraseñas)

**En la cafetería:**
La receta secreta que solo el dueño conoce. Es tan importante que está guardada en una caja fuerte.

```
Receta Secreta de la Abuela:
- Ingrediente X (que nadie sabe cuál es)
- Procedimiento Y (que solo yo conozco)
```

**En Kubernetes:**
Un Secret es como ConfigMap, pero **encriptado**. Almacena cosas que no quieres que todos vean:

```
Secret: "credenciales-db"

DB_PASSWORD = abc123XYZ!@#
API_KEY = sk_live_51234567890
```

**Diferencia clave:**

| ConfigMap | Secret |
|-----------|--------|
| Texto plano | Encriptado |
| Para configuración pública | Para datos sensibles |
| Puedo verlo en un archivo | Protegido |

**Analogía directa:**
> **ConfigMap = Menú en la pared (todos lo ven)**  
> **Secret = Receta secreta en una caja fuerte (solo yo la veo)**

---

## ¿Por qué 5 Pods en lugar de 1?

**Escenario 1: Una sola máquina de café**

```
Clientes → Máquina de Café (única) → Café

(Se daña la máquina)

Clientes → ❌ No hay café
           ❌ Negocio cerrado
           ❌ Clientes furiosos
```

**Escenario 2: 5 máquinas de café**

```
Clientes → Mostrador → Máquina 1 ✓
                      → Máquina 2 ✓
                      → Máquina 3 ✓
                      → Máquina 4 ✓
                      → Máquina 5 ✓

(Se daña la máquina 1)

Mostrador → Máquina 2 ✓
         → Máquina 3 ✓
         → Máquina 4 ✓
         → Máquina 5 ✓

✓ Sigue habiendo café
✓ Clientes happy
✓ Negocio funciona
```

**Beneficios:**

1. **Alta Disponibilidad:** Si 1 máquina falla, las otras 4 siguen
2. **Mejor rendimiento:** 5 máquinas sirven más café que 1
3. **Sin tiempo de inactividad:** Cero interrupciones (zero downtime)

**Se llama "Alta Disponibilidad"** (en inglés: High Availability, HA).

En café simple: **"La cafetería nunca cierra."**

---

## ¿Qué es un Probe? (Verificación de Salud)

**En la cafetería:**
El gerente hace un chequeo cada 10 segundos:
- ¿La máquina está prendida?
- ¿El agua está fluyendo?
- ¿Está produciendo café o solo hace ruido?
- ¿Hay un incendio?

Si algo está mal → Llama al técnico para reparar.

**En Kubernetes:**
Kubernetes tiene 3 tipos de Probes (chequeos):

### 1. Startup Probe (¿Arrancó?)

```
Kubernetes: ¿El Pod ya terminó de iniciarse?

Pod: "Espera... estoy cargando la base de datos..."
     (5 segundos)
     "Ya estoy listo"

Kubernetes: ✓ Arrancó correctamente
```

### 2. Liveness Probe (¿Sigue vivo?)

```
Kubernetes: (Cada 10 segundos) ¿Estás vivo?

Pod: "Sí, estoy aquí"

(El Pod se congela)

Pod: (Silencio... no responde)

Kubernetes: "No responde... debe estar muerto"
            → Reinicia el Pod

Pod: (Se reinicia, regresa a la vida)
```

### 3. Readiness Probe (¿Listo para servir?)

```
Kubernetes: ¿Estás listo para recibir tráfico?

Pod: "Estoy vivo, pero aún cargo la caché"
     (Respuesta: "No estoy listo")

Kubernetes: "OK, no le mande clientes aún"

(5 segundos después)

Pod: "Caché lista. Listo para servir"

Kubernetes: "Ahora sí, mande clientes"
```

**En resumen:**
> **Kubernetes verifica cada Pod cada pocos segundos: ¿Está vivo? ¿Está listo? Si algo falla, reinicia.**

---

## ¿Qué es un Endpoint?

**En la cafetería:**
La dirección exacta donde llegar al café:

```
Sucursal Centro: Calle 50 #10-50, Medellín
Sucursal Norte:  Calle 100 #15-30, Medellín
Sucursal Sur:    Calle 10 #5-20, Medellín
```

Los clientes van a una de estas direcciones.

**En Kubernetes:**
Un Endpoint es la dirección IP y puerto exacto de un Pod:

```
Endpoint 1: 10.0.1.1:8080  (Pod 1)
Endpoint 2: 10.0.1.2:8080  (Pod 2)
Endpoint 3: 10.0.1.3:8080  (Pod 3)
```

El Service ve estos Endpoints y reparte el tráfico entre ellos.

**El flujo:**

```
Cliente
  ↓
"Quiero conectar a mi-app.com"
  ↓
Service (el gerente)
  ↓
"¿Cuáles son los Endpoints disponibles?"
  ↓
Endpoints: 10.0.1.1:8080, 10.0.1.2:8080, 10.0.1.3:8080
  ↓
Service elige uno (round-robin: 1 → 2 → 3 → 1...)
  ↓
Cliente → Endpoint 1 ✓
```

**Dato importante:**
> **Los Endpoints se crean automáticamente cuando los Pods están listos. Desaparecen si un Pod muere.**

---

## ¿Qué es un Namespace?

**En la cafetería:**
Imagina que tienes 3 cafeterías en zonas distintas y cada una tiene su propio gerente:

```
Cafetería Roja (zona 1)
- Gerente: Juan
- Máquinas: 5
- Clientes: 2,000/día

Cafetería Azul (zona 2)
- Gerente: María
- Máquinas: 10
- Clientes: 5,000/día

Cafetería Verde (zona 3)
- Gerente: Pedro
- Máquinas: 3
- Clientes: 500/día
```

Están completamente separadas. Los clientes de la Roja no van a la Azul.

**En Kubernetes:**
Un Namespace es una separación lógica de tu cluster:

```
Namespace: development
- Pods
- Services
- ConfigMaps
- Secrets

Namespace: staging
- Pods
- Services
- ConfigMaps
- Secrets

Namespace: production
- Pods
- Services
- ConfigMaps
- Secrets
```

**Cada namespace es su propio "mundo"**. No interfieren entre sí.

**Pregunta:** ¿Por qué separar?

**Respuesta:**
1. **Desarrollo:** Experimenta sin miedo a romper producción
2. **Staging:** Prueba antes de enviar a usuarios reales
3. **Producción:** El ambiente real, usuarios reales, debe ser perfecto

**Analogía directa:**
> **Namespace = Zona geográfica separada**

---

## El Flujo Completo

Ahora vamos a ver cómo todo funciona junto:

```
┌─────────────────────────────────────────────────────────┐
│                     TU CÓDIGO                           │
│                   (grano de café)                       │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ↓
┌─────────────────────────────────────────────────────────┐
│                   DOCKERFILE                            │
│            (empacar el grano en bolsa)                 │
│      Define cómo ejecutar tu aplicación                │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ↓
┌─────────────────────────────────────────────────────────┐
│                 IMAGEN DOCKER                           │
│              (bolsa de café lista)                      │
│      Tu aplicación + todas sus dependencias            │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ↓
┌─────────────────────────────────────────────────────────┐
│                      POD                                │
│            (máquina de café en marcha)                 │
│      Instancia corriendo de tu aplicación              │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ↓
┌─────────────────────────────────────────────────────────┐
│                   DEPLOYMENT                            │
│           (jefe de cocina + orden)                     │
│       "Quiero 5 Pods corriendo siempre"               │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ↓
┌──────────────────────────────────────────────────────────┐
│          KUBERNETES CREA 5 PODS AUTOMÁTICAMENTE         │
│      (5 máquinas de café listas para servir)           │
└──────────────────┬───────────────────────────────────────┘
                   │
                   ↓
┌──────────────────────────────────────────────────────────┐
│                     SERVICE                             │
│               (mostrador/caja)                          │
│        Acceso público a los 5 Pods                     │
│        Balancea carga entre ellos                      │
└──────────────────┬───────────────────────────────────────┘
                   │
                   ↓
┌──────────────────────────────────────────────────────────┐
│                   CLIENTES ACCEDEN                       │
│                                                          │
│    "Quiero visitar mi-app.com"                         │
│          (acceden a través del Service)                │
│                                                          │
│    Service reparte:                                    │
│    - Cliente 1 → Pod 1 ✓                              │
│    - Cliente 2 → Pod 2 ✓                              │
│    - Cliente 3 → Pod 3 ✓                              │
│    - Etc.                                              │
└──────────────────────────────────────────────────────────┘
```

**Lo importante:**
1. **Una sola vez:** Escribes tu código + Dockerfile
2. **Kubernetes hace el resto:** Crea Pods, gestiona Services, monitorea salud, repara automáticamente

---

## ConfigMap y Secret en Acción

Ahora veremos cómo Config y Secrets se integran:

```
┌──────────────────────────────────────────────────────────┐
│          POD (tu aplicación corriendo)                   │
│                                                          │
│    "Necesito configuración. ¿Cuál es la API_URL?"       │
│                                                          │
└──────────────────┬───────────────────────────────────────┘
                   │
         ┌─────────┴─────────┐
         ↓                   ↓
    ConfigMap           Secret
    
    API_URL=...        DB_PASSWORD=...
    PUERTO=5000        API_KEY=...
    IDIOMA=ES          
    
         ↑                   ↑
         └─────────┬─────────┘
                   │
         Tu Pod obtiene:
         - Configuración pública (ConfigMap)
         - Datos sensibles (Secret, encriptado)
         
         Ahora puede conectar a la base de datos
         Ahora puede usar APIs externas
         ¡Listo!
```

---

## Resumen en 1 Frase

> **Kubernetes es el gerente automático de tu cafetería: mantiene máquinas (Pods) corriendo, las repara si se dañan, y se asegura que los clientes siempre tengan acceso (a través de Services).**

---

## Checklist: ¿Entendiste?

- [ ] ¿Qué es un Pod? (una máquina de café)
- [ ] ¿Qué es un Service? (un mostrador)
- [ ] ¿Qué es un Deployment? (un jefe de cocina)
- [ ] ¿Qué es un ConfigMap? (recetas públicas)
- [ ] ¿Qué es un Secret? (recetas secretas, encriptadas)
- [ ] ¿Por qué 5 máquinas en lugar de 1? (Alta disponibilidad)
- [ ] ¿Qué hace un Probe? (verifica que todo esté bien)
- [ ] ¿Qué es un Endpoint? (la dirección exacta de un Pod)
- [ ] ¿Qué es un Namespace? (separación de ambientes)

Si puedes responder todas estas en café, **entendiste Kubernetes.**

---

## Próximo: Capítulo 1

En el próximo capítulo aprenderás:
- Cómo **instalar** Kubernetes en tu máquina
- Cómo **crear** tu primer Pod
- Cómo **acceder** a tu Pod desde el navegador
- Cómo **monitorear** si todo está bien

**Spoiler:** Será tan fácil como "kubectl run mi-cafe --image=nginx"

---

**Autor:** Educador de Kubernetes  
**Versión:** 1.0  
**Última actualización:** Diciembre 2024
