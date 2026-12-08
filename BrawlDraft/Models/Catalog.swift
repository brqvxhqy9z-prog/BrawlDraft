//
//  Catalog.swift
//  BrawlDraft
//
//  Статический каталог: тир-лист, роли бравлеров, режимы и карты.
//  Тир-лист взят из мета-снапшота S/A/B/C/D/F (источник — noff.gg, сезон 2026).
//

import SwiftUI

// MARK: - Тир

enum Tier: String, Codable, CaseIterable, Identifiable {
    case s = "S"
    case a = "A"
    case b = "B"
    case c = "C"
    case d = "D"
    case f = "F"

    var id: String { rawValue }

    /// Нормированная сила бравлера в мете, 0...1.
    var strength: Double {
        switch self {
        case .s: return 1.00
        case .a: return 0.87
        case .b: return 0.71
        case .c: return 0.53
        case .d: return 0.35
        case .f: return 0.18
        }
    }

    var color: Color {
        switch self {
        case .s: return Color(red: 1.00, green: 0.42, blue: 0.45)
        case .a: return Color(red: 1.00, green: 0.66, blue: 0.30)
        case .b: return Color(red: 1.00, green: 0.86, blue: 0.34)
        case .c: return Color(red: 0.58, green: 0.85, blue: 0.45)
        case .d: return Color(red: 0.40, green: 0.78, blue: 0.62)
        case .f: return Color(red: 0.45, green: 0.70, blue: 0.72)
        }
    }
}

// MARK: - Роль

enum Role: String, Codable, CaseIterable, Identifiable {
    case marksman
    case tank
    case assassin
    case thrower
    case support
    case controller
    case damage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .marksman: return "Стрелок"
        case .tank: return "Танк"
        case .assassin: return "Ассасин"
        case .thrower: return "Метатель"
        case .support: return "Поддержка"
        case .controller: return "Контроллер"
        case .damage: return "Урон"
        }
    }

    var glyph: String {
        switch self {
        case .marksman: return "scope"
        case .tank: return "shield.fill"
        case .assassin: return "bolt.fill"
        case .thrower: return "arrow.up.forward.circle.fill"
        case .support: return "heart.fill"
        case .controller: return "circle.hexagongrid.fill"
        case .damage: return "flame.fill"
        }
    }
}

// MARK: - Бравлер

struct Brawler: Identifiable, Hashable, Codable {
    let name: String
    let tier: Tier
    let roles: [Role]

    var id: String { name }

    var monogram: String {
        let tokens = name
            .split(whereSeparator: { $0 == " " || $0 == "-" })
            .filter { $0 != "&" }
        let letters = tokens.prefix(2).compactMap { $0.first }
        return String(letters).uppercased()
    }

    /// Стабильный цвет, одинаковый в приложении, виджете и расширении записи.
    var accent: Color {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in name.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        let hue = Double(hash % 360) / 360.0
        return Color(hue: hue, saturation: 0.52, brightness: 0.98)
    }

    var roleLine: String {
        roles.map(\.title).joined(separator: " · ")
    }
}

// MARK: - Режим

enum GameMode: String, Codable, CaseIterable, Identifiable {
    case gemGrab = "Gem Grab"
    case brawlBall = "Brawl Ball"
    case heist = "Heist"
    case bounty = "Bounty"
    case knockout = "Knockout"
    case hotZone = "Hot Zone"
    case siege = "Siege"
    case duels = "Duels"
    case basketBrawl = "Basket Brawl"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gemGrab: return "Захват кристаллов"
        case .brawlBall: return "Футбол"
        case .heist: return "Ограбление"
        case .bounty: return "Награда"
        case .knockout: return "Нокаут"
        case .hotZone: return "Горячая зона"
        case .siege: return "Осада"
        case .duels: return "Дуэли"
        case .basketBrawl: return "Баскетбол"
        }
    }

    var shortTitle: String {
        switch self {
        case .gemGrab: return "Кристаллы"
        case .brawlBall: return "Футбол"
        case .heist: return "Ограбление"
        case .bounty: return "Награда"
        case .knockout: return "Нокаут"
        case .hotZone: return "Хот-зона"
        case .siege: return "Осада"
        case .duels: return "Дуэли"
        case .basketBrawl: return "Баскет"
        }
    }

    var glyph: String {
        switch self {
        case .gemGrab: return "diamond.fill"
        case .brawlBall: return "soccerball"
        case .heist: return "shield.fill"
        case .bounty: return "star.fill"
        case .knockout: return "bolt.fill"
        case .hotZone: return "flame.fill"
        case .siege: return "hammer.fill"
        case .duels: return "person.2.fill"
        case .basketBrawl: return "basketball.fill"
        }
    }

    /// Насколько роль востребована в режиме.
    func preference(_ role: Role) -> Double {
        weights[role] ?? 0.6
    }

    private var weights: [Role: Double] {
        switch self {
        case .gemGrab:
            return [.controller: 0.95, .damage: 0.90, .support: 0.80, .marksman: 0.75,
                    .tank: 0.70, .thrower: 0.65, .assassin: 0.60]
        case .brawlBall:
            return [.tank: 1.00, .damage: 0.92, .assassin: 0.88, .controller: 0.80,
                    .support: 0.70, .marksman: 0.52, .thrower: 0.50]
        case .heist:
            return [.damage: 1.00, .tank: 0.82, .marksman: 0.74, .assassin: 0.70,
                    .thrower: 0.62, .support: 0.58, .controller: 0.50]
        case .bounty:
            return [.marksman: 1.00, .thrower: 0.90, .damage: 0.72, .support: 0.70,
                    .controller: 0.68, .assassin: 0.60, .tank: 0.40]
        case .knockout:
            return [.marksman: 0.90, .controller: 0.90, .support: 0.80, .thrower: 0.78,
                    .damage: 0.78, .assassin: 0.70, .tank: 0.50]
        case .hotZone:
            return [.controller: 1.00, .tank: 0.92, .damage: 0.90, .support: 0.78,
                    .thrower: 0.68, .marksman: 0.58, .assassin: 0.56]
        case .siege:
            return [.damage: 0.92, .controller: 0.90, .tank: 0.80, .thrower: 0.78,
                    .support: 0.70, .marksman: 0.62, .assassin: 0.58]
        case .duels:
            return [.marksman: 0.85, .assassin: 0.82, .damage: 0.80, .tank: 0.70,
                    .thrower: 0.70, .controller: 0.66, .support: 0.30]
        case .basketBrawl:
            return [.tank: 0.90, .damage: 0.90, .assassin: 0.80, .controller: 0.70,
                    .support: 0.60, .marksman: 0.42, .thrower: 0.40]
        }
    }
}

// MARK: - Карта

struct BattleMap: Identifiable, Hashable, Codable {
    let name: String
    let mode: GameMode
    let openness: Double
    let walls: Double
    let bushes: Double

    var id: String { name }

    static func maps(for mode: GameMode) -> [BattleMap] {
        let list = all.filter { $0.mode == mode }
        if list.isEmpty {
            return [BattleMap(name: mode.rawValue, mode: mode, openness: 0.5, walls: 0.5, bushes: 0.4)]
        }
        return list
    }

    static func named(_ name: String, in mode: GameMode) -> BattleMap {
        all.first { $0.name == name && $0.mode == mode } ?? maps(for: mode)[0]
    }

    static let all: [BattleMap] = [
        // Gem Grab
        BattleMap(name: "Hard Rock Mine", mode: .gemGrab, openness: 0.40, walls: 0.62, bushes: 0.45),
        BattleMap(name: "Undermine", mode: .gemGrab, openness: 0.50, walls: 0.52, bushes: 0.60),
        BattleMap(name: "Double Swoosh", mode: .gemGrab, openness: 0.62, walls: 0.40, bushes: 0.52),
        BattleMap(name: "Crystal Arcade", mode: .gemGrab, openness: 0.32, walls: 0.70, bushes: 0.35),
        // Brawl Ball
        BattleMap(name: "Sneaky Fields", mode: .brawlBall, openness: 0.32, walls: 0.42, bushes: 0.82),
        BattleMap(name: "Super Beach", mode: .brawlBall, openness: 0.70, walls: 0.24, bushes: 0.32),
        BattleMap(name: "Backyard Bowl", mode: .brawlBall, openness: 0.44, walls: 0.52, bushes: 0.50),
        BattleMap(name: "Center Stage", mode: .brawlBall, openness: 0.60, walls: 0.34, bushes: 0.40),
        // Heist
        BattleMap(name: "Safe Zone", mode: .heist, openness: 0.50, walls: 0.52, bushes: 0.42),
        BattleMap(name: "Hot Potato", mode: .heist, openness: 0.52, walls: 0.44, bushes: 0.52),
        BattleMap(name: "Bridge Too Far", mode: .heist, openness: 0.72, walls: 0.30, bushes: 0.30),
        BattleMap(name: "Pit Stop", mode: .heist, openness: 0.40, walls: 0.60, bushes: 0.45),
        // Bounty
        BattleMap(name: "Dry Season", mode: .bounty, openness: 0.82, walls: 0.32, bushes: 0.22),
        BattleMap(name: "Snake Prairie", mode: .bounty, openness: 0.30, walls: 0.22, bushes: 0.90),
        BattleMap(name: "Shooting Star", mode: .bounty, openness: 0.92, walls: 0.20, bushes: 0.12),
        BattleMap(name: "Layer Cake", mode: .bounty, openness: 0.50, walls: 0.50, bushes: 0.42),
        // Knockout
        BattleMap(name: "Belle's Rock", mode: .knockout, openness: 0.50, walls: 0.60, bushes: 0.42),
        BattleMap(name: "Goldarm Gulch", mode: .knockout, openness: 0.52, walls: 0.48, bushes: 0.62),
        BattleMap(name: "Flaring Phoenix", mode: .knockout, openness: 0.70, walls: 0.32, bushes: 0.30),
        BattleMap(name: "New Perspective", mode: .knockout, openness: 0.58, walls: 0.50, bushes: 0.40),
        // Hot Zone
        BattleMap(name: "Ring of Fire", mode: .hotZone, openness: 0.62, walls: 0.42, bushes: 0.40),
        BattleMap(name: "Dueling Beetles", mode: .hotZone, openness: 0.48, walls: 0.52, bushes: 0.50),
        BattleMap(name: "Parallel Plays", mode: .hotZone, openness: 0.70, walls: 0.38, bushes: 0.30),
        BattleMap(name: "Open Business", mode: .hotZone, openness: 0.66, walls: 0.44, bushes: 0.34),
        // Siege
        BattleMap(name: "Bot Drop", mode: .siege, openness: 0.48, walls: 0.56, bushes: 0.46),
        BattleMap(name: "Nuts & Bolts", mode: .siege, openness: 0.54, walls: 0.52, bushes: 0.40),
        BattleMap(name: "Some Assembly Required", mode: .siege, openness: 0.44, walls: 0.60, bushes: 0.44),
        // Duels
        BattleMap(name: "Wicked Wasteland", mode: .duels, openness: 0.56, walls: 0.48, bushes: 0.44),
        BattleMap(name: "Sizzling Chamber", mode: .duels, openness: 0.44, walls: 0.62, bushes: 0.36),
        // Basket Brawl
        BattleMap(name: "Pocket Pass", mode: .basketBrawl, openness: 0.52, walls: 0.48, bushes: 0.42),
        BattleMap(name: "Slam Dunk", mode: .basketBrawl, openness: 0.46, walls: 0.54, bushes: 0.46)
    ]
}

// MARK: - Каталог

enum BrawlerCatalog {
    static let all: [Brawler] = [
        // S
        Brawler(name: "Mandy", tier: .s, roles: [.marksman]),
        Brawler(name: "Mortis", tier: .s, roles: [.assassin]),
        Brawler(name: "Thunder", tier: .s, roles: [.tank, .damage]),
        Brawler(name: "Lou", tier: .s, roles: [.controller]),
        Brawler(name: "Chester", tier: .s, roles: [.damage]),
        Brawler(name: "Colt", tier: .s, roles: [.marksman]),
        // A
        Brawler(name: "Brock", tier: .a, roles: [.marksman]),
        Brawler(name: "Melodie", tier: .a, roles: [.assassin]),
        Brawler(name: "Surge", tier: .a, roles: [.assassin]),
        Brawler(name: "Rico", tier: .a, roles: [.damage]),
        Brawler(name: "Emz", tier: .a, roles: [.controller]),
        Brawler(name: "Edgar", tier: .a, roles: [.assassin]),
        Brawler(name: "Vince", tier: .a, roles: [.support]),
        Brawler(name: "Max", tier: .a, roles: [.support]),
        Brawler(name: "Colette", tier: .a, roles: [.damage]),
        Brawler(name: "Griff", tier: .a, roles: [.damage]),
        Brawler(name: "Janet", tier: .a, roles: [.marksman]),
        Brawler(name: "Fang", tier: .a, roles: [.assassin]),
        Brawler(name: "Piper", tier: .a, roles: [.marksman]),
        Brawler(name: "Gale", tier: .a, roles: [.controller]),
        Brawler(name: "Bibi", tier: .a, roles: [.tank]),
        Brawler(name: "Stu", tier: .a, roles: [.assassin]),
        Brawler(name: "Byron", tier: .a, roles: [.marksman]),
        Brawler(name: "Amber", tier: .a, roles: [.damage]),
        Brawler(name: "Spike", tier: .a, roles: [.marksman]),
        Brawler(name: "Pierce", tier: .a, roles: [.damage]),
        Brawler(name: "Bea", tier: .a, roles: [.marksman]),
        Brawler(name: "Mr. P", tier: .a, roles: [.controller]),
        Brawler(name: "Mina", tier: .a, roles: [.assassin]),
        Brawler(name: "Belle", tier: .a, roles: [.marksman]),
        Brawler(name: "Maisie", tier: .a, roles: [.damage]),
        Brawler(name: "Gray", tier: .a, roles: [.support]),
        Brawler(name: "Chuck", tier: .a, roles: [.tank]),
        // B
        Brawler(name: "Moe", tier: .b, roles: [.assassin]),
        Brawler(name: "Ash", tier: .b, roles: [.tank]),
        Brawler(name: "Otis", tier: .b, roles: [.controller]),
        Brawler(name: "Kaze", tier: .b, roles: [.assassin]),
        Brawler(name: "Gus", tier: .b, roles: [.support]),
        Brawler(name: "Starr Nova", tier: .b, roles: [.marksman]),
        Brawler(name: "Clancy", tier: .b, roles: [.damage]),
        Brawler(name: "Eve", tier: .b, roles: [.controller]),
        Brawler(name: "Charlie", tier: .b, roles: [.controller]),
        Brawler(name: "El Primo", tier: .b, roles: [.tank]),
        Brawler(name: "Lumi", tier: .b, roles: [.damage]),
        Brawler(name: "Jessie", tier: .b, roles: [.controller]),
        Brawler(name: "Penny", tier: .b, roles: [.controller]),
        Brawler(name: "Berry", tier: .b, roles: [.support]),
        Brawler(name: "Tick", tier: .b, roles: [.thrower]),
        Brawler(name: "Shelly", tier: .b, roles: [.damage]),
        Brawler(name: "Darryl", tier: .b, roles: [.tank]),
        Brawler(name: "Bonnie", tier: .b, roles: [.marksman]),
        Brawler(name: "Angelo", tier: .b, roles: [.marksman]),
        Brawler(name: "Bo", tier: .b, roles: [.controller]),
        Brawler(name: "Ruffs", tier: .b, roles: [.support]),
        Brawler(name: "8-Bit", tier: .b, roles: [.damage]),
        Brawler(name: "Jae-yong", tier: .b, roles: [.marksman]),
        Brawler(name: "Bolt", tier: .b, roles: [.marksman]),
        Brawler(name: "Alli", tier: .b, roles: [.tank]),
        Brawler(name: "Trunk", tier: .b, roles: [.tank]),
        Brawler(name: "Ollie", tier: .b, roles: [.tank]),
        Brawler(name: "Sandy", tier: .b, roles: [.support]),
        Brawler(name: "Leon", tier: .b, roles: [.assassin]),
        Brawler(name: "Poco", tier: .b, roles: [.support]),
        Brawler(name: "Barley", tier: .b, roles: [.thrower]),
        Brawler(name: "Meeple", tier: .b, roles: [.marksman]),
        Brawler(name: "Najia", tier: .b, roles: [.marksman]),
        Brawler(name: "Pearl", tier: .b, roles: [.damage]),
        Brawler(name: "Larry & Lawrie", tier: .b, roles: [.marksman]),
        Brawler(name: "R-T", tier: .b, roles: [.marksman]),
        Brawler(name: "Hank", tier: .b, roles: [.tank]),
        Brawler(name: "Mico", tier: .b, roles: [.assassin]),
        // C
        Brawler(name: "Squeak", tier: .c, roles: [.thrower]),
        Brawler(name: "Sprout", tier: .c, roles: [.thrower]),
        Brawler(name: "Kenji", tier: .c, roles: [.assassin]),
        Brawler(name: "Kit", tier: .c, roles: [.support]),
        Brawler(name: "Nita", tier: .c, roles: [.controller]),
        Brawler(name: "Willow", tier: .c, roles: [.controller]),
        Brawler(name: "Damian", tier: .c, roles: [.tank]),
        Brawler(name: "Gene", tier: .c, roles: [.support]),
        Brawler(name: "Sirius", tier: .c, roles: [.support]),
        Brawler(name: "Draco", tier: .c, roles: [.marksman]),
        Brawler(name: "Sam", tier: .c, roles: [.tank]),
        Brawler(name: "Ziggy", tier: .c, roles: [.support]),
        Brawler(name: "Nani", tier: .c, roles: [.marksman]),
        Brawler(name: "Pam", tier: .c, roles: [.support]),
        Brawler(name: "Carl", tier: .c, roles: [.damage]),
        Brawler(name: "Cosmo", tier: .c, roles: [.marksman]),
        Brawler(name: "Bull", tier: .c, roles: [.tank]),
        Brawler(name: "Juju", tier: .c, roles: [.controller]),
        Brawler(name: "Nori", tier: .c, roles: [.assassin]),
        Brawler(name: "Finx", tier: .c, roles: [.controller]),
        // D
        Brawler(name: "Buzz", tier: .d, roles: [.assassin]),
        Brawler(name: "Gigi", tier: .d, roles: [.marksman]),
        Brawler(name: "Rosa", tier: .d, roles: [.tank]),
        Brawler(name: "Buster", tier: .d, roles: [.tank]),
        Brawler(name: "Tara", tier: .d, roles: [.controller]),
        Brawler(name: "Dynamik", tier: .d, roles: [.damage]),
        Brawler(name: "Meg", tier: .d, roles: [.damage]),
        Brawler(name: "Cordelius", tier: .d, roles: [.assassin]),
        Brawler(name: "Lily", tier: .d, roles: [.assassin]),
        // F
        Brawler(name: "Doug", tier: .f, roles: [.support]),
        Brawler(name: "Lola", tier: .f, roles: [.damage]),
        Brawler(name: "Jacky", tier: .f, roles: [.tank]),
        Brawler(name: "Frank", tier: .f, roles: [.tank]),
        Brawler(name: "Grom", tier: .f, roles: [.thrower]),
        Brawler(name: "Glowy", tier: .f, roles: [.support]),
        Brawler(name: "Crow", tier: .f, roles: [.assassin]),
        Brawler(name: "Shade", tier: .f, roles: [.assassin]),
        Brawler(name: "Wendy", tier: .f, roles: [.support])
    ]

    private static let index: [String: Brawler] = Dictionary(
        uniqueKeysWithValues: all.map { ($0.name.lowercased(), $0) }
    )

    static func named(_ name: String) -> Brawler? {
        index[name.lowercased()]
    }

    static func brawlers(named names: [String]) -> [Brawler] {
        names.compactMap { named($0) }
    }
}
