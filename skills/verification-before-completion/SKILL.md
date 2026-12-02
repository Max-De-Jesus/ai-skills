---
name: verification-before-completion
description: Use when about to claim work is complete, fixed, or passing, before committing or creating PRs - requires running verification commands and confirming output before making any success claims; evidence before assertions always. Also use when a check is already green, to judge whether it proves anything - covers mocks that replace the system under test, assertions the failure case also satisfies, proofs taken beside the application path, and environments declared green that never ran.
---

# Verification Before Completion

## Overview

Claiming work is complete without verification is dishonesty, not efficiency.

**Core principle:** Evidence before claims, always.

**Violating the letter of this rule is violating the spirit of this rule.**

## The Iron Law

```
NO COMPLETION CLAIMS WITHOUT FRESH VERIFICATION EVIDENCE
```

If you haven't run the verification command in this message, you cannot claim it passes.

## The Gate Function

```
BEFORE claiming any status or expressing satisfaction:

1. IDENTIFY: What command proves this claim?
2. RUN: Execute the FULL command (fresh, complete)
3. READ: Full output, check exit code, count failures
4. VERIFY: Does output confirm the claim?
   - If NO: State actual status with evidence
   - If YES: State claim WITH evidence
5. ONLY THEN: Make the claim

Skip any step = lying, not verifying
```

## Common Failures

| Claim | Requires | Not Sufficient |
|-------|----------|----------------|
| Tests pass | Test command output: 0 failures | Previous run, "should pass" |
| Linter clean | Linter output: 0 errors | Partial check, extrapolation |
| Build succeeds | Build command: exit 0 | Linter passing, logs look good |
| Bug fixed | Test original symptom: passes | Code changed, assumed fixed |
| Regression test works | Red-green cycle verified | Test passes once |
| Agent completed | VCS diff shows changes | Agent reports "success" |
| Requirements met | Line-by-line checklist | Tests passing |

## The Second Failure Mode: Green Output That Proves Nothing

The Iron Law above catches "I didn't run it." It does **not** catch the more
expensive failure: **you ran it, it passed, and it proved nothing.**

A test that mocks away the system under test is not weaker evidence. It is **zero**
evidence, wearing the costume of evidence.

### The Control Question

Before treating any green result as proof:

```
WHAT WOULD HAVE TO BE BROKEN FOR THIS CHECK TO FAIL?

If the answer is "nothing I actually ship" → the check is theatre.
```

### Negative Control

The only reliable way to know a check works: **make it fail on purpose.**

```
1. Break the thing the check is supposed to protect
   (delete the fixture, revert the fix, stop the service)
2. Run the check
3. It MUST go red
4. Restore, run again, it goes green
```

A check you have never seen fail is a check you cannot trust.

### Anti-Patterns That Produce False Green

| Anti-pattern | Why it proves nothing | Instead |
|---|---|---|
| **Mock replaces the system under test** — faking the filesystem in a test about real file exposure, spying the logger in a test about logging | The real subject is never exercised | Write the real file, read the real log, hit the real server |
| **Assertion satisfied by the failure case** — `assertTrue($r->isClientError())` where a missing resource returns the same code | Passes with the fixture deleted | Assert the **exact** status, and assert the sensitive content is absent |
| **Proof taken beside the application path** — calling the internal renderer directly instead of requesting the page | Says nothing about what the app returns | Traverse the path a user traverses |
| **Green depends on a local leftover** — build artifacts, a warm cache, a hand-created database | Fails on a clean checkout | Re-run from a fresh `git clone` in a throwaway directory |
| **Declaring an environment green that never ran** — a CI workflow with no remote, a job never triggered | Valid YAML is not a passing run | Report "never executed" with the reason |
| **Asserting a capability with no implementation** — "X is the exclusive issuer of Y" when nothing issues Y | Prose is not code | `grep` for it before writing the sentence |
| **Counting from memory** — reporting 14 tests when the runner printed 15 | The number was never read | Copy the number from the output |

### Mocks: The Line

Mocks are legitimate for **isolating collaborators you do not own** — a payment API,
a clock, a mail transport.

Mocks are **never** legitimate for the thing the requirement is about. If the
requirement says "private files must not be reachable over HTTP", the filesystem is
the subject, not a collaborator. Faking it deletes the test.

```
✅ Requirement about behaviour → exercise the real behaviour
❌ Requirement about behaviour → assert a double received a call
```

### Reporting Rule

When a claim cannot be proven in the current environment, **say exactly why**.

```
✅ "CI never executed — no remote is configured. Every step was replayed locally: <output>"
❌ "CI configured and conforming" (implying it passed)
```

Stating an honest limitation costs nothing. Disguising one costs the entire review.

## Red Flags - STOP

- Using "should", "probably", "seems to"
- Expressing satisfaction before verification ("Great!", "Perfect!", "Done!", etc.)
- About to commit/push/PR without verification
- Trusting agent success reports
- Relying on partial verification
- Thinking "just this once"
- Tired and wanting work over
- **ANY wording implying success without having run verification**

## Rationalization Prevention

| Excuse | Reality |
|--------|---------|
| "Should work now" | RUN the verification |
| "I'm confident" | Confidence ≠ evidence |
| "Just this once" | No exceptions |
| "Linter passed" | Linter ≠ compiler |
| "Agent said success" | Verify independently |
| "I'm tired" | Exhaustion ≠ excuse |
| "Partial check is enough" | Partial proves nothing |
| "Different words so rule doesn't apply" | Spirit over letter |
| "The test is green" | Green ≠ proven. What would break it? |
| "I mocked it so the test is fast" | Mocking the subject deletes the test |
| "It passes on my machine" | Re-run from a clean clone |
| "The workflow is correct" | Correct ≠ executed |

## Key Patterns

**Tests:**
```
✅ [Run test command] [See: 34/34 pass] "All tests pass"
❌ "Should pass now" / "Looks correct"
```

**Regression tests (TDD Red-Green):**
```
✅ Write → Run (pass) → Revert fix → Run (MUST FAIL) → Restore → Run (pass)
❌ "I've written a regression test" (without red-green verification)
```

**Build:**
```
✅ [Run build] [See: exit 0] "Build passes"
❌ "Linter passed" (linter doesn't check compilation)
```

**Requirements:**
```
✅ Re-read plan → Create checklist → Verify each → Report gaps or completion
❌ "Tests pass, phase complete"
```

**Agent delegation:**
```
✅ Agent reports success → Check VCS diff → Verify changes → Report actual state
❌ Trust agent report
```

## Why This Matters

From 24 failure memories:
- your human partner said "I don't believe you" - trust broken
- Undefined functions shipped - would crash
- Missing requirements shipped - incomplete features
- Time wasted on false completion → redirect → rework
- Violates: "Honesty is a core value. If you lie, you'll be replaced."

## When To Apply

**ALWAYS before:**
- ANY variation of success/completion claims
- ANY expression of satisfaction
- ANY positive statement about work state
- Committing, PR creation, task completion
- Moving to next task
- Delegating to agents

**Rule applies to:**
- Exact phrases
- Paraphrases and synonyms
- Implications of success
- ANY communication suggesting completion/correctness

## The Bottom Line

**No shortcuts for verification.**

Run the command. Read the output. THEN claim the result.

This is non-negotiable.
