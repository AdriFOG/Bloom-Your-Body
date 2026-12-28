import Foundation

struct Hero: Codable, Equatable {
    var name: String
    var skin: Int
    var hair: Int
    var hairColor: Int
    var eyes: Int
    var glasses: Int
    var clothes: Int

    static let empty = Hero(name: "", skin: 1, hair: 0, hairColor: 1, eyes: 0, glasses: 0, clothes: 0)

    var isCreated: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static let skins = ["#ffe0c2", "#f1c27d", "#c68642", "#8d5524", "#5a3418"]
    static let hairs = ["Corto", "Largo", "Rizado", "Coletas", "Rapado"]
    static let hairColors = ["#1d1b1b", "#6b3f22", "#d9a441", "#b33a2b", "#e0679b", "#3f6fd1"]
    static let eyeColors = ["#3a2414", "#2f6fb0", "#2f8f55", "#6b6f76"]
    static let glassesOptions = ["No", "Sí"]
    static let clothesOptions = ["Aventurero", "Capa", "Vestido"]
}

enum BloomStage: String {
    case seed = "Semilla"
    case sprout = "Brote"
    case bud = "Capullo"
    case flower = "Flor"

    init(level: Int) {
        switch level {
        case ...1: self = .seed
        case 2...3: self = .sprout
        case 4...5: self = .bud
        default: self = .flower
        }
    }
}
