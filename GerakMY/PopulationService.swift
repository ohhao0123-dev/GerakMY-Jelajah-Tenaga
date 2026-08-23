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

struct StatePopulation: Identifiable {
    let id: String
    let state: String
    let populationThousands: Double
    let demoCompletions: Int

    var populationMillions: Double { populationThousands / 1_000 }
    var scorePerTenThousand: Double { Double(demoCompletions) / (populationThousands * 1_000) * 10_000 }
}

enum PopulationService {
    static let sourceURL = URL(string: "https://data.gov.my/data-catalogue/population_state")!
    static let sourceNote = "DOSM Population Table: States, 2026; both sexes, all ages and ethnicities. Population is reported in thousands."

    // Population values are official 2026 denominators from data.gov.my.
    // Completion totals are deterministic demo fixtures until a production event backend is connected.
    static let populations: [StatePopulation] = [
        .init(id: "jhr", state: "Johor", populationThousands: 4_224.3, demoCompletions: 13_433),
        .init(id: "kdh", state: "Kedah", populationThousands: 2_237.4, demoCompletions: 4_922),
        .init(id: "ktn", state: "Kelantan", populationThousands: 1_925.3, demoCompletions: 5_371),
        .init(id: "mlk", state: "Melaka", populationThousands: 1_057.4, demoCompletions: 3_278),
        .init(id: "nsn", state: "Negeri Sembilan", populationThousands: 1_248.5, demoCompletions: 3_621),
        .init(id: "phg", state: "Pahang", populationThousands: 1_686.2, demoCompletions: 4_553),
        .init(id: "prk", state: "Perak", populationThousands: 2_577.9, demoCompletions: 6_187),
        .init(id: "pls", state: "Perlis", populationThousands: 297.3, demoCompletions: 1_296),
        .init(id: "png", state: "Pulau Pinang", populationThousands: 1_808.3, demoCompletions: 7_089),
        .init(id: "sbh", state: "Sabah", populationThousands: 3_767.0, demoCompletions: 13_450),
        .init(id: "srw", state: "Sarawak", populationThousands: 2_539.8, demoCompletions: 7_238),
        .init(id: "sgr", state: "Selangor", populationThousands: 7_454.2, demoCompletions: 24_674),
        .init(id: "trg", state: "Terengganu", populationThousands: 1_260.9, demoCompletions: 3_278),
        .init(id: "kul", state: "W.P. Kuala Lumpur", populationThousands: 2_082.3, demoCompletions: 6_121),
        .init(id: "lbn", state: "W.P. Labuan", populationThousands: 101.1, demoCompletions: 322),
        .init(id: "pjy", state: "W.P. Putrajaya", populationThousands: 121.4, demoCompletions: 401)
    ]

    static let scores: [StateScore] = populations.map {
        StateScore(id: $0.id, state: $0.state, populationThousands: $0.populationThousands, verifiedCompletions: $0.demoCompletions)
    }.sorted { $0.scorePerTenThousand > $1.scorePerTenThousand }
}
