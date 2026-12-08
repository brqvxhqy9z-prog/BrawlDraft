//
//  DraftBoardView.swift
//  BrawlDraft
//
//  Главный экран: настройка матча, доска драфта и живые советы.
//

import SwiftUI

struct DraftBoardView: View {
    @Bindable var store: DraftStore
    @State private var pickerSlot: SlotKind?
    @State private var showingMapPicker = false
    @State private var adviceMode: AdviceMode = .pick

    enum AdviceMode: String, CaseIterable, Identifiable {
        case pick, ban
        var id: String { rawValue }
        var title: String { self == .pick ? "Пик" : "Бан" }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                matchSetup
                turnBanner
                draftBoard
                advicePanel
                footerActions
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .background(ScreenBackground())
        .navigationTitle("Драфт")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if store.activityRunning {
                        store.stopActivity()
                    } else {
                        store.startActivity()
                    }
                } label: {
                    Image(systemName: store.activityRunning ? "bolt.horizontal.circle.fill" : "bolt.horizontal.circle")
                        .foregroundStyle(store.activityRunning ? Theme.positive : Theme.accentSoft)
                }
                .accessibilityLabel(store.activityRunning ? "Остановить Live Activity" : "Включить Live Activity")
            }
        }
        .sheet(item: $pickerSlot) { slot in
            BrawlerPicker(
                slot: slot,
                store: store,
                onPick: { name in
                    store.place(name, in: slot)
                    pickerSlot = nil
                }
            )
        }
        .sheet(isPresented: $showingMapPicker) {
            MapPickerSheet(store: store)
        }
        .task {
            store.syncActivity()
        }
    }

    // MARK: Настройка матча

    private var matchSetup: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Матч")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .textCase(.uppercase)
                    .kerning(0.8)
                Spacer()
                Button {
                    showingMapPicker = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "map.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text(store.draft.mapName)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(Theme.accentSoft)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.accentSoft.opacity(0.13), in: Capsule())
                }
            }

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(GameMode.allCases) { mode in
                        Button {
                            withAnimation(.snappy(duration: 0.25)) {
                                store.setMode(mode)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: mode.glyph)
                                    .font(.system(size: 11, weight: .bold))
                                Text(mode.shortTitle)
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(store.draft.mode == mode ? .white : .white.opacity(0.6))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(
                                    store.draft.mode == mode
                                    ? AnyShapeStyle(LinearGradient(
                                        colors: [Theme.accent, Theme.accent.opacity(0.65)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing))
                                    : AnyShapeStyle(Theme.surfaceRaised)
                                )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .card()
    }

    // MARK: Подсказка хода

    private var turnBanner: some View {
        let top = adviceMode == .pick ? store.pickSuggestions.first : store.banSuggestions.first
        let accent = store.draft.nextSlot?.isOurs == true ? Theme.positive : Theme.warning

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(accent)
                    .frame(width: 7, height: 7)
                    .shadow(color: accent, radius: 6)
                Text(store.draft.turnTitle)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .textCase(.uppercase)
                    .kerning(0.7)
                    .foregroundStyle(accent)
                Spacer()
                Text("\(store.draft.ourPicks.count + store.draft.enemyPicks.count)/6")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.45))
            }

            if let top {
                HStack(spacing: 14) {
                    BrawlerAvatar(brawler: top.brawler, name: top.name, size: 56, showTier: true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(top.brawler?.name ?? top.name)
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text(top.reasons.first ?? "")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 0) {
                        Text("\(top.score)")
                            .scoreFont(size: 26)
                            .foregroundStyle(Theme.positive)
                        Text("оценка")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                }
            } else {
                Text(store.draft.isComplete ? "Все слоты заполнены — оцените драфт ниже."
                                            : "Бравлеры в пуле закончились.")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .card(raised: true)
    }

    // MARK: Доска

    private var draftBoard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                boardColumn(title: "Ваши баны", slot: .ourBan, tint: Theme.positive)
                boardColumn(title: "Баны врага", slot: .enemyBan, tint: Theme.danger)
            }
            HStack(spacing: 10) {
                boardColumn(title: "Ваш состав", slot: .ourPick, tint: Theme.positive)
                boardColumn(title: "Состав врага", slot: .enemyPick, tint: Theme.danger)
            }
        }
        .card(padding: 12)
    }

    private func boardColumn(title: String, slot: SlotKind, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(tint.opacity(0.9))
                Spacer()
            }
            HStack(spacing: 6) {
                ForEach(0..<slot.capacity, id: \.self) { index in
                    let names = store.draft.names(for: slot)
                    if index < names.count {
                        let name = names[index]
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                store.clear(slot, at: index)
                            }
                        } label: {
                            BrawlerAvatar(
                                brawler: BrawlerCatalog.named(name),
                                name: name,
                                size: 42,
                                muted: slot == .enemyBan
                            )
                        }
                        .buttonStyle(.plain)
                        .transition(.scale.combined(with: .opacity))
                    } else {
                        Button {
                            pickerSlot = slot
                        } label: {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(
                                    tint.opacity(0.35),
                                    style: StrokeStyle(lineWidth: 1.4, dash: [4, 3])
                                )
                                .frame(width: 42, height: 42)
                                .overlay(
                                    Image(systemName: "plus")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(tint.opacity(0.55))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Советы

    private var advicePanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Советы")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .textCase(.uppercase)
                    .kerning(0.8)
                Spacer()
                Picker("Режим совета", selection: $adviceMode) {
                    ForEach(AdviceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 130)
            }

            let items = adviceMode == .pick ? store.pickSuggestions : store.banSuggestions
            VStack(spacing: 8) {
                ForEach(Array(items.indices), id: \.self) { index in
                    let item = items[index]
                    RecommendationRow(
                        item: item,
                        rank: index + 1,
                        tint: adviceMode == .pick ? Theme.positive : Theme.danger
                    ) {
                        store.place(item.name)
                    }
                }
            }

            if adviceMode == .pick {
                Text("Пики учитывают карту, режим, контрпики к составу врага и вашу статистику драфтов.")
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(.white.opacity(0.35))
            } else {
                Text("Баны нацелены на бравлеров, которые сильнее всего ломают ваш состав.")
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .card()
    }

    // MARK: Низ

    private var footerActions: some View {
        VStack(spacing: 10) {
            if store.draft.isComplete {
                HStack(spacing: 10) {
                    outcomeButton(title: "Победа", won: true, tint: Theme.positive)
                    outcomeButton(title: "Поражение", won: false, tint: Theme.danger)
                }
                if let outcome = store.lastOutcome {
                    Text(outcome
                         ? "Записано как победа — модель обновила оценки."
                         : "Записано как поражение — модель обновила оценки.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                }
            }

            HStack(spacing: 10) {
                Button {
                    withAnimation(.snappy) { store.resetDraft() }
                } label: {
                    Label("Новый драфт", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white.opacity(0.8))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.snappy) { store.randomFullDemo() }
                } label: {
                    Label("Пример", systemImage: "shuffle")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white.opacity(0.8))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func outcomeButton(title: String, won: Bool, tint: Color) -> some View {
        Button {
            store.recordOutcome(won: won)
            store.syncActivity()
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(tint.opacity(store.lastOutcome == won ? 0.30 : 0.14),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(tint)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(tint.opacity(store.lastOutcome == won ? 0.6 : 0.2), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Строка совета

struct RecommendationRow: View {
    let item: Recommendation
    let rank: Int
    let tint: Color
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                ZStack(alignment: .topLeading) {
                    BrawlerAvatar(brawler: item.brawler, name: item.name, size: 40, showTier: true)
                    Text("\(rank)")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundStyle(.black.opacity(0.8))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(.white.opacity(0.82), in: Capsule())
                        .offset(x: -5, y: -5)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.brawler?.name ?? item.name)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(item.reasons.first ?? "Сбалансированный выбор")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Text("\(item.score)")
                    .scoreFont(size: 17)
                    .foregroundStyle(tint)

                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(tint.opacity(0.75))
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(Theme.surfaceRaised.opacity(0.55),
                        in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
