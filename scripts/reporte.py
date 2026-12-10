#!/usr/bin/env python3
"""Genera docs/reporte/index.html y la tabla de avance de los README desde evidencias/ (--check solo verifica)."""
import glob
import html
import json
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPORTE = os.path.join(RAIZ, "docs", "reporte", "index.html")
BANNER = os.path.join(RAIZ, "docs", "assets", "banner.svg")
READMES = {"es": os.path.join(RAIZ, "README.md"), "en": os.path.join(RAIZ, "README.en.md")}
UPSTREAM = "https://github.com/edwinbermudez91/Fundamentos-Kubernetes"
CORRIDA = re.compile(r"^\d{8}-\d{6}$")
NO_RETO = {"validador-oficial", "estaticos", "pre-chequeo"}

SEMANAS = [
    ("00", "Docker", "Docker", 5, 178),
    ("01", "Arquitectura y Pods", "Architecture and Pods", 4, 179),
    ("02", "Deployments", "Deployments", 4, 180),
    ("03", "Services y Gateway API", "Services and Gateway API", 4, 183),
    ("04", "Configuración y almacenamiento", "Configuration and storage", 5, 184),
    ("05", "Salud, recursos y RBAC", "Health, resources and RBAC", 4, 185),
    ("06", "Helm", "Helm", 6, 186),
]


def rel(ruta):
    return os.path.relpath(ruta, RAIZ).replace(os.sep, "/")


def ultima_corrida(semana):
    carpetas = [c for c in glob.glob(os.path.join(RAIZ, "evidencias", f"semana-{semana}", "*"))
                if CORRIDA.match(os.path.basename(c)) and os.path.isfile(os.path.join(c, "resultados.json"))]
    return max(carpetas) if carpetas else None


def corridas_bdd():
    carpetas = sorted(c for c in glob.glob(os.path.join(RAIZ, "evidencias", "semana-*", "pytest-bdd-*"))
                      if os.path.isfile(os.path.join(c, "resultados.json")))
    return carpetas


def cargar(carpeta):
    with open(os.path.join(carpeta, "resultados.json"), encoding="utf-8") as f:
        return json.load(f)


def datos():
    semanas = []
    for num, es, en, retos_curso, pr in SEMANAS:
        carpeta = ultima_corrida(num)
        filas = cargar(carpeta) if carpeta else []
        retos = sorted({f["reto"] for f in filas if f["reto"] not in NO_RETO})
        if carpeta and len(retos) != retos_curso:
            sys.exit(f"semana-{num}: la corrida {rel(carpeta)} cubre {len(retos)} retos y el curso tiene {retos_curso}")
        semanas.append({
            "num": num, "es": es, "en": en, "retos": retos_curso, "pr": pr,
            "carpeta": rel(carpeta) if carpeta else None, "filas": filas,
            "pasa": sum(f["estado"] == "PASA" for f in filas),
            "falla": sum(f["estado"] == "FALLA" for f in filas),
        })
    with open(os.path.join(RAIZ, "evidencias", "validador", "mutantes-bot-original.json"), encoding="utf-8") as f:
        original = json.load(f)["casos"]
    with open(os.path.join(RAIZ, "evidencias", "validador", "mutantes-bot-corregido.json"), encoding="utf-8") as f:
        corregido = {c["id"]: c for c in json.load(f)["casos"]}
    bdd = [{"carpeta": rel(c), "filas": cargar(c)} for c in corridas_bdd()]
    return semanas, original, corregido, bdd


def corrida_pf(semana="semana-pf"):
    carpetas = [c for c in corridas_bdd() if os.path.basename(os.path.dirname(c)) == semana]
    if not carpetas:
        return None
    filas = cargar(carpetas[-1])
    return {"carpeta": rel(carpetas[-1]), "retos": len({f["reto"] for f in filas}),
            "pasa": sum(f["estado"] == "PASA" for f in filas), "falla": sum(f["estado"] == "FALLA" for f in filas)}


def tabla_avance(semanas, idioma):
    if idioma == "es":
        cab = "| Semana | Tema | Retos | Última corrida del arnés | Casos | Entrega |\n|---|---|---|---|---|---|\n"
        sin = "sin corrida completa: verificada en vivo, ver [nota](docs/semana-02/NOTA.md)"
    else:
        cab = "| Week | Topic | Challenges | Latest harness run | Cases | Submission |\n|---|---|---|---|---|---|\n"
        sin = "no complete run: verified live, see [note](docs/semana-02/NOTA.md)"
    filas = []
    for s in semanas:
        corrida = f"[`{os.path.basename(s['carpeta'])}`]({s['carpeta']})" if s["carpeta"] else sin
        etiqueta = ("PASA", "FALLA") if idioma == "es" else ("PASS", "FAIL")
        casos = f"{s['pasa']} {etiqueta[0]} · {s['falla']} {etiqueta[1]}" if s["carpeta"] else "—"
        tema = s["es"] if idioma == "es" else s["en"]
        filas.append(f"| {s['num']} | {tema} | {s['retos']} | {corrida} | {casos} | [PR #{s['pr']}]({UPSTREAM}/pull/{s['pr']}) |")
    etiqueta = ("PASA", "FALLA") if idioma == "es" else ("PASS", "FAIL")
    extras = [("semana-pf", "PF", "Proyecto Final: KubeCafé Express", "Final Project: KubeCafé Express", 222),
              ("semana-pfp", "PF+", "Proyecto Final: bonus Producción", "Final Project: Production bonus", 230)]
    pf_pasa = pf_falla = 0
    for semana, marca, tema_es, tema_en, pr in extras:
        pf = corrida_pf(semana)
        if pf:
            pf_pasa += pf["pasa"]
            pf_falla += pf["falla"]
            filas.append(f"| {marca} | {tema_es if idioma == 'es' else tema_en} | {pf['retos']} | [`{os.path.basename(pf['carpeta'])}`]({pf['carpeta']}/pytest.log) (pytest-bdd) | "
                         f"{pf['pasa']} {etiqueta[0]} · {pf['falla']} {etiqueta[1]} | [PR #{pr}]({UPSTREAM}/pull/{pr}) |")
    total_retos = sum(s["retos"] for s in semanas)
    pasa = sum(s["pasa"] for s in semanas)
    falla = sum(s["falla"] for s in semanas)
    pie = (f"\n\n**{total_retos} retos** semanales: {pasa} casos PASA y {falla} FALLA en la última corrida de cada semana. "
           f"El Proyecto Final y su bonus suman {pf_pasa} casos PASA y {pf_falla} FALLA más, en pytest-bdd. "
           "Tabla generada por `scripts/reporte.py` desde `evidencias/`; el CI falla si deja de coincidir."
           if idioma == "es" else
           f"\n\n**{total_retos} weekly challenges**: {pasa} cases PASS and {falla} FAIL in the latest run of each week. "
           f"The Final Project and its bonus add {pf_pasa} more cases PASS and {pf_falla} FAIL, in pytest-bdd. "
           "Table generated by `scripts/reporte.py` from `evidencias/`; CI fails if it drifts.")
    return cab + "\n".join(filas) + pie


def reemplazar_bloque(texto, nombre, bloque):
    patron = re.compile(rf"<!-- {nombre}:inicio -->\n.*?<!-- {nombre}:fin -->", re.S)
    if not patron.search(texto):
        sys.exit(f"falta el bloque <!-- {nombre}:inicio --> ... <!-- {nombre}:fin -->")
    return patron.sub(lambda m: f"<!-- {nombre}:inicio -->\n" + bloque + f"\n<!-- {nombre}:fin -->", texto)


def resumen_bdd(b):
    log = open(os.path.join(RAIZ, b["carpeta"], "pytest.log"), encoding="utf-8").read()
    final = re.search(r"=+ (.*?) in ([\d.]+)s", log)
    entorno = {}
    for linea in open(os.path.join(RAIZ, b["carpeta"], "entorno.txt"), encoding="utf-8"):
        if ":" in linea:
            k, v = linea.split(":", 1)
            entorno[k.strip()] = v.strip()
    return final.group(1), final.group(2), entorno


def entorno_bdd(ent):
    partes = []
    if ent.get("docker"):
        partes.append(ent["docker"].replace("Docker version ", "Docker ").split(",")[0])
    if ent.get("Server Version"):
        partes.append("Kubernetes " + ent["Server Version"])
    helm = re.search(r'Version:"(v[\d.]+)"', ent.get("helm", ""))
    if helm:
        partes.append("Helm " + helm.group(1))
    partes.append(f"pytest {ent.get('pytest', '?')}, pytest-bdd {ent.get('pytest-bdd', '?')}")
    if "corrida_ci" in ent:
        donde = "GitHub Actions"
    elif "corrida_war" in ent or "microsoft" in ent.get("sistema", "").lower():
        donde = "war"
    elif ent.get("sistema", "").startswith("Darwin"):
        donde = "Mac mini"
    else:
        donde = "?"
    return donde, ", ".join(partes)


def tabla_bdd(bdd, idioma):
    if not bdd:
        return "Sin corridas de pytest-bdd en evidencias/." if idioma == "es" else "No pytest-bdd runs in evidencias/."
    cab = ("| Corrida | Dónde | pytest | Duración | Casos en resultados.json | Entorno |\n|---|---|---|---|---|---|\n" if idioma == "es" else
           "| Run | Where | pytest | Duration | Cases in resultados.json | Environment |\n|---|---|---|---|---|---|\n")
    filas = []
    for b in bdd:
        final, segundos, ent = resumen_bdd(b)
        pasa = sum(f["estado"] == "PASA" for f in b["filas"])
        falla = sum(f["estado"] == "FALLA" for f in b["filas"])
        etiqueta = ("PASA", "FALLA") if idioma == "es" else ("PASS", "FAIL")
        donde, entorno = entorno_bdd(ent)
        filas.append(f"| [`{b['carpeta'].split('/')[1]}/{os.path.basename(b['carpeta'])}`]({b['carpeta']}/pytest.log) | {donde} | {final} | {segundos} s | "
                     f"{pasa} {etiqueta[0]} · {falla} {etiqueta[1]} | {entorno} |")
    return cab + "\n".join(filas)


def corridas_mutacion():
    """Última corrida de mutación de cada semana (evidencias/mutacion/<semana>/<fecha>/resultados.json)."""
    ultimas = []
    for sem in sorted(glob.glob(os.path.join(RAIZ, "evidencias", "mutacion", "[0-9][0-9]"))):
        carpetas = [c for c in glob.glob(os.path.join(sem, "*"))
                    if CORRIDA.match(os.path.basename(c)) and os.path.isfile(os.path.join(c, "resultados.json"))]
        if carpetas:
            ultimas.append(max(carpetas))
    return ultimas


def datos_mutacion():
    """Cruza cada sobreviviente con evidencias/mutacion/clasificacion.json; un sobreviviente sin clasificar
    o una clasificación de un mutante que ya no sobrevive hacen fallar el reporte (nunca se ocultan)."""
    ruta = os.path.join(RAIZ, "evidencias", "mutacion", "clasificacion.json")
    clasificacion = json.load(open(ruta, encoding="utf-8"))["mutantes"] if os.path.exists(ruta) else {}
    filas, vivos = [], set()
    for carpeta in corridas_mutacion():
        resultados = cargar(carpeta)
        conteo = {"equivalente": 0, "fuera_de_alcance": 0, "entorno": 0, "sin_clasificar": 0}
        for r in resultados:
            if r["veredicto"] == "muerto":
                continue
            if r["veredicto"] != "sobrevive":
                sys.exit(f"{rel(carpeta)}: veredicto inesperado {r['veredicto']!r} en {r['mutante']}")
            vivos.add(r["mutante"])
            clase = clasificacion.get(r["mutante"], {}).get("clase", "sin_clasificar")
            conteo[clase] += 1
        entorno = {}
        for linea in open(os.path.join(carpeta, "entorno.txt"), encoding="utf-8"):
            if ":" in linea:
                k, v = linea.split(":", 1)
                entorno[k.strip()] = v.strip()
        filas.append({"carpeta": rel(carpeta), "semana": os.path.basename(os.path.dirname(carpeta)),
                      "total": len(resultados), "muertos": sum(r["veredicto"] == "muerto" for r in resultados),
                      "conteo": conteo, "corrida_ci": entorno.get("corrida_ci")})
    sobrantes = sorted(set(clasificacion) - vivos)
    if sobrantes:
        sys.exit("clasificacion.json clasifica mutantes que ya no sobreviven: " + ", ".join(sobrantes))
    return filas


def tabla_mutacion(filas, idioma):
    if not filas:
        return "Sin corridas de mutación en evidencias/mutacion/." if idioma == "es" else "No mutation runs in evidencias/mutacion/."
    es = idioma == "es"
    cab = ("| Semana | Corrida | Mutantes | Muertos | Sobreviven: equivalentes · fuera del alcance · entorno · sin clasificar | Puntaje | Sin equivalentes |\n"
           if es else
           "| Week | Run | Mutants | Killed | Survive: equivalent · out of scope · environment · unclassified | Score | Without equivalents |\n")
    cab += "|---|---|---|---|---|---|---|\n"
    lineas = []
    for f in filas:
        c = f["conteo"]
        utiles = f["total"] - c["equivalente"]
        ci = f" ([CI](https://github.com/criguex/kubecafe-qa/actions/runs/{f['corrida_ci']}))" if f["corrida_ci"] else ""
        lineas.append(f"| {f['semana']} | [`{os.path.basename(f['carpeta'])}`]({f['carpeta']}/resultados.json){ci} | {f['total']} | {f['muertos']} | "
                      f"{c['equivalente']} · {c['fuera_de_alcance']} · {c['entorno']} · {c['sin_clasificar']} | "
                      f"{100 * f['muertos'] / f['total']:.0f} % | {f['muertos']}/{utiles} = {100 * f['muertos'] / utiles:.0f} % |")
    pie = ("\n\nCada sobreviviente está clasificado a mano, con su motivo, en [`evidencias/mutacion/clasificacion.json`](evidencias/mutacion/clasificacion.json). "
           "«Sin equivalentes» descuenta solo los que no cambian lo que el reto pide; los de fuera del alcance y de entorno siguen contando como vivos. "
           "Tabla generada por `scripts/reporte.py`; el CI falla si un sobreviviente queda sin clasificar."
           if es else
           "\n\nEvery survivor is classified by hand, with its reason, in [`evidencias/mutacion/clasificacion.json`](evidencias/mutacion/clasificacion.json). "
           "\"Without equivalents\" only discounts mutants that do not change what the challenge asks for; out-of-scope and environment survivors still count as alive. "
           "Table generated by `scripts/reporte.py`; CI fails if a survivor is left unclassified.")
    return cab + "\n".join(lineas) + pie


def e(texto):
    return html.escape(str(texto), quote=True)


def enlace_evidencia(ruta):
    if "{" in ruta:
        base = ruta.split("{")[0]
        return f'<a href="../../{e(base)}">{e(ruta)}</a>'
    return f'<a href="../../{e(ruta)}">{e(os.path.basename(ruta))}</a>'


def tabla_filas(filas):
    out = ['<div class="tw"><table><thead><tr><th data-es="Reto" data-en="Challenge">Reto</th><th data-es="Caso" data-en="Case">Caso</th>'
           '<th data-es="Esperado" data-en="Expected">Esperado</th><th data-es="Obtenido" data-en="Observed">Obtenido</th>'
           '<th data-es="Estado" data-en="Status">Estado</th><th data-es="Evidencia" data-en="Evidence">Evidencia</th></tr></thead><tbody>']
    for f in filas:
        clase = {"PASA": "ok", "FALLA": "ko"}.get(f["estado"], "info")
        out.append(f'<tr><td>{e(f["reto"])}</td><td>{e(f["caso"])}</td><td>{e(f["esperado"])}</td>'
                   f'<td>{e(f["obtenido"])}</td><td><span class="b {clase}">{e(f["estado"])}</span></td>'
                   f'<td>{enlace_evidencia(f["evidencia"])}</td></tr>')
    out.append("</tbody></table></div>")
    return "\n".join(out)


def generar_html(semanas, original, corregido, bdd):
    total_retos = sum(s["retos"] for s in semanas)
    pasa = sum(s["pasa"] for s in semanas)
    falla = sum(s["falla"] for s in semanas)
    fp = sum(c["veredicto"] == "FALSO POSITIVO" for c in original)
    fn = sum(c["veredicto"] == "FALSO NEGATIVO" for c in original)
    ok_corr = sum(c["veredicto"] == "bot correcto" for c in corregido.values())
    con_corrida = sum(1 for s in semanas if s["carpeta"])

    secciones = []
    for s in semanas:
        cab = (f'<h3>Semana {s["num"]} · <span data-es="{e(s["es"])}" data-en="{e(s["en"])}">{e(s["es"])}</span></h3>')
        if not s["carpeta"]:
            secciones.append(f'<section id="s{s["num"]}">{cab}<p class="muted" data-es="Sin corrida completa del arnés: la corrida coincidió con un incidente del clúster y no se publica como veredicto. Los 4 retos se reverificaron en vivo; ver docs/semana-02/NOTA.md." '
                             f'data-en="No complete harness run: it overlapped a cluster incident and is not published as a verdict. The 4 challenges were re-verified live; see docs/semana-02/NOTA.md.">'
                             f'Sin corrida completa del arnés.</p><p><a href="../semana-02/NOTA.md">docs/semana-02/NOTA.md</a></p></section>')
            continue
        meta = (f'<p class="muted"><a href="../../{e(s["carpeta"])}">{e(s["carpeta"])}</a> · '
                f'{s["pasa"]} PASA · {s["falla"]} FALLA · <a href="{UPSTREAM}/pull/{s["pr"]}">PR #{s["pr"]}</a></p>')
        secciones.append(f'<section id="s{s["num"]}">{cab}{meta}{tabla_filas(s["filas"])}</section>')

    bdd_html = ""
    if bdd:
        partes = []
        for b in bdd:
            p = sum(f["estado"] == "PASA" for f in b["filas"])
            partes.append(f'<p class="muted"><a href="../../{e(b["carpeta"])}">{e(b["carpeta"])}</a> · {p} PASA · {sum(f['estado'] == 'FALLA' for f in b['filas'])} FALLA</p>' + tabla_filas(b["filas"]))
        bdd_html = ('<section id="bdd"><h2 data-es="pytest-bdd (Screenplay)" data-en="pytest-bdd (Screenplay)">pytest-bdd (Screenplay)</h2>'
                    '<p data-es="Las mismas aserciones del arnés, escritas como escenarios Gherkin y ejecutadas con pytest-bdd: en GitHub Actions con Kind y, para Gateway API, en el clúster del curso con Cilium." '
                    'data-en="The same assertions as the harness, written as Gherkin scenarios and run with pytest-bdd: on GitHub Actions with Kind and, for Gateway API, on the course cluster with Cilium.">'
                    'Las mismas aserciones del arnés, escritas como escenarios Gherkin y ejecutadas con pytest-bdd: en GitHub Actions con Kind y, para Gateway API, en el clúster del curso con Cilium.</p>'
                    + "\n".join(partes) + "</section>")

    filas_val = []
    for c in original:
        cc = corregido.get(c["id"], {})
        clase = "ko" if c["veredicto"] != "bot correcto" else "ok"
        filas_val.append(f'<tr><td>{e(c["id"])}</td><td>{e(c["semana"])} / {e(c["reto"])}</td><td>{e(c["titulo"])}</td>'
                         f'<td>{e(c["espera"])}</td><td>{e(c["obtenido"])}</td><td><span class="b {clase}">{e(c["veredicto"])}</span></td>'
                         f'<td><span class="b {"ok" if cc.get("veredicto") == "bot correcto" else "ko"}">{e(cc.get("veredicto", "—"))}</span></td></tr>')

    return f"""<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>kubecafe-qa · reporte</title>
<style>
:root{{--bg:#F4F7F5;--panel:#FFFFFF;--ink:#071B2B;--muted:#4A6572;--line:#D5E0E4;--mint:#0E9F7E;--coral:#C8473C;--chip:#E6F4EF}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#071B2B;--panel:#0D2638;--ink:#F4F7F5;--muted:#ABC0C8;--line:#214456;--mint:#55DFBD;--coral:#FB8176;--chip:#123448}}}}
:root[data-theme="dark"]{{--bg:#071B2B;--panel:#0D2638;--ink:#F4F7F5;--muted:#ABC0C8;--line:#214456;--mint:#55DFBD;--coral:#FB8176;--chip:#123448}}
*{{box-sizing:border-box}}
body{{margin:0;background:var(--bg);color:var(--ink);font:15px/1.5 -apple-system,"Segoe UI",Helvetica,Arial,sans-serif}}
header{{border-left:6px solid var(--mint);padding:28px 16px 18px;max-width:1100px;margin:0 auto}}
main{{max-width:1100px;margin:0 auto;padding:0 16px 48px}}
h1{{margin:0;font-size:28px}} h2{{margin:36px 0 8px;font-size:20px}} h3{{margin:28px 0 4px;font-size:17px}}
.muted{{color:var(--muted)}} a{{color:var(--mint)}}
.tools{{display:flex;gap:8px;margin-top:12px}} button{{background:var(--panel);color:var(--ink);border:1px solid var(--line);border-radius:8px;padding:6px 12px;font:inherit;cursor:pointer}}
.cards{{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:12px;margin:18px 0}}
.card{{background:var(--panel);border:1px solid var(--line);border-radius:12px;padding:14px}}
.card b{{display:block;font-size:26px}} .card span{{color:var(--muted);font-size:13px}}
.tw{{overflow-x:auto;border:1px solid var(--line);border-radius:10px;background:var(--panel)}}
table{{border-collapse:collapse;width:100%;font-size:13px}}
th,td{{text-align:left;vertical-align:top;padding:7px 9px;border-bottom:1px solid var(--line)}}
th{{position:sticky;top:0;background:var(--chip)}}
td:nth-child(3),td:nth-child(4){{min-width:220px}}
.b{{display:inline-block;border-radius:999px;padding:1px 8px;font-weight:700;font-size:12px;white-space:nowrap}}
.ok{{background:var(--chip);color:var(--mint)}} .ko{{background:var(--chip);color:var(--coral)}} .info{{background:var(--chip);color:var(--muted)}}
nav a{{margin-right:10px;white-space:nowrap}}
</style>
</head>
<body>
<header>
<h1>kubecafe-qa · <span data-es="reporte de evidencia" data-en="evidence report">reporte de evidencia</span></h1>
<p class="muted" data-es="Generado por scripts/reporte.py a partir de evidencias/. Cada fila enlaza el log que la produjo." data-en="Generated by scripts/reporte.py from evidencias/. Every row links the log that produced it.">Generado por scripts/reporte.py a partir de evidencias/. Cada fila enlaza el log que la produjo.</p>
<div class="tools"><button id="lang">English</button><button id="theme" data-es="Tema" data-en="Theme">Tema</button></div>
</header>
<main>
<div class="cards">
<div class="card"><b>{total_retos}</b><span data-es="retos del curso, 7 semanas" data-en="course challenges, 7 weeks">retos del curso, 7 semanas</span></div>
<div class="card"><b>{pasa} / {pasa + falla}</b><span data-es="casos PASA en la última corrida de {con_corrida} semanas" data-en="cases PASS in the latest run of {con_corrida} weeks">casos PASA en la última corrida de {con_corrida} semanas</span></div>
<div class="card"><b>{fp} + {fn}</b><span data-es="falsos positivos + falsos negativos del validador del curso, de {len(original)} mutantes" data-en="false positives + false negatives in the course validator, out of {len(original)} mutants">falsos positivos + falsos negativos del validador del curso, de {len(original)} mutantes</span></div>
<div class="card"><b>{ok_corr} / {len(corregido)}</b><span data-es="mutantes bien calificados con el arreglo (PR #182)" data-en="mutants graded correctly with the fix (PR #182)">mutantes bien calificados con el arreglo (PR #182)</span></div>
</div>
<nav>{" ".join(f'<a href="#s{s["num"]}">Semana {s["num"]}</a>' for s in semanas)} <a href="#validador" data-es="Validador" data-en="Validator">Validador</a>{' <a href="#bdd">pytest-bdd</a>' if bdd else ""}</nav>
<h2 data-es="Arnés por semana: negativa, positiva y mutante" data-en="Harness per week: negative, positive and mutant">Arnés por semana: negativa, positiva y mutante</h2>
{"".join(secciones)}
{bdd_html}
<section id="validador">
<h2 data-es="Mutantes contra el validador del curso" data-en="Mutants against the course validator">Mutantes contra el validador del curso</h2>
<p class="muted"><a href="../../evidencias/validador/mutantes-bot-original.json">mutantes-bot-original.json</a> · <a href="../../evidencias/validador/mutantes-bot-corregido.json">mutantes-bot-corregido.json</a> · <a href="../validador/informe.md">informe.md</a> · <a href="{UPSTREAM}/issues/181">issue #181</a></p>
<div class="tw"><table><thead><tr><th>ID</th><th data-es="Semana / reto" data-en="Week / challenge">Semana / reto</th><th data-es="Mutante" data-en="Mutant">Mutante</th><th data-es="Debía" data-en="Should">Debía</th><th data-es="Bot original" data-en="Original bot">Bot original</th><th data-es="Veredicto" data-en="Verdict">Veredicto</th><th data-es="Con el arreglo" data-en="With the fix">Con el arreglo</th></tr></thead><tbody>
{"".join(filas_val)}
</tbody></table></div>
</section>
</main>
<script>
(function(){{
  var lang='es';
  try{{lang=localStorage.getItem('kcqa-lang')||'es'}}catch(x){{}}
  function apply(){{
    document.documentElement.lang=lang;
    document.querySelectorAll('[data-es]').forEach(function(n){{n.textContent=n.getAttribute('data-'+lang)}});
    document.getElementById('lang').textContent=lang==='es'?'English':'Español';
  }}
  document.getElementById('lang').onclick=function(){{lang=lang==='es'?'en':'es';try{{localStorage.setItem('kcqa-lang',lang)}}catch(x){{}}apply()}};
  document.getElementById('theme').onclick=function(){{
    var r=document.documentElement,cur=r.getAttribute('data-theme')||(matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light');
    r.setAttribute('data-theme',cur==='dark'?'light':'dark');
  }};
  apply();
}})();
</script>
</body>
</html>
"""


def generar_banner(semanas, original, corregido, bdd):
    pasa = sum(s["pasa"] for s in semanas)
    falla = sum(s["falla"] for s in semanas)
    retos = sum(s["retos"] for s in semanas)
    fp = sum(c["veredicto"] == "FALSO POSITIVO" for c in original)
    fn = sum(c["veredicto"] == "FALSO NEGATIVO" for c in original)
    salida = f"retos={retos} pasa={pasa} falla={falla} corridas_bdd={len(bdd)}"
    ok_corr = sum(c["veredicto"] == "bot correcto" for c in corregido.values())
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="320" viewBox="0 0 1280 320" role="img" aria-label="kubecafe-qa · Laboratorio QA del workshop De Cero a Capitán en Kubernetes: {retos} retos rotos, cada uno probado con caso negativo, positivo y mutante; {pasa} casos PASA; el validador del curso falló en {fp + fn} de {len(original)} mutantes.">
  <defs>
    <pattern id="grid" width="40" height="40" patternUnits="userSpaceOnUse">
      <path d="M 40 0 L 0 0 0 40" fill="none" stroke="#55DFBD" stroke-opacity="0.06" stroke-width="1"/>
    </pattern>
    <clipPath id="r"><rect width="1280" height="320" rx="20"/></clipPath>
  </defs>
  <g clip-path="url(#r)">
    <rect width="1280" height="320" fill="#071B2B"/>
    <rect width="1280" height="320" fill="url(#grid)"/>
    <rect x="0" y="0" width="8" height="320" fill="#55DFBD"/>
  </g>
  <g font-family="-apple-system,Segoe UI,Helvetica,Arial,sans-serif">
    <text x="64" y="112" font-size="54" font-weight="700" fill="#F4F7F5">kubecafe-qa</text>
    <text x="66" y="158" font-size="22" fill="#F4F7F5">Los {retos} retos rotos de De Cero a Capitán</text>
    <text x="66" y="189" font-size="22" fill="#ABC0C8">en Kubernetes, cada uno probado tres veces</text>
    <text x="66" y="220" font-size="22" fill="#ABC0C8">con un oráculo que mide en vez de leer.</text>
    <text x="66" y="276" font-size="15" font-weight="600" fill="#55DFBD">Cristian Guerra · QA · Medellín</text>
  </g>
  <rect x="668" y="40" width="568" height="240" rx="16" fill="#0D2638" stroke="#214456"/>
  <circle cx="692" cy="64" r="5" fill="#214456"/><circle cx="710" cy="64" r="5" fill="#214456"/><circle cx="728" cy="64" r="5" fill="#214456"/>
  <text x="1216" y="69" text-anchor="end" font-family="Menlo,Consolas,monospace" font-size="12" fill="#8FA6B0">generado desde evidencias/</text>
  <g font-family="Menlo,Consolas,monospace" font-size="13">
    <text x="692" y="106" fill="#55DFBD">$ <tspan fill="#F4F7F5">python3 scripts/reporte.py --check</tspan></text>
    <text x="692" y="133" fill="#ABC0C8">{salida}</text>
    <text x="692" y="160" fill="#55DFBD">sin cambios</text>
    <text x="692" y="198" fill="#ABC0C8">validador del curso, {len(original)} mutantes:</text>
    <text x="692" y="225" fill="#FB8176">original  {fp} falsos positivos · {fn} falsos negativos</text>
    <text x="692" y="252" fill="#55DFBD">arreglo   {ok_corr} de {len(corregido)} bien (PR #182)</text>
  </g>
</svg>
"""


def main():
    revisar = "--check" in sys.argv
    semanas, original, corregido, bdd = datos()
    mutacion = datos_mutacion()
    salidas = {REPORTE: generar_html(semanas, original, corregido, bdd), BANNER: generar_banner(semanas, original, corregido, bdd)}
    for idioma, ruta in READMES.items():
        with open(ruta, encoding="utf-8") as f:
            texto = reemplazar_bloque(f.read(), "avance", tabla_avance(semanas, idioma))
            texto = reemplazar_bloque(texto, "bdd", tabla_bdd(bdd, idioma))
            salidas[ruta] = reemplazar_bloque(texto, "mutacion", tabla_mutacion(mutacion, idioma))
    distintos = []
    for ruta, contenido in salidas.items():
        actual = open(ruta, encoding="utf-8").read() if os.path.exists(ruta) else None
        if actual != contenido:
            distintos.append(rel(ruta))
            if not revisar:
                os.makedirs(os.path.dirname(ruta), exist_ok=True)
                with open(ruta, "w", encoding="utf-8") as f:
                    f.write(contenido)
    pasa = sum(s["pasa"] for s in semanas)
    falla = sum(s["falla"] for s in semanas)
    sin_clasificar = sum(f["conteo"]["sin_clasificar"] for f in mutacion)
    print(f"retos={sum(s['retos'] for s in semanas)} pasa={pasa} falla={falla} corridas_bdd={len(bdd)} "
          f"mutantes={sum(f['total'] for f in mutacion)} muertos={sum(f['muertos'] for f in mutacion)} sin_clasificar={sin_clasificar}")
    if revisar and distintos:
        print("desactualizado: " + ", ".join(distintos) + " (corre python3 scripts/reporte.py)")
        sys.exit(1)
    if falla:
        print("hay casos FALLA en la última corrida")
        sys.exit(1)
    if sin_clasificar:
        print("hay mutantes sobrevivientes sin clasificar en evidencias/mutacion/clasificacion.json")
        sys.exit(1)
    print("sin cambios" if not distintos else "actualizado: " + ", ".join(distintos))


if __name__ == "__main__":
    main()
