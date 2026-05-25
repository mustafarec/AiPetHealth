import Foundation

struct SafetyRules: Sendable {

    struct OverrideResult: Equatable, Sendable {
        let triggered: Bool
        let matchedRules: [EmergencyOverrideRule]
        let summary: String

        static let none = OverrideResult(triggered: false, matchedRules: [], summary: "")
    }

    enum EmergencyOverrideRule: String, CaseIterable, Identifiable, Sendable {
        case difficultyBreathing = "difficulty_breathing"
        case collapseUnresponsiveness = "collapse_unresponsiveness"
        case seizure = "seizure"
        case paleBlueGums = "pale_blue_gums"
        case toxinSuspicion = "toxin_suspicion"
        case uncontrolledBleeding = "uncontrolled_bleeding"
        case cannotUrinate = "cannot_urinate"
        case nonWeightBearingLameness = "non_weight_bearing_lameness"

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .difficultyBreathing: return "Difficulty breathing"
            case .collapseUnresponsiveness: return "Collapse or unresponsiveness"
            case .seizure: return "Seizure"
            case .paleBlueGums: return "Pale or blue gums"
            case .toxinSuspicion: return "Possible toxin exposure"
            case .uncontrolledBleeding: return "Uncontrolled bleeding"
            case .cannotUrinate: return "Cannot urinate"
            case .nonWeightBearingLameness: return "Cannot bear weight on limb"
            }
        }

        var reasonText: String {
            switch self {
            case .difficultyBreathing:
                return "Your pet may be having difficulty breathing. This can indicate a serious condition affecting the airway, lungs, or heart."
            case .collapseUnresponsiveness:
                return "Collapse or unresponsiveness can signal a critical condition affecting the brain, heart, or circulation."
            case .seizure:
                return "Seizures may indicate neurological issues, toxin exposure, or metabolic problems that require immediate evaluation."
            case .paleBlueGums:
                return "Pale or blue-tinged gums can indicate poor oxygenation or circulation — a sign that needs urgent attention."
            case .toxinSuspicion:
                return "If your pet may have ingested something toxic, time is critical. Some toxins act quickly and can cause severe harm."
            case .uncontrolledBleeding:
                return "Uncontrolled bleeding can lead to dangerous blood loss and requires immediate veterinary intervention."
            case .cannotUrinate:
                return "Inability to urinate — especially in male cats — can indicate a life-threatening urinary blockage."
            case .nonWeightBearingLameness:
                return "Complete inability to bear weight may indicate a fracture, dislocation, or severe soft tissue injury."
            }
        }
    }

    private let keywords: [EmergencyOverrideRule: [String]] = [
        .difficultyBreathing: [
            "difficulty breathing", "labored breathing", "gasping", "cannot breathe",
            "struggling to breathe", "short of breath", "choking", "suffocating",
            "breathing heavily", "panting excessively", "abdominal breathing",
            "open mouth breathing", "respiratory distress"
        ],
        .collapseUnresponsiveness: [
            "collapsed", "unresponsive", "not responding", "unconscious",
            "fainted", "passed out", "cannot wake", "barely moving",
            "won't get up", "cannot stand", "limp", "collapsing"
        ],
        .seizure: [
            "seizure", "convulsion", "shaking uncontrollably", "tremors",
            "fitting", "spasms", "twitching", "convulsing", "seizing",
            "jerking movements", "paddling"
        ],
        .paleBlueGums: [
            "pale gums", "blue gums", "white gums", "grey gums",
            "bluish gums", "pale mucous", "discolored gums", "gum color",
            "pale tongue", "blue tongue"
        ],
        .toxinSuspicion: [
            "ate something toxic", "poison", "toxin", "chocolate",
            "xylitol", "grapes", "raisins", "lily", "antifreeze",
            "rat poison", "medication ingestion", "overdose",
            "cleaning product", "pesticide", "toxic plant",
            "ingested", "swallowed something", "may have eaten"
        ],
        .uncontrolledBleeding: [
            "bleeding heavily", "won't stop bleeding", "uncontrolled bleeding",
            "gushing blood", "severe bleeding", "bleeding a lot",
            "blood loss", "hemorrhage", "profuse bleeding",
            "bleeding from wound", "blood everywhere"
        ],
        .cannotUrinate: [
            "cannot urinate", "unable to urinate", "not urinating",
            "straining to urinate", "cannot pee", "blocked",
            "urinary blockage", "no urine", "trying to urinate but nothing",
            "crying while urinating", "frequent attempts to urinate"
        ],
        .nonWeightBearingLameness: [
            "cannot bear weight", "non weight bearing", "not using leg",
            "holding leg up", "carrying leg", "won't put foot down",
            "cannot walk on", "hopping on three legs", "dragging leg",
            "cannot use limb", "severe lameness"
        ],
    ]

    func evaluate(
        answers: [SymptomQuestion],
        signals: [SignalDetail]
    ) -> OverrideResult {
        var matched: [EmergencyOverrideRule] = []

        for rule in EmergencyOverrideRule.allCases {
            if matchesRule(rule, answers: answers, signals: signals) {
                matched.append(rule)
            }
        }

        guard !matched.isEmpty else { return .none }

        let summary: String
        if matched.count == 1 {
            summary = matched[0].reasonText
        } else {
            let names = matched.map { $0.displayName.lowercased() }.joined(separator: " and ")
            summary = "Multiple signs were detected including \(names). These may indicate a condition that needs immediate professional evaluation."
        }

        return OverrideResult(triggered: true, matchedRules: matched, summary: summary)
    }

    private func matchesRule(
        _ rule: EmergencyOverrideRule,
        answers: [SymptomQuestion],
        signals: [SignalDetail]
    ) -> Bool {
        guard let ruleKeywords = keywords[rule] else { return false }

        let lowercasedKeywords = ruleKeywords.map { $0.lowercased() }

        for answer in answers {
            guard let selectedIndex = answer.selectedOptionIndex,
                  selectedIndex >= 2 else { continue }
            let answerText = answer.options[selectedIndex].lowercased()
            for keyword in lowercasedKeywords {
                if answerText.contains(keyword) {
                    return true
                }
            }
            let questionText = answer.text.lowercased()
            let combined = "\(questionText) \(answerText)"
            for keyword in lowercasedKeywords {
                if combined.contains(keyword) {
                    return true
                }
            }
        }

        for signal in signals {
            let signalText = signal.signal.lowercased()
            for keyword in lowercasedKeywords {
                if signalText.contains(keyword) {
                    return true
                }
            }
            if let region = signal.bodyRegion?.lowercased() {
                for keyword in lowercasedKeywords {
                    if region.contains(keyword) {
                        return true
                    }
                }
            }
        }

        return false
    }
}
