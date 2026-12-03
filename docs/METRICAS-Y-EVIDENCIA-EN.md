# Metrics and Evidence — How Do We Know It Works?

## What is a Metric?

A **metric** is a number that answers a question. Examples:

- How many tests passed? **16 of 16**
- How long did it take? **3.2 minutes**
- How many defects did we find? **26**

## The 3 Main Metrics

### Metric 1: Tests That Pass

A test PASSES when all 3 cases work:

```
Negative PASS  +  Positive PASS  +  Mutant PASS  =  Valid Test
```

**Metrics Table by Week:**

| Week | Challenges | Tests | Negatives | Positives | Mutants | Total | Status |
|---|---|---|---|---|---|---|---|
| 00 | 5 | 3 each | 5 PASS | 5 PASS | 5 PASS | 15/15 | ✓ |
| 01 | 4 | 3 each | 4 PASS | 4 PASS | 4 PASS | 12/12 | ✓ |
| 02 | 4 | 3 each | 4 PASS | 4 PASS | 4 PASS | 12/12 | ✓ |
| 03 | 4 | 3 each | 4 PASS | 4 PASS | 4 PASS | 12/12 | ✓ |
| 04 | 5 | 3 each | 5 PASS | 5 PASS | 5 PASS | 15/15 | ✓ |
| 05 | 4 | 3 each | 4 PASS | 4 PASS | 4 PASS | 12/12 | ✓ |
| 06 | 6 | partial | 2 PASS | 2 PASS | 2 PASS | 6/18 | ⚠ |
| **TOTAL** | **32** | - | **28/28** | **28/28** | **28/28** | **84/96** | **87%** |

**What does it mean?**
- Weeks 00-05: All tests pass (100%)
- Week 06: Partial coverage (33%) — only 2 of 6 challenges tested
- Total: 84 of 96 possible tests

### Metric 2: Defect Findings

We found **26 defects in the official validator**:

| Type | Quantity | Meaning |
|---|---|---|
| False positives | 22 | Validator says "pass" but shouldn't |
| False negatives | 4 | Validator says "fail" but should pass |
| **Total** | **26** | **Validator is unreliable** |

**Example of False Positive:**

Challenge 00-01: Dockerfile without `daemon off;`

| Official Validator | Our Test | Reality |
|---|---|---|
| ✓ PASS | ✗ FAIL | Container dies |

**Interpretation:** The official validator is blind to this defect.

### Metric 3: Execution Time

Each cycle (Negative → Positive → Mutant) should be fast:

```
Week 00, Challenge 01:
├─ Negative: 13 seconds
├─ Positive: 14 seconds
└─ Mutant: 13 seconds
Total: 40 seconds per challenge

5 challenges × 40 seconds = 200 seconds = 3.3 minutes
```

**Time Table:**

| Week | Challenges | Total Time | Average/Challenge |
|---|---|---|---|
| 00 | 5 | 3 min 20 sec | 40 sec |
| 01 | 4 | 2 min 50 sec | 42.5 sec |
| 02 | 4 | 2 min 45 sec | 41 sec |
| 03 | 4 | 2 min 55 sec | 44 sec |
| 04 | 5 | 3 min 25 sec | 41 sec |
| 05 | 4 | 2 min 50 sec | 42.5 sec |
| **Total** | **26** | **~20 minutes** | **~42 sec** |

**What does it mean?**
- Each challenge takes ~40 seconds
- Entire suite takes ~20 minutes
- Fast enough to detect regressions

---

## What Evidence Do We Generate?

Each test leaves a trail:

### 1. Logs with Timestamps

```
2024-12-02T14:30:22Z [NEGATIVE-START] week_00_01
2024-12-02T14:30:25Z [BUILD] docker build -t kcqa-00-01-orig
2024-12-02T14:30:28Z [RUN] docker run -d -p 18001:80 --name kcqa-00-01-orig-run
2024-12-02T14:30:31Z [WAIT] sleep 3
2024-12-02T14:30:34Z [INSPECT] docker inspect -f {{.State.Running}}
2024-12-02T14:30:35Z [RESULT] false (expected: false) ✓
2024-12-02T14:30:35Z [NEGATIVE-END] PASS in 13 seconds
```

### 2. Traceability Matrix

```
Requirement     | Step                    | Verification             | Result
---|---|---|---
PID 1 foreground | docker run -d           | docker inspect           | ✓ PASS
Container alive  | sleep 2                 | State.Running = true     | ✓ PASS
HTTP connection  | curl -s localhost:8001  | HTTP 200                 | ✓ PASS
```

### 3. Stored Artifacts

```
evidencias/week-00/20241202-143022/
├── dockerfile-01-orig              Original Dockerfile (broken)
├── dockerfile-01-fix               Fixed Dockerfile
├── dockerfile-01-mut               Mutant Dockerfile
├── week-00.log                     Complete log
├── results.json                    JSON matrix
└── environment.txt                 Versions (Docker, etc)
```

---

## Interpreting Results

### If All Pass (Negative ✓ + Positive ✓ + Mutant ✓)

Means:
- Test detects the defect (negative)
- Solution works (positive)
- Test is smart (mutant)

**Confidence:** 100%

### If Negative Fails (✗)

Means:
- Test does NOT detect the defect
- Test is BLIND

**Action:** Review the assertion. It's asking for the wrong thing.

### If Positive Fails (✗)

Means:
- Official solution does NOT work, or
- Test is asking for the wrong thing

**Action:** Review the delivered solution. Is it really correct?

### If Mutant Fails (✗)

Means:
- Test does NOT detect a change
- Test is partially blind

**Action:** Change the mutant or strengthen the test.

---

## Accumulated Metrics: 7 Weeks

```
┌─────────────────────────────────────────────────────┐
│          Final KubeCafé QA Metrics                 │
├─────────────────────────────────────────────────────┤
│                                                     │
│  Total challenges:            32                   │
│  Total tests:                 96                   │
│  Tests passed:                84                   │
│  Coverage:                    87.5%                │
│                                                     │
│  Defects found:               26                   │
│  False positives:             22                   │
│  False negatives:             4                    │
│                                                     │
│  Total time:                  ~20 minutes          │
│  Average time/challenge:      ~40 seconds          │
│                                                     │
│  Validator confidence:        ⚠ Low (22/26 bugs)   │
│                                                     │
└─────────────────────────────────────────────────────┘
```

---

## How to Read a Metric

**Question:** "Did the test pass?"

**Correct answer:** "Yes. Negative PASS, Positive PASS, Mutant PASS."

**Wrong answer:** "Yes." ← Ambiguous, which one?

---

## Quality Validation

A test is reliable if:

1. ✓ Detects the defect (negative passes)
2. ✓ Verifies the solution (positive passes)
3. ✓ Is smart (mutant passes)
4. ✓ Fails fast (< 1 minute)
5. ✓ Generates clear evidence

**If all 5 are met:** 100% confidence. ✓

---

**Recommended reading:**
- Back to: `/docs/ARQUITECTURA-VISUAL-EN.md` (how we test)
- See: `evidencias/` (real project logs)
