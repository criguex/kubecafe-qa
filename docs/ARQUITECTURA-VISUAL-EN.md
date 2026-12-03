# The Architecture: How We Test (pytest-bdd + Screenpy)

## How Do We Test a Challenge?

Each challenge goes through a rigorous TDD cycle. This document explains how.

## The Flow of a Test: GIVEN → WHEN → THEN

We use **Gherkin** (BDD). It looks like simple English or Spanish, but it's code:

```gherkin
Feature: Week 00 - Docker

  Scenario: Challenge 01 - Negative
    Given that I have the original Dockerfile for challenge "01-dockerfile-broken"
    And that I execute "docker build -t kcqa-01-orig $ORIG_BASE"
    When I execute "docker run -d -p 18001:80 --name kcqa-01-orig-run kcqa-01-orig"
    And I wait 3 seconds
    Then I execute "docker inspect -f {{.State.Running}} kcqa-01-orig-run"
    And the result must be "false"
```

**What does it mean?**

1. **GIVEN:** Setup — I have the Dockerfile, build the image
2. **WHEN:** Action — start a container
3. **THEN:** Verification — check that it's dead

---

## The 3 Cases of Each Challenge

### 1. Negative: Broken Challenge Must Fail

```gherkin
Scenario: Challenge 01 - Negative
  Given that I have the ORIGINAL (broken) Dockerfile
  When I build and run a container
  Then the container must be DEAD (State.Running = false)
  And I log "PASS"
```

**Why?** To verify our test detects the problem. If it passes without the problem, the test is blind.

### 2. Positive: Fixed Challenge Must Work

```gherkin
Scenario: Challenge 01 - Positive
  Given that I have the FIXED (correct) Dockerfile
  When I build and run a container
  Then the container must be ALIVE (State.Running = true)
  And I must be able to connect (curl returns 200)
  And I log "PASS"
```

**Why?** To verify the solution really works.

### 3. Mutant: We Break the Fixed and It Must Fail

```gherkin
Scenario: Challenge 01 - Mutant
  Given that I have the FIXED Dockerfile
  And that I replace 'daemon off;' with 'daemon on;' (mutant)
  When I build and run
  Then it must fail JUST LIKE the original
  And I log "PASS"
```

**Why?** To verify our test is smart. Changing one character should break it.

---

## Result: Confidence

```
Negative PASS  +  Positive PASS  +  Mutant PASS  =  Reliable test
```

---

## Screenpy: Professional Testing Pattern

Screenpy separates **what you do** (actions) from **what you verify** (assertions).

### Without Screenpy (hard to read):

```python
def test_docker_build():
    result = subprocess.run(["docker", "build", "-t", "test", "."], capture_output=True)
    assert result.returncode == 0
    result = subprocess.run(["docker", "run", "-d", "test"], capture_output=True)
    container_id = result.stdout.decode().strip()
    time.sleep(2)
    result = subprocess.run(["docker", "inspect", f"--format={{.State.Running}}", container_id], capture_output=True)
    assert "true" in result.stdout.decode()
```

### With Screenpy (clear):

```python
@given("the correct Dockerfile")
def step_docker_correct(context):
    context.dockerfile = load_dockerfile("week_00/01-challenge/Dockerfile")

@when("I build the image")
def step_build_image(context):
    context.image_id = DockerBuilder().build(context.dockerfile)

@then("the container must be alive")
def step_container_alive(context):
    container = DockerRunner().run(context.image_id)
    assert container.is_running() == True
```

**Advantage:** Readable as prose. Steps are understood without explanation.

---

## Functional Oracle: We Verify Real Behavior

We don't trust regexes. We verify true behavior:

```python
# tests/oracle/docker_oracle.py

def container_is_running(container_id: str) -> bool:
    """Verify the container is really running."""
    result = subprocess.run(
        ["docker", "inspect", f"--format={{.State.Running}}", container_id],
        capture_output=True
    )
    return result.stdout.decode().strip() == "true"

def http_status_is_200(url: str) -> bool:
    """Verify server responds 200."""
    response = requests.get(url, timeout=3)
    return response.status_code == 200

def file_exists_in_container(container_id: str, file_path: str) -> bool:
    """Verify a file exists inside."""
    result = subprocess.run(
        ["docker", "exec", container_id, "test", "-f", file_path],
        capture_output=True
    )
    return result.returncode == 0
```

**Advantage:** We verify facts, not words. If it fails, it's because it really fails.

---

## Traceability Matrix: Requirement → Test → Result

```
Week | Challenge | Requirement | Step | Verification | Result
-----|-----------|-------------|------|--------------|--------
00   | 01        | PID 1 in    | 1. Build | docker inspect | PASS ✓
     |           | foreground  | 2. Run   | State.Running  | PASS ✓
     |           |             | 3. Wait  | = true         | PASS ✓
-----|-----------|-------------|------|--------------|--------
00   | 02        | ENV var     | 1. Build | env | PASS ✓
     |           | present     | 2. Run   | echo $API_KEY | PASS ✓
     |           |             | 3. Check | != empty | PASS ✓
```

---

## Evidence Generated

Each test generates:

```
evidencias/week-00/20241202-143022/
├── week-00.log                Logs of stdout/stderr
├── results.json               Traceability matrix
├── environment.txt            Versions (Docker, Kubernetes, etc)
└── artifacts/
    ├── dockerfile-01-orig     Original Dockerfile
    ├── dockerfile-01-fix      Fixed Dockerfile
    └── dockerfile-01-mut      Mutant Dockerfile
```

**Content of results.json:**
```json
{
  "week": "00",
  "challenge": "01",
  "timestamp": "2024-12-02T14:30:22Z",
  "negative": {
    "status": "PASS",
    "duration_seconds": 12.3,
    "verification": "docker inspect --format={{.State.Running}} = false"
  },
  "positive": {
    "status": "PASS",
    "duration_seconds": 14.1,
    "verification": "docker inspect --format={{.State.Running}} = true"
  },
  "mutant": {
    "status": "PASS",
    "duration_seconds": 12.8,
    "verification": "docker inspect --format={{.State.Running}} = false"
  }
}
```

---

## Complete Cycle in 15 Minutes

```
┌─────────────────────────────────────────────────────────┐
│                   Complete TDD Cycle                   │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  00:00  Negative: "Docker build" + "docker run"        │
│  00:03  → Verify it dies (State.Running = false)       │
│  00:03  Positive: "Docker build" (fixed)               │
│  00:06  → Verify it lives (State.Running = true)       │
│  00:08  → HTTP GET localhost:18001 → 200              │
│  00:09  Mutant: "Docker build" (mutant)                │
│  00:12  → Verify it dies (State.Running = false)       │
│  00:15  ✓ Three tests complete, 100% confidence        │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## pytest Configuration

**conftest.py:** Global setup

```python
import pytest
import docker
import kind

@pytest.fixture(scope="session")
def kind_cluster():
    """Start a Kind cluster shared by the whole session."""
    cluster = kind.KindCluster(name="kubecafe-qa")
    cluster.create()
    yield cluster
    cluster.delete()

@pytest.fixture(scope="function")
def namespace(kind_cluster):
    """Create a new namespace for each test."""
    ns = kind_cluster.create_namespace("test-" + uuid.uuid4().hex[:8])
    yield ns
    kind_cluster.delete_namespace(ns)

@pytest.fixture
def docker_client():
    """Shared Docker client."""
    return docker.from_env()
```

---

## Stubs in tests/steps/

Each Gherkin step is implemented in Python:

```python
# tests/steps/week_00_steps.py

from behave import given, when, then

@given('the file "{file}" is available')
def step_file_available(context, file):
    context.file_path = f"fork/{file}"
    assert os.path.exists(context.file_path)

@when('I execute "{cmd}"')
def step_execute_command(context, cmd):
    result = subprocess.run(cmd, shell=True, capture_output=True)
    context.last_result = result
    context.last_output = result.stdout.decode()

@then('the result must be "{expected}"')
def step_check_result(context, expected):
    actual = context.last_output.strip()
    assert actual == expected, f"Expected {expected}, got {actual}"
```

---

## Summary: Testing Rules

1. **Negative PASS** = Test detects the problem
2. **Positive PASS** = Solution works
3. **Mutant PASS** = Test is smart
4. **Oracle** = We verify facts, not words
5. **Traceability** = Requirement → Test → Result
6. **Evidence** = Logs, timestamps, artifacts

**If all 3 pass, you can trust the test. ✓**

---

**Recommended reading:**
- Back to: `/docs/ESCENARIOS-CON-EJEMPLOS-EN.md` (real challenges)
- Next: `/docs/METRICAS-Y-EVIDENCIA-EN.md` (how we measure quality)
