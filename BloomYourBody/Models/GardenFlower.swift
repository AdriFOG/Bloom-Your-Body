import Foundation

struct GardenFlower: Identifiable, Equatable {
    let id: String
    let chainID: String
    let name: String
    let petal: String
    let center: String
    let stem: String
    let accent: String
    let shape: Shape

    enum Shape: String, Equatable {
        case lily
        case moon
        case sunflower
        case blossom
        case daisy
        case lavender
        case violet
        case rose
        case heart
        case star
        case pansy
        case tulip
        case dandelion
        case poppy
        case clover
        case mum
        case lotus
        case hydrangea
        case iris
        case forgetmenot
    }

    static let all: [GardenFlower] = [
        flower("salud.agua", "Lirio de agua", "#7ec8e3", "#f4f1de", "#2f8f55", "#3f6fd1", .lily),
        flower("salud.sueno", "Flor de luna", "#d9d4f0", "#f7f1c8", "#4a5a8c", "#9aa4d6", .moon),
        flower("salud.movimiento", "Girasol", "#f0c040", "#6b3f22", "#2f8f55", "#ffd24d", .sunflower),
        flower("salud.alimentos", "Flor de manzano", "#ffd1ec", "#fffdf6", "#2f8f55", "#e0679b", .blossom),
        flower("higiene.bucal", "Margarita", "#fffdf6", "#ffd966", "#2f8f55", "#f4f1de", .daisy),
        flower("higiene.manos", "Lavanda", "#9b7ed9", "#6b4ea0", "#2f8f55", "#cbb6ef", .lavender),
        flower("higiene.habitacion", "Violeta", "#7a5ea8", "#ffd966", "#2f8f55", "#b79adf", .violet),
        flower("higiene.piel", "Rosa suave", "#f2a0b5", "#e0679b", "#2f8f55", "#ffd1ec", .rose),
        flower("autoestima.compasion", "Flor corazón", "#e0455a", "#ff8fa3", "#2f8f55", "#ffd1ec", .heart),
        flower("autoestima.micrologros", "Estrella dorada", "#ffd24d", "#fff3b0", "#2f8f55", "#f0c040", .star),
        flower("autoestima.dialogo", "Pensamiento", "#6b4ea0", "#ffd966", "#2f8f55", "#f2a0b5", .pansy),
        flower("autoestima.limites", "Tulipán", "#d9588a", "#a8323a", "#2f8f55", "#ff8fa3", .tulip),
        flower("economia.gastos", "Diente de león", "#ffd966", "#f0c040", "#2f8f55", "#fff3b0", .dandelion),
        flower("economia.compras", "Amapola", "#e0455a", "#1d1b1b", "#2f8f55", "#ff8fa3", .poppy),
        flower("economia.ahorro", "Trébol florido", "#5fd39a", "#fffdf6", "#2f8f55", "#2f8f55", .clover),
        flower("economia.organizacion", "Crisantemo", "#f0a35e", "#a0413c", "#2f8f55", "#ffd24d", .mum),
        flower("psicologia.respiracion", "Loto", "#f7c6d8", "#fffdf6", "#2f8f55", "#e8a0bf", .lotus),
        flower("psicologia.emocion", "Hortensia", "#7aa2e3", "#c9d8f5", "#2f8f55", "#4a5a8c", .hydrangea),
        flower("psicologia.atencion", "Iris", "#4a5a8c", "#ffd966", "#2f8f55", "#7a6bb5", .iris),
        flower("psicologia.estres", "Nomeolvides", "#6aa7e8", "#ffd966", "#2f8f55", "#bdeaff", .forgetmenot)
    ]

    static func flower(for chainID: String) -> GardenFlower? {
        all.first { $0.chainID == chainID }
    }

    static func rewardID(for chainID: String) -> String {
        "flower.\(chainID)"
    }

    private static func flower(
        _ chainID: String,
        _ name: String,
        _ petal: String,
        _ center: String,
        _ stem: String,
        _ accent: String,
        _ shape: Shape
    ) -> GardenFlower {
        GardenFlower(
            id: rewardID(for: chainID),
            chainID: chainID,
            name: name,
            petal: petal,
            center: center,
            stem: stem,
            accent: accent,
            shape: shape
        )
    }
}
