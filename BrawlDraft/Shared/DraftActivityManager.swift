//
//  DraftActivityManager.swift
//  BrawlDraft
//
//  Запуск и обновление Live Activity с советами драфта.
//  Dynamic Island показывает текущий ход и лучший пик/бан.
//

import Foundation
import ActivityKit
import WidgetKit

final class DraftActivityManager {
    static let shared = DraftActivityManager()
    private init() {}

    private var activity: Activity<DraftActivityAttributes>?

    var isRunning: Bool { activity != nil }

    func start() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard activity == nil else { return }

        // Активность могла остаться от прошлого запуска приложения.
        for stale in Activity<DraftActivityAttributes>.activities {
            Task { await stale.end(nil, dismissalPolicy: .immediate) }
        }

        let attributes = DraftActivityAttributes()
        let content = ActivityContent(
            state: DraftActivityAttributes.ContentState(),
            staleDate: Date().addingTimeInterval(60 * 60)
        )
        activity = try? Activity.request(
            attributes: attributes,
            content: content,
            pushType: nil
        )
        if let id = activity?.id {
            AppGroup.defaults.set(id, forKey: SharedKey.activityID)
        }
    }

    func update(with draft: DraftState, engine: RecommendationEngine) {
        guard let activity else { return }
        let state = DraftActivityManager.makeState(draft: draft, engine: engine)
        let content = ActivityContent(
            state: state,
            staleDate: Date().addingTimeInterval(60 * 30)
        )
        Task { await activity.update(content) }
    }

    func end() {
        guard let activity else { return }
        let content = ActivityContent(
            state: DraftActivityAttributes.ContentState(),
            staleDate: nil
        )
        self.activity = nil
        AppGroup.defaults.removeObject(forKey: SharedKey.activityID)
        Task { await activity.end(content, dismissalPolicy: .immediate) }
    }

    /// Состояние для Live Activity в том виде, в котором его увидят
    /// Dynamic Island, экран блокировки и виджет.
    static func makeState(
        draft: DraftState,
        engine: RecommendationEngine,
        detected: String? = nil
    ) -> DraftActivityAttributes.ContentState {
        let picks = engine.pickSuggestions(for: draft, limit: 3)
        let bans = engine.banSuggestions(for: draft, limit: 2)

        let headline: String
        switch draft.nextSlot {
        case .ourBan:
            headline = bans.first.map { "Бан \($0.name)" } ?? "Выберите бан"
        case .ourPick:
            headline = picks.first.map { "Пик \($0.name)" } ?? "Выберите пик"
        case .enemyPick, .enemyBan:
            headline = picks.first.map { "Готовьте \($0.name)" } ?? "Ждём ход врага"
        case nil:
            headline = "Состав собран"
        }

        return DraftActivityAttributes.ContentState(
            modeTitle: draft.mode.shortTitle,
            mapName: draft.mapName,
            turnLabel: draft.turnTitle,
            ourBans: draft.ourBans,
            enemyBans: draft.enemyBans,
            ourPicks: draft.ourPicks,
            enemyPicks: draft.enemyPicks,
            pickNames: picks.map(\.name),
            pickScores: picks.map(\.score),
            banNames: bans.map(\.name),
            banScores: bans.map(\.score),
            headline: headline,
            detectedName: detected,
            updatedAt: .now
        )
    }

    /// Обновляет активность, если она запущена, и строку для виджета.
    static func publish(draft: DraftState, engine: RecommendationEngine, detected: String? = nil) {
        let state = makeState(draft: draft, engine: engine, detected: detected)
        AppGroup.defaults.set(state.headline, forKey: SharedKey.widgetTitle)
        AppGroup.defaults.set(
            "\(state.modeTitle) · \(state.mapName)",
            forKey: SharedKey.widgetLine
        )
        shared.update(with: draft, engine: engine)
        DraftTimelineReload.reload()
    }
}

enum DraftTimelineReload {
    static func reload() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
