# language: es
@semana_06
Característica: Semana 06, Helm (Charts, Values, Templates, Releases): cada reto se prueba tres veces
  Una prueba solo sirve si falla cuando debe. Por eso cada reto corre tres casos con la misma
  pregunta: el chart roto del curso tiene que fallar (negativa), mi solución tiene que pasar
  (positiva) y una copia de mi solución con el defecto puesto de nuevo tiene que volver a
  fallar (mutante). Si el mutante pasa, la prueba está ciega. Además, cada uno de los 6 charts
  corregidos pasa su propio chequeo estático (helm lint + helm template + yamllint + kubectl
  apply --dry-run=server sobre el render).

  Antecedentes:
    Dado el fork del curso con los retos de la semana 06

  # Reto 01: Chart.yaml con apiVersion v1 + type: application (invalido en v1) y version sin SemVer.

  @negativa
  Escenario: Reto 01 negativa: apiVersion v1 con type application rechaza el chart en helm lint
    Dado el chart "01-chart-metadata-roto" tal como viene en el curso
    Cuando le aplico helm lint
    Entonces helm lint lo rechaza

  @positiva
  Escenario: Reto 01 positiva: con apiVersion v2 helm lint aprueba el chart y el Pod queda Ready
    Dado el chart "01-chart-metadata-roto" con mi solución
    Cuando le aplico helm lint
    Entonces helm lint lo aprueba
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-01"
    Entonces el Pod queda Running/Ready sin reinicios

  @mutante
  Escenario: Reto 01 mutante: revertir apiVersion a v1 lo vuelve a rechazar en helm lint
    Dado el chart "01-chart-metadata-roto" con mi solución
    Y le reintroduzco el defecto en "Chart.yaml":
      | antes | despues |
      | apiVersion: v2 | apiVersion: v1 |
    Cuando le aplico helm lint
    Entonces helm lint lo rechaza

  @positiva
  Escenario: Chequeo estático reto 01: helm lint, helm template, yamllint y dry-run server
    Dado el chart "01-chart-metadata-roto" corregido (solo para chequeo estático)
    Cuando le aplico helm lint, helm template, yamllint y kubectl apply --dry-run=server
    Entonces los 4 chequeos estáticos pasan

  # Reto 02: el Deployment lee ".Values.imagen.tag" (typo); la clave real es ".Values.image.tag".

  @negativa
  Escenario: Reto 02 negativa: la clave .Values.imagen.tag rota rechaza el chart en lint e instalación
    Dado el chart "02-template-values-roto" tal como viene en el curso
    Cuando le aplico helm lint
    Entonces helm lint lo rechaza
    Cuando intento instalarlo con helm
    Entonces la instalación falla

  @positiva
  Escenario: Reto 02 positiva: con .Values.image.tag el chart pasa helm lint y el Pod queda Ready con nginx:alpine
    Dado el chart "02-template-values-roto" con mi solución
    Cuando le aplico helm lint
    Entonces helm lint lo aprueba
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-02"
    Entonces el Pod queda Running/Ready sin reinicios con la imagen "nginx:alpine"

  @mutante
  Escenario: Reto 02 mutante: revertir la clave a .Values.imagen.tag lo vuelve a romper
    Dado el chart "02-template-values-roto" con mi solución
    Y le reintroduzco el defecto en "templates/deployment.yaml":
      | antes | despues |
      | image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}" | image: "{{ .Values.image.repository }}:{{ .Values.imagen.tag }}" |
    Cuando le aplico helm lint
    Entonces helm lint lo rechaza

  @positiva
  Escenario: Chequeo estático reto 02: helm lint, helm template, yamllint y dry-run server
    Dado el chart "02-template-values-roto" corregido (solo para chequeo estático)
    Cuando le aplico helm lint, helm template, yamllint y kubectl apply --dry-run=server
    Entonces los 4 chequeos estáticos pasan

  # Reto 03: el bloque resources se inyecta con toYaml SIN nindent -> YAML invalido.

  @negativa
  Escenario: Reto 03 negativa: sin nindent el YAML renderizado queda inválido y la instalación falla
    Dado el chart "03-template-indentacion-nindent" tal como viene en el curso
    Cuando le aplico helm template y yamllint al resultado
    Entonces helm template o yamllint lo rechazan
    Cuando intento instalarlo con helm
    Entonces la instalación falla

  @positiva
  Escenario: Reto 03 positiva: con nindent 12 el YAML es válido y el Pod queda Ready con el resources correcto
    Dado el chart "03-template-indentacion-nindent" con mi solución
    Cuando le aplico helm template y yamllint al resultado
    Entonces helm template y yamllint lo aprueban
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-03"
    Entonces el Pod queda Running/Ready sin reinicios y con resources.requests.cpu en "25m"

  @mutante
  Escenario: Reto 03 mutante: quitar nindent 12 lo vuelve a romper
    Dado el chart "03-template-indentacion-nindent" con mi solución
    Y le reintroduzco el defecto en "templates/deployment.yaml" sin línea de comentario:
      | antes | despues |
      | {{- toYaml .Values.resources \| nindent 12 }} | {{- toYaml .Values.resources }} |
    Cuando le aplico helm template y yamllint al resultado
    Entonces helm template o yamllint lo rechazan

  @positiva
  Escenario: Chequeo estático reto 03: helm lint, helm template, yamllint y dry-run server
    Dado el chart "03-template-indentacion-nindent" corregido (solo para chequeo estático)
    Cuando le aplico helm lint, helm template, yamllint y kubectl apply --dry-run=server
    Entonces los 4 chequeos estáticos pasan

  # Reto 04: el Service tiene selector equivocado (app: reto-04-equivocado) y targetPort 8080
  # (Nginx escucha en 80) -> Endpoints vacios / connection refused.

  @negativa
  Escenario: Reto 04 negativa: selector equivocado deja los Endpoints vacíos
    Dado el chart "04-service-port-mismatch" tal como viene en el curso
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-04-web"
    Y pregunto los Endpoints del Service "reto-04-svc"
    Entonces los Endpoints están vacíos

  @positiva
  Escenario: Reto 04 positiva: con selector y targetPort corregidos los Endpoints no están vacíos y el Service responde
    Dado el chart "04-service-port-mismatch" con mi solución
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-04-web"
    Y espero 3 segundos
    Y pregunto los Endpoints del Service "reto-04-svc"
    Y arranco un Pod cliente curl y le pido al Service "reto-04-svc" en el puerto 80
    Entonces los Endpoints no están vacíos y el Service responde

  @mutante
  Escenario: Reto 04 mutante: revertir el selector del Service lo vuelve a vaciar los Endpoints
    Dado el chart "04-service-port-mismatch" con mi solución
    Y le reintroduzco el defecto en "templates/service.yaml":
      | antes | despues |
      | app: reto-04-web | app: reto-04-equivocado |
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-04-web"
    Y pregunto los Endpoints del Service "reto-04-svc"
    Entonces los Endpoints están vacíos

  @positiva
  Escenario: Chequeo estático reto 04: helm lint, helm template, yamllint y dry-run server
    Dado el chart "04-service-port-mismatch" corregido (solo para chequeo estático)
    Cuando le aplico helm lint, helm template, yamllint y kubectl apply --dry-run=server
    Entonces los 4 chequeos estáticos pasan

  # Reto 05: el hook "helm test" apunta al puerto fijo 9999 en vez del puerto real del Service.

  @negativa
  Escenario: Reto 05 negativa: el puerto fijo 9999 del hook de prueba hace fallar helm test
    Dado el chart "05-helm-hook-test-roto" tal como viene en el curso
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-05-web"
    Y le corro helm test
    Entonces helm test termina en Phase: Failed

  @positiva
  Escenario: Reto 05 positiva: con el puerto real del Service helm test termina en Phase: Succeeded
    Dado el chart "05-helm-hook-test-roto" con mi solución
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-05-web"
    Y le corro helm test
    Entonces helm test termina en Phase: Succeeded

  @mutante
  Escenario: Reto 05 mutante: revertir el hook al puerto fijo 9999 lo vuelve a hacer fallar
    Dado el chart "05-helm-hook-test-roto" con mi solución
    Y le reintroduzco el defecto en "templates/tests/test-connection.yaml":
      | antes | despues |
      | args: ["-qO-", "http://{{ .Release.Name }}-reto-05-svc:{{ .Values.service.port }}"] | args: ["-qO-", "http://{{ .Release.Name }}-reto-05-svc:9999"] |
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-05-web"
    Y le corro helm test
    Entonces helm test termina en Phase: Failed

  @positiva
  Escenario: Chequeo estático reto 05: helm lint, helm template, yamllint y dry-run server
    Dado el chart "05-helm-hook-test-roto" corregido (solo para chequeo estático)
    Cuando le aplico helm lint, helm template, yamllint y kubectl apply --dry-run=server
    Entonces los 4 chequeos estáticos pasan

  # Reto 06: flujo completo de CLI pedido explícitamente por el curso: install v1 (tag
  # alpine), upgrade con un values-prod.yaml roto (tag inexistente, ErrImagePull/
  # ImagePullBackOff), historial, rollback a la revisión buena, y upgrade con el
  # values-prod.yaml corregido como cierre del reto.

  @positiva
  Escenario: Reto 06 positiva + flujo CLI completo: install v1, upgrade a un tag roto, historial, rollback, y upgrade a values-prod.yaml corregido
    Dado el chart "06-helm-cli-upgrade-rollback" con mi solución
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-06-web"
    Entonces el Pod queda Running/Ready sin reinicios
    Cuando actualizo el release con helm upgrade usando "values-prod.yaml" tal como viene en el curso
    Y espero 8 segundos
    Entonces algún Pod con la etiqueta "app=reto-06-web" tiene ErrImagePull o ImagePullBackOff
    Cuando reviso el historial del release
    Entonces el historial tiene al menos 2 revisiones
    Cuando deshago el release a la revisión 1
    Y espero el Pod con la etiqueta "app=reto-06-web"
    Entonces el Pod queda Running/Ready sin reinicios con la imagen "nginx:alpine"
    Cuando actualizo el release con helm upgrade usando "values-prod.yaml" con mi solución
    Y espero el Pod con la etiqueta "app=reto-06-web"
    Entonces el Deployment "reto-06" queda con 2 réplicas listas

  @mutante
  Escenario: Reto 06 mutante: revertir el tag de values-prod.yaml a la versión fantasma vuelve a romper el upgrade
    Dado el chart "06-helm-cli-upgrade-rollback" con mi solución
    Y le reintroduzco el defecto en "values-prod.yaml":
      | antes | despues |
      | tag: alpine | tag: version-fantasma-999 |
    Cuando lo instalo con helm y espero el Pod con la etiqueta "app=reto-06-web"
    Y actualizo el release con helm upgrade usando "values-prod.yaml" ya mutado
    Y espero 8 segundos
    Entonces algún Pod con la etiqueta "app=reto-06-web" tiene ErrImagePull o ImagePullBackOff

  @positiva
  Escenario: Chequeo estático reto 06: helm lint, helm template, yamllint y dry-run server
    Dado el chart "06-helm-cli-upgrade-rollback" corregido (solo para chequeo estático)
    Cuando le aplico helm lint, helm template, yamllint y kubectl apply --dry-run=server
    Entonces los 4 chequeos estáticos pasan
