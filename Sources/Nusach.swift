import Foundation

/// הנוסח, מילה במילה מספריא (tools/build_nusach.py)
struct Nusach: Decodable, Identifiable {
    let id: String
    let name: String
    let before: [String]
    let blessing: String
    let days: [String]
    let after: [String]
    let source: String
}

struct Texts: Decodable {
    let sefirot: [String]
    let nusachim: [Nusach]

    static let shared: Texts = {
        let url = Bundle.main.url(forResource: "nusach", withExtension: "json")!
        return try! JSONDecoder().decode(Texts.self, from: Data(contentsOf: url))
    }()

    func nusach(_ id: String) -> Nusach { nusachim.first { $0.id == id } ?? nusachim[0] }
}
