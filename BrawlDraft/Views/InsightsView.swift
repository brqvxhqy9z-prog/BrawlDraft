//
//  InsightsView.swift
//  BrawlDraft
//
//  Что приложение выучило: винрейты по бравлерам и по ролевым парам.
//

import SwiftUI

struct InsightsView: View {
    @Bindable var store: DraftStore
    @State private var showingReset = false

    private var learned: [Brawler] {
        BrawlerCatalog.all
            .filter { store.learning.record(for: $0.name).games > 0 }
            .sorted {
                store.learning.record(for: $0.name).winRate
                > store.learning.record(for: $1.name).winRate
            }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                summaryCard
                if learned.isEmpty {
                    emptyCard
                } else {
                    brawlerCard
                    matchupCard
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(ScreenBackground())
        .navigationTitle("Обучение")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingReset = true
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(Theme.danger.opacity(0.9))
                }
                .accessibilityLabel("Сбросить обучение")
            }
        }
        .confirmationDialog(
            "Сбросить всю накопленную статистику?",
            isPresented: $showingReset,
            titleVisibility: .visible
        ) {
            Button("Сбросить", role: .destructive) {
                store.resetLearning()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Оценки вернутся к базовому тир-листу и данным про-драфтов.")
        }
    }

    private var summaryCard: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Ваш винрейт")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                        .textCase(.uppercase)
                        .kerning(0.7)
                    Text("\(Int((store.learning.overallWinRate * 100).rounded()))%")
                        .font(.system(size: 38, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(store.learning.overallWinRate >= 0.5 ? Theme.positive : Theme.danger)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Драфтов")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                        .textCase(.uppercase)
                        .kerning(0.7)
                    Text("\(store.learning.totalDrafts)")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
            }

            HStack(spacing: 10) {
                statTile(
                    value: "\(learned.count)",
                    label: "бравлеров в модели",
                    tint: Theme.accentSoft
                )
                statTile(
                    value: "\(store.learning.rolePairs.count)",
                    label: "ролевых пар",
                    tint: Theme.warning
                )
            }

            Text("Модель стартует с тир-листа и про-связок и постепенно подстраивается под ваши результаты.")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .card(raised: true)
    }

    private func statTile(value: String, label: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.surfaceRaised.opacity(0.6),
                    in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.accentSoft.opacity(0.7))
            Text("Пока нечему учиться")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Сыграйте драфт и отметьте его результат на экране драфта — здесь появятся ваши винрейты.")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 26)
        .frame(maxWidth: .infinity)
        .card()
    }

    private var brawlerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Бравлеры")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .textCase(.uppercase)
                .kerning(0.8)

            ForEach(learned.prefix(12)) { brawler in
                let record = store.learning.record(for: brawler.name)
                HStack(spacing: 12) {
                    BrawlerAvatar(brawler: brawler, size: 36, showTier: true)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(brawler.name)
                                .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(Int((record.winRate * 100).rounded()))%")
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(record.winRate >= 0.5 ? Theme.positive : Theme.danger)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.surfaceRaised)
                                Capsule()
                                    .fill(record.winRate >= 0.5 ? Theme.positive : Theme.danger)
                                    .frame(width: geo.size.width * record.winRate)
                            }
                        }
                        .frame(height: 4)
                    }
                    Text("\(record.games)")
                        .font(.system(size: 10.5, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.35))
                        .frame(width: 22, alignment: .trailing)
                }
            }
        }
        .card()
    }

    private var matchupCard: some View {
        let top: [MatchupRow] = store.learning.rolePairs
            .filter { $0.value.games >= 2 }
            .sorted { $0.value.winRate > $1.value.winRate }
            .prefix(6)
            .map { MatchupRow(label: matchupLabel($0.key), record: $0.value) }

        return Group {
            if top.isEmpty {
                EmptyView()
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ваши лучшие пары ролей")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                        .textCase(.uppercase)
                        .kerning(0.8)

                    ForEach(top) { row in
                        HStack {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white.opacity(0.3))
                            Text(row.label)
                                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.75))
                            Spacer()
                            Text("\(Int((row.record.winRate * 100).rounded()))%")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Theme.positive)
                            Text("\(row.record.games)")
                                .font(.system(size: 10, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.3))
                        }
                    }
                }
                .card()
            }
        }
    }
}

struct MatchupRow: Identifiable {
    let label: String
    let record: WinRecord

    var id: String { label }
}

private func matchupLabel(_ key: String) -> String {
    let parts = key.split(separator: ">", maxSplits: 1)
    guard parts.count == 2 else { return key }
    return "\(parts[0]) против \(parts[1])"
}
