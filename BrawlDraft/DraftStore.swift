//
//  DraftStore.swift
//  BrawlDraft
//
//  Единое состояние приложения: драфт, обучение, Live Activity и распознавание с экрана.
//

import Foundation
import Observation
import SwiftUI

@Observable
final class DraftStore {
    // MARK: Состояние

    var draft: DraftState
    var learning: DraftLearning

    var selectedSlot: SlotKind = .ourBan
    var activityRunning: Bool = false
    var captureRunning: Bool = false
    var detectedPicks: [String] = []
    var lastOutcome: Bool?

    // MARK: Инициализация

    init() {
        draft = DraftStore.loadDraft()
        learning = LearningStore.load()
        captureRunning = CaptureStore.isRunning
        detectedPicks = CaptureStore.load().picks
        selectedSlot = draft.nextSlot ?? .ourPick
        activityRunning = DraftActivityManager.shared.isRunning
        publishCatalogNames()
    }

    /// Расширение записи экрана не имеет доступа к каталогу приложения,
    /// поэтому список имён передаётся через общий контейнер.
    private func publishCatalogNames() {
        AppGroup.defaults.set(
            BrawlerCatalog.all.map(\.name),
            forKey: "brawldraft.catalog.names"
        )
    }

    // MARK: Движок

    var engine: RecommendationEngine {
        RecommendationEngine(learning: learning)
    }

    var pickSuggestions: [Recommendation] {
        engine.pickSuggestions(for: draft, limit: 5)
    }

    var banSuggestions: [Recommendation] {
        engine.banSuggestions(for: draft, limit: 5)
    }

    /// Главный совет для Dynamic Island и верхней карточки.
    var headline: String {
        switch draft.nextSlot {
        case .ourBan: return banSuggestions.first.map { "Баним \($0.name)" } ?? "Выберите бан"
        case .ourPick: return pickSuggestions.first.map { "Берите \($0.name)" } ?? "Выберите пик"
        case .enemyBan, .enemyPick: return pickSuggestions.first.map { "Готовьте \($0.name)" } ?? "Ждём врага"
        case nil: return "Драфт собран"
        }
    }

    var nextSlot: SlotKind? { draft.nextSlot }

    // MARK: Действия с драфтом

    func setMode(_ mode: GameMode) {
        guard mode != draft.mode else { return }
        draft.mode = mode
        draft.mapName = BattleMap.maps(for: mode)[0].name
        persistDraft()
        syncActivity()
    }

    func setMap(_ name: String) {
        draft.mapName = name
        persistDraft()
        syncActivity()
    }

    func place(_ name: String, in slot: SlotKind? = nil) {
        let target = slot ?? draft.nextSlot ?? selectedSlot
        let index = draft.count(for: target)
        draft.place(name, in: target, at: index)
        selectedSlot = draft.nextSlot ?? target
        detectedPicks.removeAll { $0 == name }
        persistDraft()
        syncActivity()
    }

    func clear(_ slot: SlotKind, at index: Int) {
        draft.clear(slot, at: index)
        selectedSlot = draft.nextSlot ?? slot
        persistDraft()
        syncActivity()
    }

    func resetDraft() {
        draft = DraftState(mode: draft.mode, mapName: draft.mapName)
        selectedSlot = .ourBan
        detectedPicks = []
        CaptureStore.save(CaptureReading(picks: [], updatedAt: .now))
        persistDraft()
        syncActivity()
    }

    func randomFullDemo() {
        var state = DraftState(mode: draft.mode, mapName: draft.mapName)
        var pool = BrawlerCatalog.all.map(\.name).shuffled()
        func take() -> String { pool.removeLast() }
        state.enemyBans = [take(), take()]
        state.ourBans = [take(), take()]
        state.ourPicks = [take(), take(), take()]
        state.enemyPicks = [take(), take(), take()]
        draft = state
        selectedSlot = draft.nextSlot ?? .ourPick
        lastOutcome = nil
        persistDraft()
        syncActivity()
    }

    // MARK: Обучение

    func recordOutcome(won: Bool) {
        learning.absorb(draft: draft, won: won)
        LearningStore.save(learning)
        lastOutcome = won
        syncActivity()
    }

    func resetLearning() {
        learning.reset()
        LearningStore.save(learning)
        lastOutcome = nil
    }

    /// Применяет пики, распознанные расширением записи экрана.
    func applyDetectedPicks() {
        let reading = CaptureStore.load()
        if !reading.picks.isEmpty {
            detectedPicks = reading.picks
        }
        CaptureStore.save(CaptureReading(picks: [], updatedAt: .now))
        applyDetected()
    }

    /// Раскладывает распознанные имена по свободным слотам драфта.
    func applyDetected() {
        let names = detectedPicks
        detectedPicks = []
        for name in names where !draft.takenNames.contains(name) {
            guard let slot = draft.nextSlot else { break }
            draft.place(name, in: slot, at: draft.count(for: slot))
        }
        persistDraft()
        syncActivity()
    }

    func refreshCaptureStatus() {
        captureRunning = CaptureStore.isRunning
        let reading = CaptureStore.load()
        if reading.picks != detectedPicks {
            detectedPicks = reading.picks
        }
    }

    // MARK: Live Activity

    func startActivity() {
        DraftActivityManager.shared.start()
        activityRunning = DraftActivityManager.shared.isRunning
        syncActivity()
    }

    func stopActivity() {
        DraftActivityManager.shared.end()
        activityRunning = false
    }

    func syncActivity() {
        DraftActivityManager.publish(draft: draft, engine: engine)
    }

    // MARK: Сохранение

    private func persistDraft() {
        guard let data = try? JSONEncoder().encode(draft) else { return }
        AppGroup.defaults.set(data, forKey: SharedKey.draftState)
        DraftTimelineReload.reload()
    }

    private static func loadDraft() -> DraftState {
        guard let data = AppGroup.defaults.data(forKey: SharedKey.draftState),
              let decoded = try? JSONDecoder().decode(DraftState.self, from: data) else {
            return DraftState()
        }
        return decoded
    }
}
