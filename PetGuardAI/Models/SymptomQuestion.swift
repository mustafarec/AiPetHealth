import Foundation

struct SymptomQuestion: Identifiable, Codable, Equatable {
    let id: UUID = UUID()
    let text: String
    let category: SymptomCategory
    var options: [String]
    var selectedOptionIndex: Int?
}

enum SymptomCategory: String, Codable, CaseIterable {
    case appetite
    case behavior
    case mobility
    case breathing
    case skin
    case elimination
    case eyes
    case general

    var displayName: String {
        switch self {
        case .appetite: return "Appetite"
        case .behavior: return "Behavior"
        case .mobility: return "Mobility"
        case .breathing: return "Breathing"
        case .skin: return "Skin & Coat"
        case .elimination: return "Elimination"
        case .eyes: return "Eyes"
        case .general: return "General"
        }
    }
}

extension [SymptomQuestion] {
    static let standardSet: [SymptomQuestion] = [
        SymptomQuestion(
            text: "Has your pet's appetite changed recently?",
            category: .appetite,
            options: ["Normal", "Eating less than usual", "Eating more than usual", "Not eating at all"]
        ),
        SymptomQuestion(
            text: "Has your pet's energy level changed?",
            category: .behavior,
            options: ["Normal energy", "More tired than usual", "Restless or agitated", "Lethargic / barely moving"]
        ),
        SymptomQuestion(
            text: "Is your pet showing any signs of discomfort when moving?",
            category: .mobility,
            options: ["No issues", "Slight limp or stiffness", "Difficulty getting up", "Cannot walk"]
        ),
        SymptomQuestion(
            text: "Has your pet been coughing, sneezing, or breathing abnormally?",
            category: .breathing,
            options: ["No issues", "Occasional coughing/sneezing", "Labored breathing", "Gasping for air"]
        ),
        SymptomQuestion(
            text: "Have you noticed any skin issues or excessive scratching?",
            category: .skin,
            options: ["No issues", "Mild scratching", "Visible rash or hair loss", "Open sores or bleeding"]
        ),
        SymptomQuestion(
            text: "Has your pet's urination or bowel movements changed?",
            category: .elimination,
            options: ["Normal", "Slightly different", "Diarrhea or constipation", "Blood in stool/urine"]
        ),
        SymptomQuestion(
            text: "Are your pet's eyes red, swollen, or producing discharge?",
            category: .eyes,
            options: ["No issues", "Mild redness", "Swelling or discharge", "Cannot open eyes"]
        ),
        SymptomQuestion(
            text: "How would you describe your pet's overall condition right now?",
            category: .general,
            options: ["Seems fine", "Mildly unwell", "Clearly unwell", "Very worried"]
        ),
    ]
}
