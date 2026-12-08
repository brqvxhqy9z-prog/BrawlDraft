//
//  DraftActivityAttributes.swift
//  BrawlDraft
//
//  Содержимое Live Activity в Dynamic Island и на экране блокировки.
//  Копия этой структуры живёт в DraftWidget и ScreenCapture — она должна
//  совпадать поле в поле, иначе система не отрисует активность.
//

import Foundation
import ActivityKit

struct DraftActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var modeTitle: String = ""
        var mapName: String = ""
        var turnLabel: String = ""
        var ourBans: [String] = []
        var enemyBans: [String] = []
        var ourPicks: [String] = []
        var enemyPicks: [String] = []
        var pickNames: [String] = []
        var pickScores: [Int] = []
        var banNames: [String] = []
        var banScores: [Int] = []
        var headline: String = ""
        var detectedName: String?
        var updatedAt: Date = .now

        var topPick: String? { pickNames.first }
        var topPickScore: Int { pickScores.first ?? 0 }
        var topBan: String? { banNames.first }
        var topBanScore: Int { banScores.first ?? 0 }
    }
}
