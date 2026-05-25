# PetGuard AI

An iOS application for dog and cat owners that provides AI-based health and behavior triage information. Users can upload or record a photo or video of their pet, answer a short symptom questionnaire, receive a risk assessment with recommended next actions, see nearby veterinary clinics, and manage a premium subscription.

**Disclaimer:** This app provides informational triage only. It is not a medical diagnosis tool, does not prescribe medication, and makes no claims of certainty. Always consult a licensed veterinarian for health concerns.

---

## Requirements

- Xcode 16+
- iOS 17.0+
- Swift 6

## Project Structure

```
PetGuardAI/
├── App/                    — @main entry point, TabView, global state
├── Models/                 — Domain types (Pet, TriageResult, SymptomQuestion, etc.)
├── Services/
│   ├── Protocols/          — Async service interfaces (DI contracts)
│   ├── Mock/               — Mock implementations for development/testing
│   └── Live/               — TODO: Skeleton stubs for backend integration
├── ViewModels/             — @MainActor ObservableObject state managers
├── Views/
│   ├── Tabs/               — Home, Analyze, Journal, Care, Profile
│   ├── Analyze/            — PetSelection → MediaCapture → Questionnaire → Processing → Result
│   ├── Settings/           — Settings, Privacy Policy, Data Sharing Consent, Delete Account
│   ├── Pet/                — Add/Edit Pet, Pet Detail
│   └── Components/         — RiskLevelBadge, EmergencyCTA, ClinicCard
├── Resources/              — Constants
├── Utilities/              — DateFormatter extensions
PetGuardAITests/            — Unit tests for triage logic and view models
```

## How to Build & Run

1. Open the project in Xcode:
   - Locate the `PetGuardAI` folder
   - Double-click on any `.swift` file or drag the folder into Xcode
   - Create a new **iOS App** project in Xcode and add the source files to it, OR
   - Use the following steps for a manual Xcode project:

2. **Create Xcode project (one-time setup):**
   - Open Xcode → File → New → Project
   - Select **iOS → App**, click Next
   - Product Name: `PetGuardAI`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Minimum Deployment: **iOS 17.0**
   - Save into the parent directory (next to the existing `PetGuardAI` and `PetGuardAITests` folders)
   - Add the contents of `PetGuardAI/` to the project (drag folders into Xcode, ensuring "Create groups" is selected)
   - Add the `PetGuardAITests/` folder to the test target

3. **Build:** Select the `PetGuardAI` scheme, then `Product → Build` (Cmd+B)

4. **Run:** Select an iOS 17+ simulator, then `Product → Run` (Cmd+R)

5. **Test:** `Product → Test` (Cmd+U)

## Current State

The app currently runs entirely with **mock services**. This means:
- All AI triage results are computed locally using a simple rule-based mock
- Clinics are hardcoded sample data
- Auth always succeeds in the mock
- Subscription is simulated as active

All live service implementations are in `Services/Live/` as skeletons marked with `TODO` comments — ready for backend integration.

## Backend Integration TODO Checklist

| Component | What's Needed | File |
|-----------|---------------|------|
| API Client | Configure `baseURL`, add token injection, implement `request`/`upload` | `LiveAPIClient.swift` |
| Auth | Integrate Firebase Auth / Supabase / custom backend | `LiveAuthService.swift` |
| Triage | Connect to AI model endpoint, handle pre-signed URL media upload | `LiveTriageService.swift` |
| Clinics | Integrate Google Places API or similar for real clinic data | `LiveClinicService.swift` |
| Subscription | Integrate RevenueCat SDK, wire up paywall UI | `ProfileView.swift` subscription section |
| Emergency phone | Replace hardcoded 911 with location-aware emergency vet number | `EmergencyCTA.swift` |
| Consent persistence | Persist consent to UserDefaults / Keychain | `SettingsViewModel.swift` |

## Architecture Notes

- **DI**: Services are protocol-based. ViewModels receive services via initializer injection (defaulting to mocks). For live builds, swap services in `AppState` or a DI container.
- **Async/await**: All service calls use structured concurrency.
- **@MainActor**: All ViewModels are MainActor-bound; views observe `@Published` properties.
- **Consent**: Media cannot be sent to third-party AI services without explicit user consent. Consent is shown on first Analyze flow and can be managed in Settings.
- **Privacy**: Uploaded media is processed in real-time and not stored after analysis.

## Assumptions Made

1. The triage AI model runs server-side; the mock computes risk from answer severity counts as a placeholder.
2. Clinics are loaded from a location-based API (Google Places); currently hardcoded samples.
3. RevenueCat is the chosen subscription provider; placeholder prepared but no SDK dependency added.
4. Users must grant consent before any media leaves the device — consent prompt appears on first Analyze flow.
5. Emergency CTA uses a generic 911 number placeholder — needs location-aware lookup.
6. No backend persistence in mock mode — journal and pet data are in-memory only.

## Demo Notes

For demonstration with sample data:
- Two pets are pre-loaded (Buddy the Golden Retriever and Luna the Siamese)
- All questionnaire answers produce a triage result from the mock service
- Privacy Policy content is included in-app
- Consent flow is functional
