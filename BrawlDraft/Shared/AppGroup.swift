//
//  AppGroup.swift
//  BrawlDraft
//
//  Общий контейнер приложения, виджета и расширения записи экрана.
//

import Foundation

enum AppGroup {
    /// Идентификатор группы, совпадающий с entitlements всех целей.
    static let identifier = "group.com.organizationName.BrawlDraft.shared"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }

    /// true, когда сборка подписана с правом на группу. Без него каждая цель
    /// пишет в свой контейнер, и данные между приложением и расширениями не общие.
    static var isShared: Bool {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: identifier
        ) != nil
    }
}

/// Ключи, общие для приложения, Live Activity и расширения записи экрана.
enum SharedKey {
    static let draftState = "brawldraft.draft.state.v1"
    static let activityState = "brawldraft.activity.state.v1"
    static let activityID = "brawldraft.activity.id"
    static let detectedPicks = "brawldraft.capture.detected.picks"
    static let detectedAt = "brawldraft.capture.detected.at"
    static let captureRunning = "brawldraft.capture.running"
    static let widgetLine = "brawldraft.widget.line"
    static let widgetTitle = "brawldraft.widget.title"
}

/// Результат распознавания с экрана игры.
struct CaptureReading: Codable, Hashable {
    var picks: [String] = []
    var updatedAt: Date = .distantPast
}

enum CaptureStore {
    static func load() -> CaptureReading {
        let defaults = AppGroup.defaults
        let names = defaults.stringArray(forKey: SharedKey.detectedPicks) ?? []
        let stamp = defaults.object(forKey: SharedKey.detectedAt) as? Date ?? .distantPast
        return CaptureReading(picks: names, updatedAt: stamp)
    }

    static func save(_ reading: CaptureReading) {
        let defaults = AppGroup.defaults
        defaults.set(reading.picks, forKey: SharedKey.detectedPicks)
        defaults.set(reading.updatedAt, forKey: SharedKey.detectedAt)
    }

    static func markRunning(_ running: Bool) {
        AppGroup.defaults.set(running, forKey: SharedKey.captureRunning)
    }

    static var isRunning: Bool {
        AppGroup.defaults.bool(forKey: SharedKey.captureRunning)
    }
}
