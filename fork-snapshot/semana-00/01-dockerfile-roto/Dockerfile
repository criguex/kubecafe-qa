# 🚨 RETO 1 DOCKER (Nivel Fácil): El contenedor que se apaga solo al instante 🚨
# Síntoma: Haces 'docker build -t reto-docker-01 .' y la imagen compila bien.
#          Sin embargo, al hacer 'docker run -d -p 8080:80 reto-docker-01' y luego 'docker ps',
#          ¡el contenedor NO aparece corriendo!
# Pista: Ejecuta 'docker ps -a' para ver su código de salida.
#        ¿Por qué el proceso de Nginx en CMD se envía a segundo plano y mata al contenedor?
#        Recuerda: en Docker, el proceso principal (PID 1) debe correr en PRIMER PLANO (foreground).
#
# --- Diagnóstico QA (criguex) ---
# Reproducido con el original: 'docker build' compiló sin errores, pero
# 'docker run -d -p 18001:80 --name kcqa-01-orig kcqa-01-orig' seguido de 'docker ps -a'
# mostró 'Exited (0) ... segundos atrás'.
# Causa raíz confirmada con 'docker logs kcqa-01-orig': nginx arranca, hace fork a segundo
# plano (modo demonio, su comportamiento por defecto) y el proceso que Docker usa como PID 1
# termina de inmediato -> Docker interpreta "trabajo terminado" y apaga el contenedor.
# Ajuste aplicado: se cambia CMD para forzar a Nginx a correr en PRIMER PLANO con la
# directiva 'daemon off;', de modo que el proceso maestro de nginx se quede como PID 1.

FROM nginx:alpine

COPY index.html /usr/share/nginx/html/index.html

EXPOSE 80

# ✅ FIX: 'daemon off;' evita que nginx haga fork; el proceso maestro queda como PID 1 y
# el contenedor permanece "Up" (verificado con 'docker ps' + 'docker inspect -f {{.State.Running}}').
CMD ["nginx", "-g", "daemon off;"]
