//
//  BrawlDraftTests.swift
//  BrawlDraftTests
//

import Testing
@testable import BrawlDraft
import Foundation

struct DraftOrderTests {

    @Test func nextSlotFollowsRankedOrder() {
        var draft = DraftState(mode: .gemGrab)
        #expect(draft.nextSlot == .ourBan)

        draft.place("Mandy", in: .ourBan, at: 0)
        #expect(draft.nextSlot == .enemyBan)

        draft.place("Mortis", in: .enemyBan, at: 0)
        #expect(draft.nextSlot == .ourBan)

        draft.place("Chester", in: .ourBan, at: 1)
        draft.place("Colt", in: .enemyBan, at: 1)
        #expect(draft.nextSlot == .ourPick)
    }

    @Test func placingBrawlerRemovesItFromEverySlot() {
        var draft = DraftState()
        draft.place("Lou", in: .ourPick, at: 0)
        #expect(draft.ourPicks == ["Lou"])

        draft.place("Lou", in: .enemyBan, at: 0)
        #expect(draft.ourPicks.isEmpty)
        #expect(draft.enemyBans == ["Lou"])
    }

    @Test func clearEmptiesSlot() {
        var draft = DraftState()
        draft.place("Lou", in: .ourPick, at: 0)
        draft.clear(.ourPick, at: 0)
        #expect(draft.ourPicks.isEmpty)
    }

    @Test func completedDraftHasNoNextSlot() {
        var draft = DraftState()
        let names = ["Lou", "Colt", "Poco", "Mandy", "Mortis", "Chester",
                     "Griff", "Emz", "Pam", "Bull", "Bibi", "Max"]
        var index = 0
        while let slot = draft.nextSlot {
            draft.place(names[index], in: slot, at: draft.count(for: slot))
            index += 1
        }
        #expect(draft.isComplete)
        #expect(draft.ourPicks.count == 3)
        #expect(draft.enemyPicks.count == 3)
    }
}

struct CatalogTests {

    @Test func catalogHasNoDuplicateNames() {
        let names = BrawlerCatalog.all.map { $0.name.lowercased() }
        #expect(names.count == Set(names).count)
    }

    @Test func everyBrawlerHasARoleAndMonogram() {
        for brawler in BrawlerCatalog.all {
            #expect(!brawler.roles.isEmpty)
            #expect(!brawler.monogram.isEmpty)
        }
    }

    @Test func everyModeHasMaps() {
        for mode in GameMode.allCases {
            #expect(!BattleMap.maps(for: mode).isEmpty)
        }
    }

    @Test func lookupIsCaseInsensitive() {
        #expect(BrawlerCatalog.named("lou")?.name == "Lou")
        #expect(BrawlerCatalog.named("LARRY & LAWRIE")?.name == "Larry & Lawrie")
        #expect(BrawlerCatalog.named("nobody") == nil)
    }
}

struct RecommendationTests {

    @Test func suggestionsExcludeTakenBrawlers() {
        var draft = DraftState(mode: .gemGrab)
        let topTiers = BrawlerCatalog.all.filter { $0.tier == .s }.map(\.name)
        draft.ourBans = Array(topTiers.prefix(2))
        draft.enemyBans = Array(topTiers.dropFirst().prefix(2))

        let engine = RecommendationEngine()
        for recommendation in engine.pickSuggestions(for: draft, limit: 10) {
            #expect(!draft.takenNames.contains(recommendation.name))
        }
    }

    @Test func scoresStayInRange() {
        let engine = RecommendationEngine()
        let draft = DraftState(mode: .brawlBall)
        for brawler in BrawlerCatalog.all.prefix(30) {
            let score = engine.score(of: brawler.name, in: draft)
            #expect(score >= 0 && score <= 100)
        }
    }

    @Test func suggestionsAreSortedByScore() {
        let engine = RecommendationEngine()
        let picks = engine.pickSuggestions(for: DraftState(mode: .hotZone), limit: 8)
        let scores = picks.map(\.score)
        #expect(scores == scores.sorted(by: >))
    }

    @Test func openMapFavoursMarksmenOverTanks() {
        let engine = RecommendationEngine()
        let open = DraftState(mode: .bounty, mapName: "Shooting Star")
        let closed = DraftState(mode: .bounty, mapName: "Snake Prairie")

        #expect(engine.score(of: "Piper", in: open) > engine.score(of: "Piper", in: closed))
        #expect(engine.score(of: "Bull", in: closed) > engine.score(of: "Bull", in: open))
    }

    @Test func enemyCountersInfluencePickScore() {
        let engine = RecommendationEngine()
        var draft = DraftState(mode: .gemGrab)
        draft.enemyPicks = ["Mortis"]
        let againstMortis = engine.score(of: "Piper", in: draft)

        let clean = DraftState(mode: .gemGrab)
        let neutral = engine.score(of: "Piper", in: clean)

        #expect(againstMortis > neutral)
    }

    @Test func bansNeverSuggestTakenBrawlers() {
        var draft = DraftState(mode: .heist)
        draft.ourPicks = ["Colt", "Bull", "Griff"]
        let engine = RecommendationEngine()
        for suggestion in engine.banSuggestions(for: draft, limit: 6) {
            #expect(!draft.takenNames.contains(suggestion.name))
        }
    }

    @Test func everyRecommendationExplainsItself() {
        let engine = RecommendationEngine()
        for suggestion in engine.pickSuggestions(for: DraftState(), limit: 5) {
            #expect(!suggestion.reasons.isEmpty)
        }
    }
}

struct LearningTests {

    @Test func absorbingWinsRaisesBrawlerAdjustment() {
        var learning = DraftLearning()
        var draft = DraftState()
        draft.ourPicks = ["Lou", "Colt", "Poco"]

        for _ in 0..<12 { learning.absorb(draft: draft, won: true) }

        #expect(learning.record(for: "Lou").games == 12)
        #expect(learning.record(for: "Lou").wins == 12)
        #expect(learning.adjustment(for: "Lou") > 0.5)
        #expect(learning.totalWins == 12)
    }

    @Test func absorbingIsIgnoredWithoutPicks() {
        var learning = DraftLearning()
        learning.absorb(draft: DraftState(), won: true)
        #expect(learning.totalDrafts == 0)
    }

    @Test func smallSamplesStayNearNeutral() {
        var learning = DraftLearning()
        var draft = DraftState()
        draft.ourPicks = ["Mandy"]
        learning.absorb(draft: draft, won: true)
        #expect(abs(learning.adjustment(for: "Mandy")) < 0.2)
    }

    @Test func resetClearsEverything() {
        var learning = DraftLearning()
        var draft = DraftState()
        draft.ourPicks = ["Lou"]
        learning.absorb(draft: draft, won: true)
        learning.reset()
        #expect(learning.totalDrafts == 0)
        #expect(learning.brawlers.isEmpty)
        #expect(learning.rolePairs.isEmpty)
    }
}

struct ProDraftTests {

    @Test func completedCompIsDetected() {
        let comp = ProDraftLibrary.completedComp(
            with: "Poco",
            ownPicks: ["Lou", "Colt"],
            mode: .gemGrab
        )
        #expect(comp != nil)
    }

    @Test func partialCompNeedsTwoMembers() {
        let comp = ProDraftLibrary.partialComp(
            with: "Colt",
            ownPicks: ["Lou"],
            mode: .gemGrab
        )
        #expect(comp != nil)
    }

    @Test func wrongModeDoesNotMatch() {
        let comp = ProDraftLibrary.completedComp(
            with: "Poco",
            ownPicks: ["Lou", "Colt"],
            mode: .heist
        )
        #expect(comp == nil)
    }
}
