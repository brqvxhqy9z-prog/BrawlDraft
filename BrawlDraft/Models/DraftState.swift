//
//  DraftState.swift
//  BrawlDraft
//
//  Состояние одного ranked-драфта: баны и пики обеих команд.
//

import Foundation

enum SlotKind: String, Codable, CaseIterable, Identifiable {
    case ourBan
    case enemyBan
    case ourPick
    case enemyPick

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ourBan: return "Ваш бан"
        case .enemyBan: return "Бан врага"
        case .ourPick: return "Ваш пик"
        case .enemyPick: return "Пик врага"
        }
    }

    var capacity: Int {
        switch self {
        case .ourBan, .enemyBan: return 2
        case .ourPick, .enemyPick: return 3
        }
    }

    var isPick: Bool { self == .ourPick || self == .enemyPick }
    var isOurs: Bool { self == .ourPick || self == .ourBan }
}

struct DraftState: Codable, Equatable {
    var mode: GameMode
    var mapName: String
    var ourBans: [String]
    var enemyBans: [String]
    var ourPicks: [String]
    var enemyPicks: [String]

    init(
        mode: GameMode = .gemGrab,
        mapName: String? = nil,
        ourBans: [String] = [],
        enemyBans: [String] = [],
        ourPicks: [String] = [],
        enemyPicks: [String] = []
    ) {
        self.mode = mode
        self.mapName = mapName ?? BattleMap.maps(for: mode)[0].name
        self.ourBans = ourBans
        self.enemyBans = enemyBans
        self.ourPicks = ourPicks
        self.enemyPicks = enemyPicks
    }

    /// Порядок ходов стандартного ranked-драфта: 2 бана каждой стороны, затем 3 пика.
    static let order: [SlotKind] = [
        .ourBan, .enemyBan, .ourBan, .enemyBan,
        .ourPick, .enemyPick, .ourPick, .enemyPick, .ourPick, .enemyPick
    ]

    var battleMap: BattleMap {
        BattleMap.named(mapName, in: mode)
    }

    var takenNames: Set<String> {
        Set(ourBans + enemyBans + ourPicks + enemyPicks)
    }

    var isComplete: Bool {
        nextSlot == nil
    }

    var isEmpty: Bool {
        takenNames.isEmpty
    }

    /// Подсказка, чей сейчас ход.
    var nextSlot: SlotKind? {
        var seen: [SlotKind: Int] = [:]
        for slot in DraftState.order {
            let passed = seen[slot, default: 0]
            let filled = count(for: slot)
            if passed >= filled {
                return slot
            }
            seen[slot] = passed + 1
        }
        return nil
    }

    func count(for slot: SlotKind) -> Int {
        switch slot {
        case .ourBan: return ourBans.count
        case .enemyBan: return enemyBans.count
        case .ourPick: return ourPicks.count
        case .enemyPick: return enemyPicks.count
        }
    }

    func names(for slot: SlotKind) -> [String] {
        switch slot {
        case .ourBan: return ourBans
        case .enemyBan: return enemyBans
        case .ourPick: return ourPicks
        case .enemyPick: return enemyPicks
        }
    }

    var ourTeam: [Brawler] { BrawlerCatalog.brawlers(named: ourPicks) }
    var enemyTeam: [Brawler] { BrawlerCatalog.brawlers(named: enemyPicks) }

    var turnTitle: String {
        guard let slot = nextSlot else { return "Драфт собран" }
        return slot.title
    }
}

// MARK: - Размещение бравлеров

extension DraftState {
    /// Освобождает все слоты от бравлера (он не может встретиться дважды).
    mutating func removeEverywhere(_ name: String) {
        ourBans.removeAll { $0 == name }
        enemyBans.removeAll { $0 == name }
        ourPicks.removeAll { $0 == name }
        enemyPicks.removeAll { $0 == name }
    }

    mutating func place(_ name: String, in slot: SlotKind, at index: Int) {
        removeEverywhere(name)
        switch slot {
        case .ourBan: DraftState.insert(name, into: &ourBans, at: index)
        case .enemyBan: DraftState.insert(name, into: &enemyBans, at: index)
        case .ourPick: DraftState.insert(name, into: &ourPicks, at: index)
        case .enemyPick: DraftState.insert(name, into: &enemyPicks, at: index)
        }
    }

    mutating func clear(_ slot: SlotKind, at index: Int) {
        switch slot {
        case .ourBan: DraftState.safeRemove(&ourBans, at: index)
        case .enemyBan: DraftState.safeRemove(&enemyBans, at: index)
        case .ourPick: DraftState.safeRemove(&ourPicks, at: index)
        case .enemyPick: DraftState.safeRemove(&enemyPicks, at: index)
        }
    }

    private static func insert(_ name: String, into array: inout [String], at index: Int) {
        if index < array.count {
            array[index] = name
        } else {
            array.append(name)
        }
    }

    private static func safeRemove(_ array: inout [String], at index: Int) {
        guard index < array.count else { return }
        array.remove(at: index)
    }
}
