.PHONY: verificar reporte bdd arnes escenas

verificar:  ## falla si algo publicado no coincide con evidencias/
	python3 scripts/reporte.py --check
	for f in qa/semana-*/run.sh; do bash -n "$$f"; done
	python3 -m pytest --collect-only -q

reporte:    ## regenera docs/reporte, el banner y la tabla de avance desde evidencias/
	python3 scripts/reporte.py

bdd:        ## semana 00 con pytest-bdd y evidencia; necesita Docker y FORK=<clon del curso>
	bash tests/run_semana_00.sh

arnes:      ## arnés bash de una semana, p. ej. make arnes S=03 (Kind para 01-06)
	bash qa/semana-$(S)/run.sh

escenas:    ## regenera los GIF y MP4 de docs/assets (playwright + ffmpeg)
	node docs/scenes/export.mjs
