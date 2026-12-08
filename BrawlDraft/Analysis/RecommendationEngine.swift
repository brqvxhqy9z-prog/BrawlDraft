//
//  RecommendationEngine.swift
//  BrawlDraft
//
//  Движок советов: сила в мете, соответствие карте и режиму,
//  контрпики к собранной команде врага, синергия со своими пиками
//  и поправка на личную статистику драфтов.
//

import Foundation

struct Recommendation: Identifiable, Hashable {
    let name: String
    let tier: Tier
    let roles: [Role]
    let score: Int
    let reasons: [String]

    var id: String { name }
    var brawler: Brawler? { BrawlerCatalog.named(name) }
}

struct RecommendationEngine {
    var learning: DraftLearning = DraftLearning()

    // MARK: Вес компонентов (в сумме ~100)

    private enum Weight {
        static let strength = 40.0
        static let map = 24.0
        static let mode = 14.0
        static let counter = 12.0
        static let synergy = 10.0
        static let learned = 8.0
    }

    // MARK: Публичные точки входа

    func pickSuggestions(for state: DraftState, limit: Int = 5) -> [Recommendation] {
        let taken = state.takenNames
        let map = state.battleMap
        let ownTeam = state.ourTeam
        let enemyTeam = state.enemyTeam
        let ownRoles = ownTeam.flatMap(\.roles)
        let enemyRoles = enemyTeam.flatMap(\.roles)

        // Разложено по шагам намеренно: одной цепочкой filter/map/sorted
        // компилятор не выводит типы за разумное время.
        var results: [Recommendation] = []
        results.reserveCapacity(BrawlerCatalog.all.count)
        for brawler in BrawlerCatalog.all where !taken.contains(brawler.name) {
            let item = evaluatePick(
                brawler,
                mode: state.mode,
                map: map,
                ownTeam: ownTeam,
                enemyTeam: enemyTeam,
                ownRoles: ownRoles,
                enemyRoles: enemyRoles
            )
            results.append(item)
        }
        results.sort { lhs, rhs in
            lhs.score == rhs.score ? lhs.name < rhs.name : lhs.score > rhs.score
        }
        if results.count > limit {
            results.removeSubrange(limit..<results.count)
        }
        return results
    }

    func banSuggestions(for state: DraftState, limit: Int = 5) -> [Recommendation] {
        let taken = state.takenNames
        let map = state.battleMap
        let ourTeam = state.ourTeam
        let enemyTeam = state.enemyTeam
        let ourRoles = ourTeam.flatMap(\.roles)
        let enemyRoles = enemyTeam.flatMap(\.roles)

        var results: [Recommendation] = []
        results.reserveCapacity(BrawlerCatalog.all.count)
        for brawler in BrawlerCatalog.all where !taken.contains(brawler.name) {
            let item = evaluateBan(
                brawler,
                mode: state.mode,
                map: map,
                ourRoles: ourRoles,
                enemyRoles: enemyRoles,
                enemyTeam: enemyTeam
            )
            results.append(item)
        }
        results.sort { lhs, rhs in
            lhs.score == rhs.score ? lhs.name < rhs.name : lhs.score > rhs.score
        }
        if results.count > limit {
            results.removeSubrange(limit..<results.count)
        }
        return results
    }

    /// Общая оценка одного бравлера против текущего драфта, 0...100.
    func score(of name: String, in state: DraftState) -> Int {
        guard let brawler = BrawlerCatalog.named(name) else { return 0 }
        return evaluatePick(
            brawler,
            mode: state.mode,
            map: state.battleMap,
            ownTeam: state.ourTeam,
            enemyTeam: state.enemyTeam,
            ownRoles: state.ourTeam.flatMap(\.roles),
            enemyRoles: state.enemyTeam.flatMap(\.roles)
        ).score
    }

    // MARK: Оценка пика

    private func evaluatePick(
        _ brawler: Brawler,
        mode: GameMode,
        map: BattleMap,
        ownTeam: [Brawler],
        enemyTeam: [Brawler],
        ownRoles: [Role],
        enemyRoles: [Role]
    ) -> Recommendation {
        var reasons: [String] = []

        // Сила в мете
        let strength = brawler.tier.strength
        var total = strength * Weight.strength
        if brawler.tier == .s {
            reasons.append("Тир S — вершина меты")
        } else if brawler.tier == .a {
            reasons.append("Тир A — стабильная сила")
        }

        // Соответствие карте
        let mapValue = mapAffinity(for: brawler, map: map)
        total += mapValue * Weight.map
        reasons.append(mapFitReason(mapValue, map: map, roles: brawler.roles))

        // Соответствие режиму
        let modeValue = brawler.roles.map { mode.preference($0) }.max() ?? 0.5
        total += modeValue * Weight.mode
        if modeValue >= 0.9 {
            reasons.append("Топ-роль для режима «\(mode.shortTitle)»")
        }

        // Контрпики к врагу
        let counter = counterValue(for: brawler, enemyTeam: enemyTeam, enemyRoles: enemyRoles)
        if !enemyTeam.isEmpty {
            total += (0.5 + 0.5 * counter) * Weight.counter
            if let best = counterTarget(for: brawler, enemyRoles: enemyRoles), counter > 0.25 {
                reasons.append("Хорошо играет против \(best)")
            } else if counter < -0.25 {
                reasons.append("Уязвим к составу врага")
            }
        } else {
            total += 0.5 * Weight.counter
        }

        // Синергия со своими
        let synergy = synergyValue(for: brawler, ownRoles: ownRoles)
        total += synergy * Weight.synergy
        if !ownTeam.isEmpty {
            if synergy > 0.6 {
                reasons.append("Закрывает пробел в вашем составе")
            } else if synergy < 0.3 {
                reasons.append("Дублирует роль — теряете баланс")
            }
        }

        // Личная статистика
        let learned = learning.adjustment(for: brawler.name)
        let matchups = brawler.roles
            .map { learning.roleMatchupAdjustment(role: $0, enemyRoles: enemyRoles) }
            .max() ?? 0
        let learnedValue = learned * 0.6 + matchups * 0.4
        total += learnedValue * Weight.learned
        if abs(learnedValue) > 0.25 {
            let rate = Int((learning.record(for: brawler.name).winRate * 100).rounded())
            reasons.append(
                learnedValue > 0
                ? "Ваш винрейт на нём — \(rate)%"
                : "Слабо выходит — \(rate)% побед"
            )
        }

        // Проверенные про-связки
        let ownPickNames = ownTeam.map(\.name)
        if let completed = ProDraftLibrary.completedComp(
            with: brawler.name, ownPicks: ownPickNames, mode: mode
        ) {
            total += 9
            reasons.append("Завершает про-связку «\(completed)»")
        } else if let partial = ProDraftLibrary.partialComp(
            with: brawler.name, ownPicks: ownPickNames, mode: mode
        ) {
            total += 4
            reasons.append("Продолжает про-связку «\(partial)»")
        }

        return Recommendation(
            name: brawler.name,
            tier: brawler.tier,
            roles: brawler.roles,
            score: clampScore(total),
            reasons: reasons
        )
    }

    // MARK: Оценка бана

    private func evaluateBan(
        _ brawler: Brawler,
        mode: GameMode,
        map: BattleMap,
        ourRoles: [Role],
        enemyRoles: [Role],
        enemyTeam: [Brawler]
    ) -> Recommendation {
        var reasons: [String] = []

        let strength = brawler.tier.strength
        var total = strength * Weight.strength
        if brawler.tier == .s {
            reasons.append("Слишком силён в этой мете")
        }

        let mapValue = mapAffinity(for: brawler, map: map)
        total += mapValue * Weight.map
        if mapValue > 0.62 {
            reasons.append("Сильно выражен именно на «\(map.name)»")
        }

        let modeValue = brawler.roles.map { mode.preference($0) }.max() ?? 0.5
        total += modeValue * Weight.mode
        if modeValue >= 0.9 {
            reasons.append("Идеальная роль для режима")
        }

        // Угроза именно вашей команде
        let threat = counterValue(for: brawler, enemyTeam: [], enemyRoles: ourRoles)
        if !ourRoles.isEmpty {
            total += (0.5 + 0.5 * threat) * (Weight.counter + 8)
            if threat > 0.25, let target = counterTarget(for: brawler, enemyRoles: ourRoles) {
                reasons.append("Разбирает вашего \(target)")
            }
        } else {
            total += 0.5 * (Weight.counter + 8)
        }

        // Тот, кого враг уже почти наверняка заберёт, — отдельная опасность
        if !enemyTeam.isEmpty {
            reasons.append("Враг уже начал собирать состав")
        }

        let learned = learning.adjustment(for: brawler.name)
        total += learned * Weight.learned
        if learned < -0.25 {
            reasons.append("У вас стабильно проигрывает")
        }

        return Recommendation(
            name: brawler.name,
            tier: brawler.tier,
            roles: brawler.roles,
            score: clampScore(total),
            reasons: reasons
        )
    }

    // MARK: Карта

    /// Насколько роль подходит карте с такими чертами, 0...1.
    private func mapAffinity(for brawler: Brawler, map: BattleMap) -> Double {
        brawler.roles.map { roleAffinity($0, map: map) }.max() ?? 0.5
    }

    private func roleAffinity(_ role: Role, map: BattleMap) -> Double {
        let openness = map.openness - 0.5
        let walls = map.walls - 0.5
        let bushes = map.bushes - 0.5

        let raw: Double
        switch role {
        case .marksman:
            raw = 0.42 + openness * 1.15 - walls * 0.55 - bushes * 0.65
        case .thrower:
            raw = 0.50 + walls * 0.95 - openness * 0.35 - bushes * 0.25
        case .tank:
            raw = 0.48 + bushes * 0.90 - openness * 0.85 + walls * 0.15
        case .assassin:
            raw = 0.46 + bushes * 0.85 - openness * 0.55 + walls * 0.20
        case .controller:
            raw = 0.52 + walls * 0.60 + bushes * 0.10 - openness * 0.20
        case .support:
            raw = 0.52 + walls * 0.25 - openness * 0.10
        case .damage:
            raw = 0.56 + bushes * 0.20 + walls * 0.10
        }
        return max(0.05, min(1, raw))
    }

    private func mapFitReason(_ value: Double, map: BattleMap, roles: [Role]) -> String {
        let primary = roles.first ?? .damage
        if value > 0.70 {
            switch primary {
            case .marksman: return "Открытая «\(map.name)» — простор для стрелка"
            case .thrower: return "Много стен на «\(map.name)» — заряд по укрытиям"
            case .tank: return "Кусты и теснота «\(map.name)» — заход в упор"
            case .assassin: return "Укрытия «\(map.name)» — удобные заходы"
            case .controller: return "Стены «\(map.name)» — контроль зоны"
            case .support: return "Уютная «\(map.name)» под долгий размен"
            case .damage: return "Универсал под любую часть карты"
            }
        } else if value < 0.35 {
            switch primary {
            case .marksman: return "Тесно для стрелка — легко зажмут"
            case .thrower: return "Мало укрытий под навес"
            case .tank: return "Слишком открыто — расстреляют на подходе"
            case .assassin: return "Открытая карта мешает подкрасться"
            default: return "Карта играет против этой роли"
            }
        }
        return "Карта нейтральна к роли"
    }

    // MARK: Контрпики

    private static let namedCounters: [String: [String]] = [
        "Mortis": ["Piper", "Barley", "Brock", "Mandy"],
        "Edgar": ["Piper", "Barley", "Brock", "Dynamik"],
        "Bull": ["Mortis", "Edgar", "Crow"],
        "Mandy": ["Bull", "Frank", "Rosa"],
        "Piper": ["Bull", "El Primo", "Mortis"],
        "Tick": ["Bibi", "Bull", "Mortis"],
        "Lou": ["Edgar", "Mortis", "Fang"],
        "Gale": ["Edgar", "Mortis", "Fang"],
        "Emz": ["Mortis", "Edgar", "Bull"],
        "Chester": ["Piper", "Tick", "Barley"],
        "Colt": ["Bull", "El Primo", "Edgar"]
    ]

    private func counterValue(for brawler: Brawler, enemyTeam: [Brawler], enemyRoles: [Role]) -> Double {
        var edges: [Double] = []

        for enemy in enemyTeam {
            if let preferred = RecommendationEngine.namedCounters[brawler.name],
               preferred.contains(enemy.name) {
                edges.append(0.9)
                continue
            }
            let roleEdges = brawler.roles.flatMap { role in
                enemy.roles.map { DraftRecommendationMath.edge(role, $0) }
            }
            edges.append(roleEdges.max() ?? 0)
        }

        if edges.isEmpty, !enemyRoles.isEmpty {
            let roleEdges = brawler.roles.flatMap { role in
                enemyRoles.map { DraftRecommendationMath.edge(role, $0) }
            }
            return roleEdges.isEmpty ? 0 : roleEdges.reduce(0, +) / Double(roleEdges.count)
        }
        guard !edges.isEmpty else { return 0 }
        return edges.reduce(0, +) / Double(edges.count)
    }

    private func counterTarget(for brawler: Brawler, enemyRoles: [Role]) -> String? {
        if let preferred = RecommendationEngine.namedCounters[brawler.name] {
            return preferred.first
        }
        var best: (role: Role, edge: Double)?
        for enemyRole in Set(enemyRoles) {
            let edge = brawler.roles
                .map { DraftRecommendationMath.edge($0, enemyRole) }
                .max() ?? 0
            if best == nil || edge > best!.edge {
                best = (enemyRole, edge)
            }
        }
        return best?.role.title
    }

    // MARK: Синергия

    private func synergyValue(for brawler: Brawler, ownRoles: [Role]) -> Double {
        guard !ownRoles.isEmpty else { return 0.62 }
        let overlap = brawler.roles.filter { ownRoles.contains($0) }.count
        let distinct = Set(brawler.roles).union(ownRoles).count
        var value = 0.72 - Double(overlap) * 0.28 + Double(distinct) * 0.04
        if ownRoles.contains(.support) && brawler.roles.contains(.tank) { value += 0.10 }
        if ownRoles.contains(.controller) && brawler.roles.contains(.marksman) { value += 0.08 }
        return max(0, min(1, value))
    }

    private func clampScore(_ value: Double) -> Int {
        Int(max(0, min(100, value.rounded())))
    }
}

// MARK: - Таблица ролевых преимуществ

enum DraftRecommendationMath {
    /// Преимущество роли `ours` над ролью `theirs`, от -1 до 1.
    static func edge(_ ours: Role, _ theirs: Role) -> Double {
        if ours == theirs { return 0 }
        return matrix[ours]?[theirs] ?? 0
    }

    private static let matrix: [Role: [Role: Double]] = [
        .marksman: [
            .tank: 0.45, .assassin: -0.55, .thrower: 0.15,
            .support: 0.20, .controller: 0.00, .damage: 0.05
        ],
        .tank: [
            .marksman: 0.45, .thrower: -0.35, .damage: 0.30,
            .controller: 0.10, .support: 0.35, .assassin: 0.25
        ],
        .assassin: [
            .marksman: 0.65, .thrower: 0.60, .support: 0.45,
            .controller: -0.15, .tank: -0.45, .damage: 0.15
        ],
        .thrower: [
            .tank: 0.55, .controller: 0.35, .support: 0.30,
            .marksman: 0.10, .assassin: -0.50, .damage: 0.05
        ],
        .support: [
            .tank: -0.20, .assassin: -0.30, .marksman: 0.10
        ],
        .controller: [
            .assassin: 0.35, .tank: 0.30, .damage: 0.15,
            .thrower: -0.30, .marksman: 0.00
        ],
        .damage: [
            .tank: 0.30, .marksman: 0.35, .thrower: 0.30,
            .assassin: 0.10, .support: 0.25, .controller: 0.00
        ]
    ]
}
