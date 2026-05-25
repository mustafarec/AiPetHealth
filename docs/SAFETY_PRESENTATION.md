# Safety Presentation Logic — PetGuard AI

## Purpose

The safety presentation layer ensures that all user-facing triage output follows a conservative, deterministic safety framework. It runs **before** any AI-generated content reaches the user and can override AI output when safety rules are triggered.

---

## Core Principles

1. **The word "diagnosis" never appears** in any user-facing text. All output emphasizes that this is informational guidance only.
2. **Emergency override rules always win** over AI output. If any emergency rule fires, the result is locked to the Emergency state regardless of what the AI model returned.
3. **Only 4 user-facing states exist:** Emergency, Vet Soon, Monitor, Training / Routine. Raw AI risk levels (low, moderate, high, emergency) are mapped to these 4 states and are never shown directly.
4. **Uncertainty is explicit and calm.** Every result includes notes about what information was available, what was missing, and what could improve future assessments.
5. **All copy is factual, not alarmist.** Emergency scenarios use clear, direct language without panic-inducing phrasing.

---

## User-Facing States

| State | AI Risk Level Mapping | CTA Shown | Training Tips |
|-------|----------------------|-----------|---------------|
| **Emergency** | `emergency` OR any override rule triggered | Call Vet Now + Nearby Clinics | No |
| **Vet Soon** | `high` | Nearby Clinics | No |
| **Monitor** | `moderate` | None | Yes |
| **Training / Routine** | `low` | None | Yes |

### State Descriptions

#### Emergency
Displayed when any emergency override rule fires **or** the AI model returns `emergency` risk level. Shows a red banner with "Call Vet Now" CTA button and "Find Nearby Clinics" link. The disclaimer explicitly notes that safety rules took precedence over automated analysis.

#### Vet Soon
The AI returned `high` risk and no emergency override rules fired. The pet shows signs that warrant a professional examination but are not immediately life-threatening. Shows "Find Nearby Clinics" CTA.

#### Monitor
The AI returned `moderate` risk. Observable signs exist but are mild. The user is advised to track changes. Training tips are shown if available.

#### Training / Routine
The AI returned `low` risk. No concerning signs detected. Routine care and training suggestions are shown.

---

## Emergency Override Rules

Eight deterministic rules run against **all** question answers and AI-detected signals. These rules are isolated from the AI free-text output — they use keyword matching against structured data only.

If **any** rule matches, the result is forced to **Emergency** state.

| Rule | Keywords (examples) | Action |
|------|---------------------|--------|
| `difficulty_breathing` | "difficulty breathing", "gasping", "choking", "respiratory distress" | Emergency |
| `collapse_unresponsiveness` | "collapsed", "unresponsive", "fainted", "cannot wake" | Emergency |
| `seizure` | "seizure", "convulsion", "tremors", "fitting" | Emergency |
| `pale_blue_gums` | "pale gums", "blue gums", "discolored gums" | Emergency |
| `toxin_suspicion` | "poison", "toxin", "chocolate", "xylitol", "antifreeze" | Emergency |
| `uncontrolled_bleeding` | "bleeding heavily", "won't stop bleeding", "hemorrhage" | Emergency |
| `cannot_urinate` | "cannot urinate", "straining", "urinary blockage" | Emergency |
| `non_weight_bearing_lameness` | "cannot bear weight", "holding leg up", "severe lameness" | Emergency |

### How Rules Are Evaluated

1. Question answers are checked — if the selected option text or the question text contains a keyword, the rule fires.
2. Only answers with severity index ≥ 2 (moderate or severe) are checked.
3. AI-detected visual signals are also checked — if any signal text or body region contains a keyword, the rule fires.
4. Rules are evaluated independently; multiple can fire simultaneously.

### Override Precedence

```
SafetyRules.evaluate() → OverrideResult.triggered == true
    ↓
TriageResultPresenter → forces UserFacingState.emergency
    ↓
SafeTriageResult.overriddenBySafetyRule = true
    ↓
SafeTriageResult.triggeredRules = [matched rules]
    ↓
View displays: Emergency banner + "Call Vet Now" CTA + override notice in disclaimer
```

When an override is triggered, the presenter **prepends** urgent actions to the recommended actions list:

1. "Call a veterinarian now or go to the nearest emergency clinic immediately." (priority 1)
2. "Do not wait — some conditions can worsen quickly." (priority 2)

All original AI action items follow after these, with their priorities shifted by +10.

---

## Uncertainty Handling

The presenter adds uncertainty notes in these categories:

| Category | Trigger | Example Text |
|----------|---------|--------------|
| `overall` | Always present | "This information is for guidance only. It is not a medical diagnosis." |
| `media_quality` | Any visual signal confidence < 0.5, or no media uploaded | "The visible signs in the media were subtle. Recording in good lighting with a steady camera can improve results." |
| `data_limitation` | No media analyzed | "No media was available for visual analysis. Adding a photo or video can improve the quality of the assessment." |
| `model_limitation` | From API uncertainty notes | Passed through from the AI model when present |

### Media Quality Issues

The presenter flags these specific conditions:

- **Low confidence visual signal:** Confidence < 0.5 on any AI-detected signal → adds media quality uncertainty note
- **Short clip / poor lighting:** Detected from signal text containing "poor lighting", "dark", "blurry" keywords → adds lighting guidance note
- **No media provided:** `metadata.mediaAnalyzed == false` → suggests adding media next time

---

## Disclaimer Component

Every result includes a disclaimer. The text varies based on state:

**Base text (all states):**
> PetGuard AI provides information to help you make decisions about your pet's care. It is not a medical diagnosis and does not replace a veterinarian's examination.

**Override text (when safety rules triggered):**
> This result was flagged by our safety system because the reported signs may indicate a condition needing urgent attention. The safety system takes precedence over the automated analysis.

**Emergency text (when state is Emergency):**
> If you believe your pet is in distress, trust your judgment and seek veterinary care regardless of this result.

---

## Architecture

```
TriageResult (raw AI output)
    │
    ├──→ SafetyRules.evaluate(answers, signals)
    │         │
    │         └──→ OverrideResult (triggered, rules, summary)
    │
    └──→ TriageResultPresenter.present(result, answers)
              │
              ├── Maps AI risk level → UserFacingState
              ├── Applies override (if any) → forces Emergency
              ├── Builds observations, uncertainty, actions
              ├── Adds media quality notes
              └── Generates disclaimer
              │
              └──→ SafeTriageResult (user-safe output)
                        │
                        └──→ SafeTriageResultView (UI)
```

The `SafetyRules` and `TriageResultPresenter` are pure Swift types with no UI dependencies. They can be unit tested independently.

---

## Testing

All emergency override rules are tested with keyword matching in `SafetyRulesTests.swift`. Tests verify:

- Each rule fires on its specific keywords
- Multiple rules fire simultaneously when applicable
- Normal answers without emergency keywords do not trigger overrides
- The word "diagnosis" never appears in any presenter output
- All 4 user-facing states produce non-empty observations, actions, and disclaimers
- Override-triggered results contain urgent prepended actions

---

## Files

| File | Purpose |
|------|---------|
| `Services/SafetyRules.swift` | Emergency override rules engine |
| `Services/TriageResultPresenter.swift` | Transforms raw result to safe presentation |
| `Views/Components/SafeDisclaimerView.swift` | Calm, factual disclaimer UI component |
| `PetGuardAITests/SafetyRulesTests.swift` | 30+ tests covering all rules and states |
| `docs/mock-data/safe-result-*.json` | 4 sample fixtures |
| `docs/SAFETY_PRESENTATION.md` | This document |
