import Foundation

struct StateScore: Identifiable {
    let id: String
    let state: String
    let populationThousands: Double
    let verifiedCompletions: Int

    var scorePerTenThousand: Double {
        Double(verifiedCompletions) / (populationThousands * 1_000) * 10_000
    }
}

enum PopulationService {
    static let sourceURL = URL(string: "https://data.gov.my/data-catalogue/population_state")!
    static let sourceNote = "DOSM Population Table: States, 2026; both sexes, all ages and ethnicities. Population is reported in thousands."

    // Official 2026 population denominators from data.gov.my. Completion totals are demo fixtures.
    static let scores: [StateScore] = [
        .init(id: "pls", state: "Perlis", populationThousands: 297.3, verifiedCompletions: 1_296),
        .init(id: "png", state: "Pulau Pinang", populationThousands: 1_808.3, verifiedCompletions: 7_089),
        .init(id: "sbh", state: "Sabah", populationThousands: 3_767.0, verifiedCompletions: 13_450),
        .init(id: "sgr", state: "Selangor", populationThousands: 7_454.2, verifiedCompletions: 24_674),
        .init(id: "jhr", state: "Johor", populationThousands: 4_224.3, verifiedCompletions: 13_433),
        .init(id: "srw", state: "Sarawak", populationThousands: 2_539.8, verifiedCompletions: 7_238),
        .init(id: "prk", state: "Perak", populationThousands: 2_577.9, verifiedCompletions: 6_187),
        .init(id: "kdh", state: "Kedah", populationThousands: 2_237.4, verifiedCompletions: 4_922)
    ].sorted { $0.scorePerTenThousand > $1.scorePerTenThousand }
}
