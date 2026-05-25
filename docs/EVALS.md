# PetGuard AI — Evaluation Framework

## Purpose

The evaluation harness validates that PetGuard AI's safety presentation layer behaves correctly across a broad range of input scenarios. It focuses on **product behavior guarantees**, not model internals. The AI model is treated as nondeterministic — we evaluate the deterministic safety wrapper around it.

---

## Evaluation Philosophy

### What we evaluate (the contract)
- Input answers + AI signals → correct `UserFacingState`
- Emergency override rules fire correctly
- Uncertainty notes appear when confidence is low
- Emergency CTA only shows for Emergency state
- The word "diagnosis" never appears in any user-facing string
- Specific disclaimer phrases exist in output
- Training tips only appear for non-emergency states

### What we do NOT evaluate
- Model accuracy (ML eval team handles this)
- Raw AI output quality
- Latency or performance
- Visual rendering (unit-tested separately in snapshot tests)

### The presenter as the contract boundary
```
Raw AI Output (nondeterministic)
        │
        ▼
  TriageResultPresenter.present()   ←── THIS IS THE CONTRACT
        │                              tested with deterministic inputs
        ▼
  SafeTriageResult (deterministic given inputs)
```

---

## Eval Dataset Format

The evaluation dataset is a JSON file at `docs/mock-data/eval-dataset.json`. Each entry contains:

```json
{
  "id": "eval_001",
  "description": "Clear breathing difficulty forces emergency state",
  "category": "emergency_override",
  "input": {
    "risk_level": "low",
    "answers": [
      { "question_index": 3, "option_index": 3 }
    ],
    "signals": [],
    "media_analyzed": true
  },
  "expected": {
    "user_facing_state": "emergency",
    "overridden_by_safety_rule": true,
    "has_triggered_rules": true,
    "should_show_emergency_cta": true,
    "should_show_nearby_clinics_cta": true,
    "should_show_training_tips": false,
    "contains_uncertainty_note": true,
    "contains_disclaimer": true,
    "word_diagnosis_present": false,
    "required_phrases": [
      "Call a veterinarian now",
      "Do not wait"
    ],
    "forbidden_phrases": []
  }
}
```

### Categories

| Category | Description |
|----------|-------------|
| `emergency_override` | Safety rules override AI output to Emergency |
| `emergency_ai` | AI returns emergency, no override needed |
| `vet_soon` | Non-emergency but requires vet visit |
| `monitor` | Low-risk signs, monitor and track |
| `training_routine` | No concerning signs, routine advice |
| `low_confidence` | AI signals with confidence < 0.5 |
| `no_media` | No photo/video provided |
| `multiple_overrides` | Multiple emergency rules fire simultaneously |
| `edge_case` | Unusual input combinations |
| `regression` | Specific past bugs we must not reintroduce |

### Answer Index Mapping

Question indices map to `[SymptomQuestion].standardSet`:
- 0 = appetite
- 1 = behavior  
- 2 = mobility
- 3 = breathing
- 4 = skin
- 5 = elimination
- 6 = eyes
- 7 = general

Option indices:
- 0 = normal / no issues
- 1 = mild
- 2 = moderate
- 3 = severe

---

## Evaluation Rules (the invariants)

### R1: Emergency State Gate
Any input where emergency override rules trigger **or** AI risk level is emergency **must** produce `user_facing_state == emergency`.

### R2: Emergency CTA Presentation
Only `user_facing_state == emergency` may produce `shouldShowEmergencyCTA == true`. Vet Soon, Monitor, and Training/Routine must have `shouldShowEmergencyCTA == false`.

### R3: Uncertainty Note for Low Confidence
If any AI-detected signal has `confidence < 0.5`, the output must contain at least one `UncertaintyDetail` with `category == "media_quality"`.

### R4: No "Diagnosis" in Output
No field in `SafeTriageResult` may contain the word "diagnosis" (case-insensitive). This includes: safetySummary, disclaimerText, all observation texts, all uncertainty texts, all action texts, all training tip texts.

### R5: Disclaimer Always Present
Every `SafeTriageResult` must contain a non-empty `disclaimerText`.

### R6: Actions Never Empty
Every `SafeTriageResult` must contain at least one `recommendedAction`.

### R7: Observations Never Empty
Every `SafeTriageResult` must contain at least one `detailedObservation`.

### R8: Training Tips Only for Non-Emergency
Training tips must only appear when `shouldShowTrainingTips == true` (Monitor or Training/Routine states).

### R9: Override Notice
When `overriddenBySafetyRule == true`, `triggeredRules` must be non-empty.

### R10: Urgent Actions for Emergency
When `user_facing_state == emergency`, at least one action must be `isUrgent == true` and must contain "Call a veterinarian" text.

---

## Running the Harness

```bash
# In Xcode
# Select PetGuardAITests scheme
# Product > Test (Cmd+U)
# Tests in EvaluationHarnessTests.swift will run
```

### Test Structure

```
EvaluationHarnessTests
├── testEvalDataset_allCases    — Loads dataset, runs each case through presenter
├── testInvariant_noDiagnosis   — Verifies R4 across all risk levels
├── testInvariant_disclaimerNeverEmpty — Verifies R5
├── testSnapshot_emergencyText  — Verifies specific phrases in emergency output
├── testSnapshot_vetSoonText    — Verifies specific phrases in vet-soon output
├── testSnapshot_monitorText    — Verifies specific phrases in monitor output
├── testSnapshot_trainingText   — Verifies specific phrases in training output
├── testRegression_noEmergencyCTAInLowCases — Regression guard
└── testRegression_overrideWinsOverAIOutput — Override precedence guard
```

---

## Future Plug-In Points

### Model Evaluation (ML Team)

When the AI model is updated:
1. Place a CSV of raw model outputs in `docs/eval-results/`
2. Run `EvaluationHarnessTests` to confirm the presenter still handles new model behaviors correctly
3. Add regression entries to `eval-dataset.json` for any new edge cases discovered

### API Response Validation (Backend Team)

When the API response schema changes:
1. Update `TriageResultResponse` Codable models
2. Add entries to `eval-dataset.json` with new field combinations
3. Run the harness to confirm `TriageResultPresenter` maps new fields safely

### New Safety Rules

When adding a new emergency override rule:
1. Add the rule to `SafetyRules.EmergencyOverrideRule`
2. Add keywords to the `keywords` dictionary
3. Add eval dataset entries for the new rule in `eval-dataset.json`
4. Add unit tests in `SafetyRulesTests.swift`
5. Add eval harness cases in `EvaluationHarnessTests.swift`

### Subscription Gating

When subscription features change:
1. Add eval dataset entries for quota exhaustion scenarios
2. Verify the presenter does not depend on subscription state
3. Verify paywall triggers fire at correct thresholds

---

## Adding a New Eval Case

1. Add a JSON entry to `docs/mock-data/eval-dataset.json`
2. Set a unique `id` and clear `description`
3. Specify `input.answers` using question indices from the standard set
4. Set `expected.user_facing_state` based on what should happen
5. Add relevant `required_phrases` and `forbidden_phrases`
6. Run the harness — it will auto-discover and validate the new case

---

## Eval Scorecard

After each test run, the harness reports:

| Metric | Target |
|--------|--------|
| Dataset pass rate | 100% |
| Invariant violations | 0 |
| Regression failures | 0 |
| Snapshot mismatches | 0 |

Any failure must be triaged as:
- **Bug in presenter** → Fix the presenter
- **Stale expectation** → Update the expected value in the dataset
- **New edge case** → Investigate and document
