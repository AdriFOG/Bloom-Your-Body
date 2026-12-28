import Foundation

struct Mission: Identifiable, Codable, Equatable {
    let id: UUID
    let title: String
    let category: Category
    var isCompleted: Bool
    
    enum Category: String, Codable, CaseIterable {
        case salud = "Salud"
        case higiene = "Higiene"
        case tareas = "Tareas"
    }
    
    init(id: UUID = UUID(), title: String, category: Category, isCompleted: Bool = false) {
        self.id = id
        self.title = title
        self.category = category
        self.isCompleted = isCompleted
    }
}
