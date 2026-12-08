//
//  DraftLearning.swift
//  BrawlDraft
//
//  Обучение на драфтах: накопленная статистика побед по бравлерам и по парам ролей.
//  Сглаживание Байеса держит оценки честными при малом числе игр.
//

import Foundation

struct WinRecord: Codable, Hashable {
    var wins: Int = 0
    var games: Int = 0

    var winRate: Double {
        games == 0 ? 0.5 : Double(wins) / Double(games)
    }

    /// Винрейт со сглаживанием: недоверяет выборке из одной-двух игр.
    func smoothedRate(prior: Double = 0.5, weight: Double = 4) -> Double {
        (Double(wins) + prior * weight) / (Double(games) + weight)
    }

    /// Доверие к выборке, 0...1.
    var confidence: Double {
        min(1, Double(games) / 12)
    }
}

struct DraftLearning: Codable, Equatable {
    var brawlers: [String: WinRecord] = [:]
    var rolePairs: [String: WinRecord] = [:]
    var totalDrafts: Int = 0
    var totalWins: Int = 0

    var overallWinRate: Double {
        totalDrafts == 0 ? 0.5 : Double(totalWins) / Double(totalDrafts)
    }

    var learnedBrawlerCount: Int {
        brawlers.values.filter { $0.games >= 1 }.count
    }

    func record(for name: String) -> WinRecord {
        brawlers[name] ?? WinRecord()
    }

    static func pairKey(ours: Role, theirs: Role) -> String {
        "\(ours.rawValue)>\(theirs.rawValue)"
    }

    func pairRecord(ours: Role, theirs: Role) -> WinRecord {
        rolePairs[DraftLearning.pairKey(ours: ours, theirs: theirs)] ?? WinRecord()
    }

    /// Поправка к оценке бравлера от собственной статистики, -1...1.
    func adjustment(for name: String) -> Double {
        let record = record(for: name)
        guard record.games > 0 else { return 0 }
        let edge = record.smoothedRate() - 0.5
        return max(-1, min(1, edge * 2)) * record.confidence
    }

    /// Как бравлер с ролью `role` выступает против уже собранной чужой команды.
    func roleMatchupAdjustment(role: Role, enemyRoles: [Role]) -> Double {
        guard !enemyRoles.isEmpty else { return 0 }
        var total = 0.0
        var weight = 0.0
        for enemy in enemyRoles {
            let record = pairRecord(ours: role, theirs: enemy)
            guard record.games > 0 else { continue }
            total += (record.smoothedRate() - 0.5) * 2 * record.confidence
            weight += 1
        }
        guard weight > 0 else { return 0 }
        return max(-1, min(1, total / weight))
    }

    mutating func absorb(draft: DraftState, won: Bool) {
        guard !draft.ourPicks.isEmpty else { return }
        totalDrafts += 1
        if won { totalWins += 1 }

        for name in draft.ourPicks {
            var record = brawlers[name] ?? WinRecord()
            record.games += 1
            if won { record.wins += 1 }
            brawlers[name] = record
        }

        let enemyRoles = draft.enemyTeam.flatMap(\.roles)
        for brawler in draft.ourTeam {
            for role in brawler.roles {
                for enemyRole in Set(enemyRoles) {
                    let key = DraftLearning.pairKey(ours: role, theirs: enemyRole)
                    var record = rolePairs[key] ?? WinRecord()
                    record.games += 1
                    if won { record.wins += 1 }
                    rolePairs[key] = record
                }
            }
        }
    }

    mutating func reset() {
        self = DraftLearning()
    }
}

/// Хранилище статистики в общем контейнере приложения и его расширений.
enum LearningStore {
    static let key = "brawldraft.learning.v1"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: AppGroup.identifier) ?? .standard
    }

    static func load() -> DraftLearning {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(DraftLearning.self, from: data) else {
            return DraftLearning()
        }
        return decoded
    }

    static func save(_ learning: DraftLearning) {
        guard let data = try? JSONEncoder().encode(learning) else { return }
        defaults.set(data, forKey: key)
    }
}
