[Leer en español](README.md)

![kubecafe-qa: the broken challenges of the De Cero a Capitán en Kubernetes workshop, each one tested with a negative, a positive and a mutant case, against an oracle that measures instead of reading](docs/assets/banner.svg)

## Explained like you're 8

The course is a giant coffee shop. Every week it hands out broken coffee machines for you to fix, and a robot checks the homework and gives out points. I fixed the machines, and I also tested each one three times: that the broken one really doesn't work, that the fixed one does, and that if I break it again on purpose, the test notices. Along the way I found out the robot never switched the machines on: it only read the instructions. That is why it sometimes approved machines that were still broken.

![Animated story: the course robot approves a broken coffee machine because it read a word in the instructions; when switched on, curl returns 000000; out of 37 traps the robot gets 26 wrong, and with the fix it gets all 37 right](docs/assets/explained.en.gif)

[MP4 version](docs/assets/explained.en.mp4) · source: [`docs/scenes/explained.html`](docs/scenes/explained.html)

**A real example from this repo**

- **Imagine** Docker challenge 02: the app needs a key, `APP_SECRET_TOKEN`, and the course's `Dockerfile` does not provide it. Without it the app does not start.
- **What happens:** I copied the five challenges without fixing anything, as the course says to, and the bot's validator marked 02 and 05 as solved ([case V01](evidencias/validador/mutantes-bot-original.json)). The challenge's README already contained the word the validator was looking for.
- **What the project does:** it starts the container and asks for the page with `curl`. The original answers `000000` (nothing), the fix answers `200`, and with the defect put back it answers `000000` again ([run 20261202-105738](evidencias/semana-00/20261202-105738/02-variable-entorno-faltante/asserts.txt)).
- **What we gain:** out of 37 traps built for the validator, it got 26 wrong: it approved 22 broken things and rejected 4 valid fixes. With the fix I proposed it gets all 37 right, and the course merged it ([PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182)).

**Hard words**

| Word | What it means |
| --- | --- |
| Container | A program packed with everything it needs, so it runs the same on any computer |
| Kubernetes | The manager of many containers: it places them, watches them and replaces them if they fall over |
| Broken challenge | A file the course hands out broken on purpose so you can fix it |
| Negative test | Testing the broken file: it has to fail, or the test cannot see the problem |
| Mutant test | Breaking the fix again on purpose: the test has to notice |
| Oracle | What decides if something is right by looking at what really happens, not at what the paper says |
| Validator | The course robot that checks the homework and gives out points (XP) |

More words, with the challenge where each one shows up: [glossary (Spanish)](docs/glosario.md).

---

**A QA lab on the [De Cero a Capitán en Kubernetes](https://github.com/edwinbermudez91/Fundamentos-Kubernetes) workshop by Cloud Native Medellín.** The course's 32 broken challenges and the KubeCafé Express Final Project, solved and tested with a negative, a positive and a mutant case against an oracle that measures the container or the cluster. Every number in this README comes from `evidencias/`, and CI checks it still matches.

## What it is

I'm Cristian Guerra, a QA engineer in Medellín. I treated the workshop as a system under test: the challenges, my solutions and also the validator that hands out the points. The solutions went to the course repo in seven PRs, one per week, plus the Final Project ([PR #222](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/222)) and its Production bonus ([PR #230](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/230)). Twice the fix was for the course's own validator: [PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182) for the weekly one and [PR #224](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/224) for the Final Project's. This repo keeps how each one was tested, and the evidence.

## Why this way

- **The course validator looks for text.** It checks each challenge with regular expressions over the files. A file can contain the right word and still be broken. So the verdict here does not come from reading the file but from running it: `docker inspect`, `id -u`, `curl`, `kubectl get`, `helm lint`.
- **A test that only passes proves nothing.** The negative case shows the test sees the defect in the original. The mutant shows it still sees it when the defect comes back inside the fix. If the mutant passes, the test is blind and is not published.
- **"Passes" with no command and no log is an opinion.** Every case keeps the exact command, the expected and observed values, and its log in `evidencias/semana-XX/<date>/`.
- **Hand-written numbers drift.** The progress table, the banner and the [report](https://criguex.github.io/kubecafe-qa/docs/reporte/) are generated by `scripts/reporte.py` from the evidence, and CI fails if any of them stops matching.

```mermaid
flowchart LR
  A["Broken course challenges<br/>(fork of Fundamentos-Kubernetes)"] --> B["Per-week harness<br/>qa/semana-XX/run.sh"]
  A --> C["pytest-bdd + Screenplay<br/>tests/ (7 weeks + Final Project)"]
  V["Course bot validator<br/>generar-asistentes.js"] --> M["37 mutants<br/>qa/validador/"]
  B --> O{"Oracle<br/>docker · curl · kubectl · helm"}
  C --> O
  M --> O
  O --> E["evidencias/<br/>logs + resultados.json"]
  E --> R["scripts/reporte.py"]
  R --> H["docs/reporte/index.html"]
  R --> T["progress table and banner"]
  R --> CI["CI: --check"]
```

## How it works

![Animation: a broken challenge goes through the negative, positive and mutant cases; the oracle measures; the evidence lands in resultados.json and the report is checked in CI. The terminal shows real lines from run 20261202-105738](docs/assets/how-it-works.en.gif)

The terminal shows real lines from run [`20261202-105738`](evidencias/semana-00/20261202-105738/resultados.json), trimmed to challenge, case and result ([MP4](docs/assets/how-it-works.en.mp4) · source: [`docs/scenes/how-it-works.html`](docs/scenes/how-it-works.html)).

Two week-00 challenges, with the measured values:

| Case | What runs | Challenge 03, container as `root` (`id -u`) | Challenge 05, port and host (`curl`) |
|---|---|---|---|
| Negative | The course's original file | `0`: fails, as expected | `000000`: fails |
| Positive | My fix | `10001`: passes | `200`: passes |
| Mutant | My fix with the defect put back | `0`: the test catches it | `000000` with `HOST=127.0.0.1`: caught |

Source: [`asserts.txt` for challenge 03](evidencias/semana-00/20261202-105738/03-contenedor-como-root/asserts.txt) and [for challenge 05](evidencias/semana-00/20261202-105738/05-puerto-y-host-desalineado/asserts.txt). In Kubernetes the oracle changes but the rule is the same: with the broken selector of challenge 03-01 the Service ends up with no Endpoints, the chart of challenge 06-01 fails `helm lint` with `apiVersion: v1`, and so on for every challenge.

## Measured in this repo

<!-- avance:inicio -->
| Week | Topic | Challenges | Latest harness run | Cases | Submission |
|---|---|---|---|---|---|
| 00 | Docker | 5 | [`20261202-105738`](evidencias/semana-00/20261202-105738) | 16 PASS · 0 FAIL | [PR #178](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/178) |
| 01 | Architecture and Pods | 4 | [`20261202-121020`](evidencias/semana-01/20261202-121020) | 18 PASS · 0 FAIL | [PR #179](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/179) |
| 02 | Deployments | 4 | [`20261202-222806`](evidencias/semana-02/20261202-222806) | 17 PASS · 0 FAIL | [PR #180](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/180) |
| 03 | Services and Gateway API | 4 | [`20261202-141345`](evidencias/semana-03/20261202-141345) | 14 PASS · 0 FAIL | [PR #183](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/183) |
| 04 | Configuration and storage | 5 | [`20261202-151010`](evidencias/semana-04/20261202-151010) | 17 PASS · 0 FAIL | [PR #184](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/184) |
| 05 | Health, resources and RBAC | 4 | [`20261202-151729`](evidencias/semana-05/20261202-151729) | 19 PASS · 0 FAIL | [PR #185](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/185) |
| 06 | Helm | 6 | [`20261202-160852`](evidencias/semana-06/20261202-160852) | 33 PASS · 0 FAIL | [PR #186](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/186) |
| PF | Final Project: KubeCafé Express | 6 | [`pytest-bdd-20261209-230855`](evidencias/semana-pf/pytest-bdd-20261209-230855/pytest.log) (pytest-bdd) | 16 PASS · 0 FAIL | [PR #222](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/222) |
| PF+ | Final Project: Production bonus | 3 | [`pytest-bdd-20261209-230801`](evidencias/semana-pfp/pytest-bdd-20261209-230801/pytest.log) (pytest-bdd) | 6 PASS · 0 FAIL | [PR #230](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/230) |

**32 weekly challenges**: 134 cases PASS and 0 FAIL in the latest run of each week. The Final Project and its bonus add 22 more cases PASS and 0 FAIL, in pytest-bdd. Table generated by `scripts/reporte.py` from `evidencias/`; CI fails if it drifts.
<!-- avance:fin -->

The case-by-case detail, with the log behind every row, is in the **[evidence report](https://criguex.github.io/kubecafe-qa/docs/reporte/)**, published on GitHub Pages (source: [`docs/reporte/index.html`](docs/reporte/index.html)).

## pytest-bdd and Screenplay

All 7 weeks and the Final Project are also written as an executable spec, with pytest-bdd and the Screenplay pattern: Spanish Gherkin scenarios ([`tests/features/`](tests/features/)) that repeat the bash harness's assertions and mutations. The steps do not talk to Docker or the cluster: an actor with the `UseDocker`, `UseKubectl` and `UseHelm` abilities performs tasks (`BuildImage`, `ApplyManifest`, `MutateManifest`, `HelmInstall`…) and answers questions that measure (`ContainerRunning`, `PodPhase`, `EndpointsSubsets`, `HttpStatusFromPod`, `CanI`, `HttpRouteParents`…). The mutant is declared in the scenario itself:

```gherkin
@mutante
Escenario: Reto 03 mutante: sin USER vuelve a ser root
  Dado el reto "03-contenedor-como-root" con mi solución
  Y le reintroduzco el defecto en "Dockerfile":
    | antes        | despues        |
    | USER appuser | # USER appuser |
  Cuando construyo la imagen
  Y pregunto con qué usuario corre el contenedor
  Entonces el usuario es root
```

(Mutant scenario for challenge 03: given my fix with `USER appuser` commented out again, when the image is built and asked which user it runs as, then the user is root.)

```python
@when("pregunto con qué usuario corre el contenedor")
def preguntar_usuario(actor, caso):
    pregunta = UserId(caso.imagen)
    caso.respuesta = actor.asks_for(pregunta)
    caso.comandos.append(pregunta.command)
```

Where they run:

- **GitHub Actions, on every push and every Monday:** week 00 in the [QA](.github/workflows/qa.yml) workflow and weeks 01 to 06 in [BDD K8s](.github/workflows/bdd-k8s.yml), one job per week, each with its own 3-node Kind cluster.
- **GitHub Actions, with the course lab:** the 4 Gateway API scenarios of week 03 (`@requiere_gateway`) run in the `gateway` job of BDD K8s, which builds the cluster with the course's own `setup-lab.sh` (Kind, Cilium and Gateway API) and all its default answers. They used to run only on war; those runs remain in `evidencias/semana-03/`.
- **GitHub Actions, Final Project:** three more jobs in BDD K8s.
  - `proyecto-final` installs the course's real chart on a Kind cluster with Cilium (the 3 images go in with `kind load`, no Harbor) and runs [`proyecto_final.feature`](tests/features/proyecto_final.feature): `helm test`, rush hour without duplicate orders, persistence after deleting `kubecafe-bodega-db-0`, the intruder on `:5432`, the 403 on `/api/internal/claim`, and Pod Security `restricted`.
  - `produccion` runs [`proyecto_final_produccion.feature`](tests/features/proyecto_final_produccion.feature) with kube-prometheus-stack: the HPA scales, the Caja target is UP in Prometheus, and the Gateway API route returns 200.
  - `validador` runs `qa/validador/proyecto-final/casos.sh` against the course's validator.

![Animation: Gherkin, steps, actor, tasks and questions; the terminal replays the pytest -v output of run pytest-bdd-20261202-205905 on war, with the 15 scenarios PASSED](docs/assets/bdd.en.gif)

The animation replays line by line the [`pytest.log`](evidencias/semana-00/pytest-bdd-20261202-205905/pytest.log) of a week 00 run ([MP4](docs/assets/bdd.en.mp4) · source: [`docs/scenes/bdd.html`](docs/scenes/bdd.html)). Runs kept as evidence:

<!-- bdd:inicio -->
| Run | Where | pytest | Duration | Cases in resultados.json | Environment |
|---|---|---|---|---|---|
| [`semana-00/pytest-bdd-20261202-205905`](evidencias/semana-00/pytest-bdd-20261202-205905/pytest.log) | war | 15 passed | 135.05 s | 15 PASS · 0 FAIL | Docker 29.1.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-00/pytest-bdd-20261202-210117`](evidencias/semana-00/pytest-bdd-20261202-210117/pytest.log) | war | 15 passed | 156.51 s | 15 PASS · 0 FAIL | Docker 29.1.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-00/pytest-bdd-20261209-131649`](evidencias/semana-00/pytest-bdd-20261209-131649/pytest.log) | Mac mini | 15 passed, 160 deselected | 41.06 s | 15 PASS · 0 FAIL | Docker 29.8.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-01/pytest-bdd-20261203-061040`](evidencias/semana-01/pytest-bdd-20261203-061040/pytest.log) | GitHub Actions | 17 passed, 94 deselected | 325.67 s | 17 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-02/pytest-bdd-20261203-061035`](evidencias/semana-02/pytest-bdd-20261203-061035/pytest.log) | GitHub Actions | 13 passed, 98 deselected | 159.27 s | 13 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-03/pytest-bdd-20261203-012640`](evidencias/semana-03/pytest-bdd-20261203-012640/pytest.log) | war | 4 passed, 107 deselected | 85.16 s | 4 PASS · 0 FAIL | Kubernetes v1.34.0, Helm v3.19.0, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-03/pytest-bdd-20261203-061033`](evidencias/semana-03/pytest-bdd-20261203-061033/pytest.log) | GitHub Actions | 10 passed, 101 deselected | 289.68 s | 10 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-03/pytest-bdd-20261203-195008`](evidencias/semana-03/pytest-bdd-20261203-195008/pytest.log) | GitHub Actions | 4 passed, 155 deselected | 79.09 s | 4 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-04/pytest-bdd-20261203-061047`](evidencias/semana-04/pytest-bdd-20261203-061047/pytest.log) | GitHub Actions | 16 passed, 95 deselected | 368.68 s | 16 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-05/pytest-bdd-20261203-061044`](evidencias/semana-05/pytest-bdd-20261203-061044/pytest.log) | GitHub Actions | 13 passed, 98 deselected | 349.77 s | 13 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-06/pytest-bdd-20261203-061046`](evidencias/semana-06/pytest-bdd-20261203-061046/pytest.log) | GitHub Actions | 23 passed, 88 deselected | 521.30 s | 23 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-pf/pytest-bdd-20261209-184447`](evidencias/semana-pf/pytest-bdd-20261209-184447/pytest.log) | GitHub Actions | 16 passed, 159 deselected | 1252.73 s | 16 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-pf/pytest-bdd-20261209-230855`](evidencias/semana-pf/pytest-bdd-20261209-230855/pytest.log) | GitHub Actions | 16 passed, 165 deselected | 1302.65 s | 16 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-pfp/pytest-bdd-20261209-230801`](evidencias/semana-pfp/pytest-bdd-20261209-230801/pytest.log) | GitHub Actions | 6 passed, 175 deselected | 882.87 s | 6 PASS · 0 FAIL | Kubernetes v1.37.0, Helm v4.3.3, pytest 9.2.0, pytest-bdd 9.0.1 |
<!-- bdd:fin -->

The measured values match the bash harness. The migration surfaced two errors in the new tests, not in the solutions: `helm history` without `-n`, which always read 0 revisions, and week 06's mutant without `nindent`, which the first version only checked with yamllint; that YAML stays valid in syntax but not in schema, so `kubectl apply --dry-run=server` was added, as the bash harness already did.

## Mutation: do the tests catch a broken fix?

The Gherkin mutants were written by hand: 44 `@mutante` scenarios across the 32 challenges and the Final Project. This other layer generates them: `tests/mutacion/operadores.py` changes one line of my solution (delete an instruction, drop `USER`, change a port, multiply a resource ×100…) and asks the same oracle as that challenge's `@positiva` scenario whether the requirement still holds. If it does, the mutant **survives**: either the test has a gap or the change does not matter for what the challenge asks. It runs on GitHub Actions (`.github/workflows/mutacion.yml`) for weeks 00 and 01.

<!-- mutacion:inicio -->
| Week | Run | Mutants | Killed | Survive: equivalent · out of scope · environment · unclassified | Score | Without equivalents |
|---|---|---|---|---|---|---|
| 00 | [`20261203-152115`](evidencias/mutacion/00/20261203-152115/resultados.json) ([CI](https://github.com/criguex/kubecafe-qa/actions/runs/47137478304)) | 29 | 11 | 14 · 4 · 0 · 0 | 38 % | 11/15 = 73 % |
| 01 | [`20261203-152150`](evidencias/mutacion/01/20261203-152150/resultados.json) ([CI](https://github.com/criguex/kubecafe-qa/actions/runs/47137478304)) | 19 | 16 | 2 · 0 · 1 · 0 | 84 % | 16/17 = 94 % |

Every survivor is classified by hand, with its reason, in [`evidencias/mutacion/clasificacion.json`](evidencias/mutacion/clasificacion.json). "Without equivalents" only discounts mutants that do not change what the challenge asks for; out-of-scope and environment survivors still count as alive. Table generated by `scripts/reporte.py`; CI fails if a survivor is left unclassified.
<!-- mutacion:fin -->

The first real run ([`20261203-150105`](evidencias/mutacion/00/20261203-150105/resultados.json), [CI](https://github.com/criguex/kubecafe-qa/actions/runs/47133384367)) killed only 7 of 29 in week 00. The survivors showed that three positive scenarios asked for less than their README's mission: challenge 01 did not check that nginx served the challenge's `index.html`, 03 did not check that the app responded, and 04 did not check that `app.py` was copied. Those scenarios were tightened, without touching the operators, and week 00 went to 11 of 29.

In the Final Project the mutants are copies of the course chart with one defect planted: no `allow-caja-to-db-only` NetworkPolicy, no `default-deny-all`, the Caja as `runAsUser: 0`, and an `emptyDir` instead of the PVC. All 4 die. `sin-default-deny` survives one oracle, the intruder on `:5432`, because the database is still protected by its own policy; another oracle, ingress from a different namespace, kills it. That case stays in the suite with its real result. The Production bonus adds 3 more mutants, all 3 dead: HPA off, ServiceMonitor off, and a broken `parentRef`. Details (Spanish) in [`docs/proyecto-final/TRIAGE.md`](docs/proyecto-final/TRIAGE.md).

## Findings

- **Course bot validator: 26 defects out of 37 mutants** (22 false positives, 4 false negatives), each one confirmed in Docker or Kind before reporting it. Report (Spanish): [docs/validador/informe.md](docs/validador/informe.md). Filed as [issue #181](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/181); the fix, which adds 23 regression cases to the course's smoke test and grades all 37 mutants correctly, was merged in [PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182).
- **Final Project validator: 4 false positives.** `verificar-proyecto-final.sh` approved a submission with an empty log, without the 2 screenshots, with the 4 architecture answers left blank, or with another owner's `repoURL` (it compared by substring). Filed as [issue #223](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/223) and fixed in [PR #224](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/224), now merged. Reviewing that fix turned up 2 more gaps: it detected only 6 of the 15 blank fields in the log template, and it rejected a valid answer written on the next line. Both were fixed before the PR was opened. Against the merged version, all 12 cases in [`casos.sh`](qa/validador/proyecto-final/casos.sh) pass, mutants M1 to M7 in [`mutantes.sh`](qa/validador/proyecto-final/mutantes.sh) die, and the positive control M8 still passes. Report (Spanish): [docs/validador/informe-proyecto-final.md](docs/validador/informe-proyecto-final.md).
- **16 more findings** in [docs/validador/hallazgos-adicionales.md](docs/validador/hallazgos-adicionales.md): 11 that started as static analysis and were later run in Kind (10 confirmed and 1 refuted; [first run](evidencias/validador/ext-kind-20261202-234231/) and [second, with Cilium repaired](evidencias/validador/ext-kind-20261203-002805/)), 3 in `generar-asistentes.js` functions reproduced in Node, and 2 run against the real validator and script.
- **The course's CI automation:** an audit of the workflows was reported privately to the maintainer. The details stay unpublished until it is fixed.
- **The bot stopped processing weekly logs and sign-ups** after its workflows were hardened: it now requires the `bitacora-semanal` and `registro-asistente` labels, which do not exist in the repo, and an issue form can only apply labels that already exist. Reported with evidence in [issue #188](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/188) ([KCQA-EXT-017](docs/validador/hallazgos-adicionales.md#kcqa-ext-017--desde-el-commit-8719f4c-el-bot-ignora-las-bitácoras-y-los-registros-nuevos-exige-etiquetas-que-no-existen-en-el-repo)).

### Course bot watchdog

The [watchdog](.github/workflows/vigia-bot.yml) workflow runs the 37 mutants against the course's current validator every Monday and checks that the labels its workflows require exist. If something changes it opens or updates an issue in this repo, and closes it once it is fixed. It was tested like any other test before trusting it: against the validator from before PR #182 it flags all 26 defects ([output](evidencias/validador/vigia/20261203-validador-antes-del-arreglo.md)), and against the current one it reports 37 of 37 and finds the label problem on its own ([output](evidencias/validador/vigia/20261203-validador-actual.md)).

## 3D figures

Three navigable figures built with [explain-in-3d](https://github.com/criguex/explain-in-3d), live on GitHub Pages; they also open from disk, no server needed.

- [KubeCafé por dentro](https://criguex.github.io/kubecafe-qa/docs/3d/proyecto-final/kubecafe-por-dentro.html) (Spanish): the Final Project in seven stations, in the order of the demo video. It covers Harbor, one order end to end, rush hour (HPA from 1 to 4), chaos in the database, Zero Trust, GitOps with Argo CD, and the Grafana dashboard, with the numbers from the submission's log and evidence.

- [From Docker to Kubernetes](https://criguex.github.io/kubecafe-qa/docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html): one machine per stage, from `docker build` to a `curl` that returns 200, with what QA checks between stages.
- [Failure diagnosis](https://criguex.github.io/kubecafe-qa/docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html): seven stations, one per failure state in the course (`ImagePullBackOff`, `CrashLoopBackOff`, `Pending`, `CreateContainerConfigError`, Service with no Endpoints, `OOMKilled`, probe and `securityContext`), with the command that diagnoses it.

![Full flow of the From Docker to Kubernetes figure with the QA checkpoints](docs/gifs/flujo-completo-qa.gif)

![Walkthrough of the diagnosis figure](docs/gifs/diagnostico-recorrido.gif)

The source of every value is in each figure's `datos.js`; illustrative values (Pod names, IPs) are labelled inside the figure. More captures in [docs/gifs](docs/gifs/README.md).

## Honest limits

- **One of our own tests was wrong.** When week 02 ran end to end, challenge 02's mutant came out FAIL even though the log showed the mutant had died (0/3 available, `ErrImagePull`): that case's logic was inverted in the harness. It was fixed and the run repeated; both runs are kept in `evidencias/semana-02/` ([note](docs/semana-02/NOTA.md)).
- **The bash harness for weeks 01 to 06 runs on war**, one week at a time: in parallel it brings down the CNI of a single-host Kind cluster. The pytest-bdd suite, including the 4 Gateway API scenarios, runs in full on GitHub Actions.
- **One of our findings turned out false when tested in Kind:** static analysis called version `01.0.0` invalid, but Helm accepts it (KCQA-EXT-006), so the bot was right there. And the first verification left 3 cases inconclusive because Cilium went down after a WSL restart; with Cilium repaired they were re-run, with a control deployment first, and confirmed.
- **The war cluster goes down with WSL.** WSL stops when nobody has a session open. When it comes back, the Kind nodes sometimes fail to start on their own (a cgroup error) and need a `docker start`. That is why the Grafana dashboard for 9 December has a gap from 14:30 to 17:50: the cluster was down, not the app.
- **Automatic mutation only covers weeks 00 and 01** (the Final Project has hand-written chart mutants). The operators are few and simple, and in week 00 four mutants survive that the challenge README does not ask for (running as non-root in challenges 02, 04 and 05, and `CMD` in 04): they stay visible in the table and are not discounted from the score.
- **An earlier version of this README** (2 December) had hand-written numbers that did not match the evidence and animations that did not come from real runs. They were removed; since then the numbers are generated by the script and checked by CI.

## Reproduce

Three levels, cheapest first:

```bash
# (a) No Docker, no cluster, seconds: rebuild the report from evidencias/ and compare
python3 scripts/reporte.py --check

# (b) With Docker: week 00 with the bash harness or with pytest-bdd
FORK=~/k8s/Fundamentos-Kubernetes bash qa/semana-00/run.sh
FORK=~/k8s/Fundamentos-Kubernetes bash tests/run.sh semana-00

# (c) With a Kind cluster (the course's setup-lab.sh): any week, one at a time
FORK=~/k8s/Fundamentos-Kubernetes bash tests/run.sh semana-03
FORK=~/k8s/Fundamentos-Kubernetes bash qa/semana-03/run.sh
```

`FORK` points to a clone of the course with the solutions under `aportes-comunidad/soluciones-retos/criguex/`. Each run creates its own folder in `evidencias/`; then `python3 scripts/reporte.py` rebuilds the report. The animations are rebuilt with `node docs/scenes/export.mjs` (playwright and ffmpeg).

## Extending the framework

How the tests are built (actor, abilities, tasks and questions, with the full list of each), the anatomy of a challenge and the steps to add a new one: [docs/framework.md](docs/framework.md) (Spanish).

## To learn (Spanish)

- [Kubernetes explained for kids](docs/para-ninos/README.md): each week as a coffee shop, no technical words.
- [Aprende](docs/aprende/README.md): the full explanation, the script and the [learning video on NotebookLM](https://notebook.google.com/notebook/aa4a313a-609a-4a91-899b-e6901d89a33a).
- [QA work script](docs/aprende/guion-pruebas-kubecafe-qa.md): how everything was tested and what was validated, from the three-test method to the Final Project, in 12 blocks for a video.
- [Weekly guides](docs/guias/) and [glossary](docs/glosario.md).
- [Weekly logs](docs/bitacoras/README.md): what I learned each week, first person.

## Layout

```
qa/semana-XX/run.sh   per-week harness: negative, positive and mutant against the oracle
qa/validador/         mutants and oracles against the course bot's validator and the Final Project's
tests/                pytest-bdd + Screenplay: all 7 weeks and the Final Project in Gherkin
tests/mutacion/       automatic mutants: operators and oracles of the positive scenarios (weeks 00 and 01)
evidencias/           one folder per run: logs, environment, resultados.json
scripts/reporte.py    builds the report, the banner and the progress table; --check for CI
scripts/vigia_bot.py  weekly watchdog for the course bot (validator mutants and labels)
docs/                 report, findings and matrix per week, guides, 3D figures, scenes and GIFs
fork-snapshot/        copy of the submitted solutions, for traceability
bin/                  harness utilities (line-by-line mutation)
vault/                the project's Obsidian notes
```

## Author

Cristian Guerra ([@criguex](https://github.com/criguex)) · QA · Medellín.
