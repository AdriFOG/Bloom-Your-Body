import Foundation

enum HabitPillar: String, Codable, CaseIterable, Identifiable {
    case salud
    case higiene
    case autoestima
    case economia
    case psicologia

    var id: String { rawValue }

    var title: String {
        switch self {
        case .salud: return "Salud"
        case .higiene: return "Higiene"
        case .autoestima: return "Autoestima"
        case .economia: return "Economía"
        case .psicologia: return "Psicología"
        }
    }

    var ally: String {
        switch self {
        case .salud: return "El León Cobarde, que busca valor"
        case .higiene: return "Los Munchkins, habitantes del país del Este"
        case .autoestima: return "El Leñador de Hojalata, que busca un corazón"
        case .economia: return "El Espantapájaros, que busca un cerebro"
        case .psicologia: return "Glinda, la Bruja Buena del Sur"
        }
    }

    var commander: String {
        switch self {
        case .salud: return "Comandante del Agotamiento"
        case .higiene: return "Comandante del Descuido"
        case .autoestima: return "Comandante de la Autocrítica"
        case .economia: return "Comandante del Despilfarro"
        case .psicologia: return "Comandante de la Tormenta"
        }
    }

    var miniNotice: String {
        switch self {
        case .salud: return "Mini: Un pequeño paseo por el camino también te da fuerzas. ¿Hacemos una pausa?"
        case .higiene: return "Mini: ¿Preparamos un rinconcito tranquilo para descansar?"
        case .autoestima: return "Mini: Hoy también hiciste algo valioso. Puedes reconocerlo con cariño."
        case .economia: return "Mini: Si tienes un momento, podemos revisar tus planes con calma."
        case .psicologia: return "Mini: Podemos hacer una pausa y respirar. Aquí estoy."
        }
    }
}

enum HabitStage: Int, Codable, CaseIterable, Comparable {
    case facil = 0
    case moderado = 1
    case avanzado = 2

    var next: HabitStage? { HabitStage(rawValue: rawValue + 1) }
    var previous: HabitStage? { HabitStage(rawValue: rawValue - 1) }

    var title: String {
        switch self {
        case .facil: return "Fácil de empezar"
        case .moderado: return "Moderado"
        case .avanzado: return "Avanzado"
        }
    }

    static func < (lhs: HabitStage, rhs: HabitStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum HabitCadence: String, Codable, CaseIterable {
    case diaria
    case semanal
    case mensual
    case acontecimiento

    var title: String {
        switch self {
        case .diaria: return "Diaria"
        case .semanal: return "Semanal"
        case .mensual: return "Mensual"
        case .acontecimiento: return "Cuando ocurra"
        }
    }

    var usesGentleThreshold: Bool {
        self != .diaria
    }
}

enum HabitMoment: String, Codable, CaseIterable {
    case manana
    case tarde
    case noche
    case cuando

    var title: String {
        switch self {
        case .manana: return "Mañana"
        case .tarde: return "Tarde"
        case .noche: return "Noche"
        case .cuando: return "Cuando lo necesites"
        }
    }
}

struct HabitStep: Codable, Equatable {
    let stage: HabitStage
    let title: String
    let bridge: String
    let estimatedSeconds: Int
    let minimumVersion: String
    let cadence: HabitCadence
    let moment: HabitMoment
}

struct HabitChain: Identifiable, Codable, Equatable {
    let id: String
    let pillar: HabitPillar
    let title: String
    let defaultCue: String
    let cueOptions: [String]
    let steps: [HabitStep]
    let benefit: String
    let sourceIDs: [String]
    let flowerName: String
    let legacyMissionTitles: [String]

    func step(for stage: HabitStage) -> HabitStep {
        steps.first { $0.stage == stage } ?? steps[0]
    }
}

struct HabitProgress: Codable, Equatable {
    let chainID: String
    var currentStage: HabitStage
    var highestStage: HabitStage
    var customCue: String?
    var isActive: Bool
    var preferredWeekday: Int?
    var deferredAtCount: Int?
    var pendingStage: HabitStage?
    var pendingFromDay: String?
}

struct HabitCompletion: Codable, Equatable {
    let chainID: String
    let periodKey: String
    let day: String
    let stage: HabitStage
    let usedMinimumVersion: Bool
    let xp: Int

    var key: String { chainID + "|" + periodKey }
}

struct XPLedgerEntry: Codable, Equatable {
    let key: String
    let xp: Int
    let day: String
}

struct HabitState: Codable, Equatable {
    var schemaVersion: Int
    var totalXP: Int
    var habits: [HabitProgress]
    var completions: [HabitCompletion]
    var cosmeticRewards: [String]
    var ledger: [XPLedgerEntry]
    var onboardingCompleted: Bool
    var lastInvitationDay: String?
    var lastSeenDay: String?
    var migratedFromV1: Bool
    var leftoverTareaDays: [String]
}

enum HabitCalendar {
    static func dayString(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func weekKey(_ date: Date, calendar: Calendar = .current) -> String {
        let week = calendar.component(.weekOfYear, from: date)
        let year = calendar.component(.yearForWeekOfYear, from: date)
        return String(format: "%04d-W%02d", year, week)
    }

    static func monthKey(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }

    static func periodKey(for cadence: HabitCadence, on date: Date, calendar: Calendar = .current) -> String {
        switch cadence {
        case .diaria, .acontecimiento:
            return dayString(date, calendar: calendar)
        case .semanal:
            return weekKey(date, calendar: calendar)
        case .mensual:
            return monthKey(date, calendar: calendar)
        }
    }

    static func weekday(_ date: Date, calendar: Calendar = .current) -> Int {
        calendar.component(.weekday, from: date)
    }

    static func isInWeeklyWindow(preferredWeekday: Int, on date: Date, calendar: Calendar = .current) -> Bool {
        let today = weekday(date, calendar: calendar)
        let start = preferredWeekday
        let delta = (today - start + 7) % 7
        return delta <= 2
    }

    static func isInMonthlyWindow(on date: Date, calendar: Calendar = .current) -> Bool {
        let day = calendar.component(.day, from: date)
        let range = calendar.range(of: .day, in: .month, for: date)
        let last = range?.count ?? 30
        return day <= 7 || day >= last - 2
    }
}
