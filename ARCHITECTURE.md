# PetGuard AI — Architecture Plan

## Overview
PetGuard AI is an iOS app (SwiftUI) for dog and cat owners. Users upload/record a photo/video
of their pet, answer a symptom questionnaire, and receive an AI triage result with risk level,
visible signals, uncertainty notes, next actions, emergency CTA, and training tips.

**Important:** This is **not** a medical diagnosis tool. Results are informational triage only.

---

## Tech Stack
- Swift 6 + SwiftUI
- iOS 17+ target
- NavigationStack for deep navigation
- TabView for top-level tabs
- PhotosPicker (media import)
- AVKit/VideoPlayer (preview)
- MapKit (clinic map)
- async/await throughout
- Protocol-based services for DI and testability
- No external dependencies (RevenueCat placeholder prepared)

---

## Folder Structure
```
PetGuardAI/
├── App/
│   ├── PetGuardAIApp.swift          — @main entry, DI container
│   ├── ContentView.swift            — TabView + NavigationStack root
│   └── AppState.swift               — Global observable state
├── Models/
│   ├── Pet.swift
│   ├── TriageResult.swift
│   ├── SymptomQuestion.swift
│   ├── VeterinaryClinic.swift
│   ├── UserProfile.swift
│   └── ConsentRecord.swift
├── Services/
│   ├── Protocols/
│   │   ├── APIClientProtocol.swift
│   │   ├── AuthServiceProtocol.swift
│   │   ├── TriageServiceProtocol.swift
│   │   ├── ClinicServiceProtocol.swift
│   │   └── SubscriptionServiceProtocol.swift
│   ├── Mock/
│   │   ├── MockAPIClient.swift
│   │   ├── MockAuthService.swift
│   │   ├── MockTriageService.swift
│   │   ├── MockClinicService.swift
│   │   └── MockSubscriptionService.swift
│   └── Live/
│       ├── LiveAPIClient.swift       — TODO: backend integration
│       ├── LiveAuthService.swift     — TODO: backend integration
│       ├── LiveTriageService.swift   — TODO: backend integration
│       └── LiveClinicService.swift   — TODO: backend integration
├── ViewModels/
│   ├── AnalyzeViewModel.swift
│   ├── JournalViewModel.swift
│   ├── CareViewModel.swift
│   ├── ProfileViewModel.swift
│   ├── HomeViewModel.swift
│   └── SettingsViewModel.swift
├── Views/
│   ├── Tabs/
│   │   ├── HomeView.swift
│   │   ├── AnalyzeView.swift
│   │   ├── JournalView.swift
│   │   ├── CareView.swift
│   │   └── ProfileView.swift
│   ├── Analyze/
│   │   ├── PetSelectionView.swift
│   │   ├── MediaCaptureView.swift
│   │   ├── SymptomQuestionnaireView.swift
│   │   ├── ProcessingView.swift
│   │   └── TriageResultView.swift
│   ├── Settings/
│   │   ├── SettingsView.swift
│   │   ├── PrivacyPolicyView.swift
│   │   ├── DataSharingConsentView.swift
│   │   └── DeleteAccountView.swift
│   ├── Pet/
│   │   ├── PetDetailView.swift
│   │   └── AddEditPetView.swift
│   └── Components/
│       ├── RiskLevelBadge.swift
│       ├── EmergencyCTA.swift
│       └── ClinicCard.swift
├── Resources/
│   └── Constants.swift
└── Utilities/
    └── DateFormatter+Extensions.swift
```

---

## Navigation Graph
```
TabView
├── Home (dashboard, recent triages, quick-start CTA)
├── Analyze
│   ├── PetSelectionView → MediaCaptureView → SymptomQuestionnaireView
│   │   → ProcessingView → TriageResultView
├── Journal (history list → TriageResultView detail)
├── Care (nearby clinics, tips, resources)
└── Profile
    ├── User info
    ├── Manage pets → AddEditPetView
    ├── Settings → PrivacyPolicyView / DataSharingConsentView / DeleteAccountView
    └── Subscription (placeholder for RevenueCat)
```

---

## Data Flow
```
View ──(user action)──> ViewModel ──(async call)──> Service Protocol
                                                         │
                                       ┌─────────────────┴─────────────────┐
                                       │                                   │
                                  Mock Service                      Live Service
                                 (dev/testing)                  (to backend API)
```

- ViewModels hold `@Published` state
- Views observe ViewModels via `@StateObject` / `@ObservedObject`
- Services injected at app root via `AppState`

---

## Key Design Decisions

| Decision | Rationale |
|----------|-----------|
| No AI calls from client | Security; API keys stay on server |
| Protocol-based services | Testability; swap mock/live at DI level |
| No external SDKs | Keep it minimal; RevenueCat placeholder only |
| Consent required before media upload | GDPR/privacy compliance |
| Mock services return realistic sample data | Dev UX without a backend |
| All results carry uncertainty note | Compliance — not a diagnosis tool |
| Emergency CTA only for high-risk triage | Avoid alarm fatigue |

---

## Consent Flow
1. First time user opens Analyze → show consent prompt
2. Consent stored in `AppState.consentRecord`
3. Can be revoked in Settings
4. When revoked, media uploads block and show "consent required"

---

## Subscription Placeholder (RevenueCat)
- `SubscriptionServiceProtocol` defines `isSubscribed`, `offerings`, `purchase(package)`, `restore`
- `MockSubscriptionService` always returns `isSubscribed = true`
- `LiveSubscriptionService` is a TODO skeleton
- Profile → Subscription row links to paywall placeholder

---

## Testing Strategy
- `PetGuardAITests/`
  - `TriageResultTests.swift` — unit tests for risk level mapping, emergency detection, next-actions logic
  - `AnalyzeViewModelTests.swift` — unit tests for state transitions through the analyze flow
  - `MockTriageServiceTests.swift` — verify mock returns expected shape
- To run: open in Xcode, Cmd+U
