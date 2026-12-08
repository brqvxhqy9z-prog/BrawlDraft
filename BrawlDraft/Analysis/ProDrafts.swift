//
//  ProDrafts.swift
//  BrawlDraft
//
//  Связки из соревновательных драфтов (про-сцена, сезон 2026).
//  Движок поощряет бравлера, который завершает проверенный состав.
//

import Foundation

struct ProComp: Hashable {
    let mode: GameMode
    let label: String
    let members: [String]
}

enum ProDraftLibrary {
    static let comps: [ProComp] = [
        // Gem Grab
        ProComp(mode: .gemGrab, label: "контроль центра", members: ["Lou", "Colt", "Poco"]),
        ProComp(mode: .gemGrab, label: "агрессивный центр", members: ["Mortis", "Chester", "Byron"]),
        ProComp(mode: .gemGrab, label: "долгий обмен", members: ["Mandy", "Emz", "Pam"]),
        ProComp(mode: .gemGrab, label: "зачистка кустов", members: ["Chester", "Lou", "Gus"]),
        // Brawl Ball
        ProComp(mode: .brawlBall, label: "продавливание", members: ["Bibi", "Melodie", "Max"]),
        ProComp(mode: .brawlBall, label: "скорость и гол", members: ["Mortis", "Max", "Colt"]),
        ProComp(mode: .brawlBall, label: "стены и удержание", members: ["Chuck", "Emz", "Vince"]),
        ProComp(mode: .brawlBall, label: "тотальный прессинг", members: ["Edgar", "Bull", "Poco"]),
        // Heist
        ProComp(mode: .heist, label: "снос сейфа", members: ["Colt", "Griff", "Colette"]),
        ProComp(mode: .heist, label: "прорыв через центр", members: ["Bull", "Melodie", "Max"]),
        ProComp(mode: .heist, label: "сдерживание давления", members: ["Rico", "Emz", "Pam"]),
        // Bounty
        ProComp(mode: .bounty, label: "дальний размен", members: ["Piper", "Brock", "Byron"]),
        ProComp(mode: .bounty, label: "навес и контроль", members: ["Tick", "Belle", "Gus"]),
        ProComp(mode: .bounty, label: "звёздный прессинг", members: ["Mandy", "Colt", "Stu"]),
        // Knockout
        ProComp(mode: .knockout, label: "позиционный размен", members: ["Belle", "Piper", "Lou"]),
        ProComp(mode: .knockout, label: "закрытые коридоры", members: ["Emz", "Tick", "Gale"]),
        ProComp(mode: .knockout, label: "быстрый пик", members: ["Mortis", "Surge", "Byron"]),
        // Hot Zone
        ProComp(mode: .hotZone, label: "удержание зоны", members: ["Lou", "Emz", "Pam"]),
        ProComp(mode: .hotZone, label: "стена щитов", members: ["Chuck", "Bibi", "Poco"]),
        ProComp(mode: .hotZone, label: "контроль подхода", members: ["Griff", "Sandy", "Chester"]),
        // Siege
        ProComp(mode: .siege, label: "защита болта", members: ["Colt", "Lou", "Emz"]),
        ProComp(mode: .siege, label: "контр-пуш", members: ["Griff", "Penny", "Pam"]),
        // Duels
        ProComp(mode: .duels, label: "дуэльный размен", members: ["Piper", "Mortis", "Surge"]),
        // Basket Brawl
        ProComp(mode: .basketBrawl, label: "силовая игра", members: ["Bull", "Bibi", "Colt"])
    ]

    /// Возвращает название связки, которую бравлер завершает вместе с уже взятыми пиками.
    static func completedComp(with name: String, ownPicks: [String], mode: GameMode) -> String? {
        let owned = Set(ownPicks + [name])
        for comp in comps where comp.mode == mode {
            let members = Set(comp.members)
            guard members.contains(name) else { continue }
            if members.isSubset(of: owned) {
                return comp.label
            }
        }
        return nil
    }

    /// Возвращает название связки, к которой бравлер подходит (2 из 3 уже взяты).
    static func partialComp(with name: String, ownPicks: [String], mode: GameMode) -> String? {
        let owned = Set(ownPicks + [name])
        for comp in comps where comp.mode == mode {
            let members = Set(comp.members)
            guard members.contains(name) else { continue }
            let matched = members.intersection(owned)
            if matched.count >= 2 {
                return comp.label
            }
        }
        return nil
    }
}
