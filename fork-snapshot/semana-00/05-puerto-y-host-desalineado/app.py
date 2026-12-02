import http.server
import json
import os
import sys

# --- Diagnóstico QA (criguex) ---
# Reproducido con el original: 'docker run -d -p 18005:8080 --name kcqa-05-orig kcqa-05-orig'
# quedó 'Up' según 'docker ps', pero 'curl -sS -o /dev/null -w "%{http_code}"
# http://localhost:18005' devolvió un error de conexión (connection refused / empty reply),
# nunca un 200.
# Causa raíz (vista con 'docker logs' + lectura de este archivo): el proceso escuchaba en
# PORT=5000 (no 8080, el puerto que mapea 'docker run -p 8080:8080') y además en
# HOST="127.0.0.1", que dentro del contenedor es el loopback *interno* y rechaza cualquier
# tráfico reenviado por Docker desde fuera del contenedor.
# ✅ FIX: PORT=8080 (coincide con EXPOSE del Dockerfile y con el mapeo '-p 8080:8080') y
# HOST="0.0.0.0" (todas las interfaces de red del contenedor), para aceptar el tráfico
# reenviado por el mapeo de puertos. Verificado con: curl http://localhost:8080 -> 200.
PORT = int(os.environ.get("PORT", 8080))

HOST = "0.0.0.0"


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.end_headers()
        respuesta = {
            "estado": "conectado",
            "mensaje": "🎉 ¡Felicidades! Lograste alinear el Host y el Puerto en Docker.",
            "host": HOST,
            "puerto": PORT
        }
        self.wfile.write(json.dumps(respuesta, indent=2, ensure_ascii=False).encode("utf-8"))

    def log_message(self, formato, *args):
        sys.stdout.write(f"[{self.log_date_time_string()}] {formato % args}\n")
        sys.stdout.flush()


if __name__ == "__main__":
    print(f"🚀 Iniciando servidor en http://{HOST}:{PORT}...")
    servidor = http.server.HTTPServer((HOST, PORT), Handler)
    servidor.serve_forever()
