//
//  BrawlerPicker.swift
//  BrawlDraft
//
//  Выбор бравлера для любого слота: поиск, фильтр по ролям, оценка относительно драфта.
//

import SwiftUI

struct BrawlerPicker: View {
    let slot: SlotKind
    let store: DraftStore
    var onPick: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var roleFilter: Role?
    @State private var sortByScore = true

    private var available: [Brawler] {
        let taken = store.draft.takenNames
        return BrawlerCatalog.all.filter { brawler in
            guard !taken.contains(brawler.name) else { return false }
            if let roleFilter, !brawler.roles.contains(roleFilter) { return false }
            guard !query.isEmpty else { return true }
            return brawler.name.localizedCaseInsensitiveContains(query)
                || brawler.roleLine.localizedCaseInsensitiveContains(query)
        }
    }

    private var scored: [ScoredBrawler] {
        let engine = store.engine
        let list = available.map {
            ScoredBrawler(brawler: $0, score: engine.score(of: $0.name, in: store.draft))
        }
        guard sortByScore else { return list }
        return list.sorted { $0.score > $1.score }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    filterBar

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 92), spacing: 10)],
                        spacing: 10
                    ) {
                        ForEach(scored) { entry in
                            Button {
                                onPick(entry.brawler.name)
                            } label: {
                                cell(brawler: entry.brawler, score: entry.score)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if scored.isEmpty {
                        Text("Ничего не нашлось — попробуйте другой запрос.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                            .padding(.top, 40)
                    }
                }
                .padding(16)
            }
            .background(ScreenBackground())
            .navigationTitle(slot.title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "Бравлер или роль")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Отмена") { dismiss() }
                }
            }
        }
    }

    private var filterBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal) {
                HStack(spacing: 7) {
                    Button {
                        withAnimation(.snappy) { roleFilter = nil }
                    } label: {
                        Pill(text: "Все", systemImage: "square.grid.2x2.fill",
                             tint: roleFilter == nil ? Theme.accentSoft : .white.opacity(0.35))
                    }
                    ForEach(Role.allCases) { role in
                        Button {
                            withAnimation(.snappy) {
                                roleFilter = roleFilter == role ? nil : role
                            }
                        } label: {
                            Pill(text: role.title, systemImage: role.glyph,
                                 tint: roleFilter == role ? Theme.accentSoft : .white.opacity(0.35))
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
            .scrollIndicators(.hidden)

            HStack {
                Toggle(isOn: $sortByScore) {
                    Text("Сортировать по оценке драфта")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .tint(Theme.accent)
                .font(.system(size: 12))
            }
        }
    }

    private func cell(brawler: Brawler, score: Int) -> some View {
        VStack(spacing: 6) {
            BrawlerAvatar(brawler: brawler, size: 62, showTier: true)
            Text(brawler.name)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.88))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(score)")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(themeTint(score))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.surface.opacity(0.85),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.stroke, lineWidth: 1)
        )
    }

    private func themeTint(_ score: Int) -> Color {
        if score >= 72 { return Theme.positive }
        if score >= 55 { return Theme.warning }
        return .white.opacity(0.4)
    }
}

struct ScoredBrawler: Identifiable {
    let brawler: Brawler
    let score: Int
    var id: String { brawler.name }
}

// MARK: - Выбор карты

struct MapPickerSheet: View {
    let store: DraftStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(BattleMap.maps(for: store.draft.mode)) { map in
                    Button {
                        store.setMap(map.name)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            mapIcon(for: map)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(map.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                Text(mapProfile(map))
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            Spacer()
                            if map.name == store.draft.mapName {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Theme.positive)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(ScreenBackground())
            .navigationTitle(store.draft.mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }

    private func mapIcon(for map: BattleMap) -> some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(Theme.accent.opacity(0.18))
            .frame(width: 38, height: 38)
            .overlay(
                Image(systemName: store.draft.mode.glyph)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.accentSoft)
            )
    }

    private func mapProfile(_ map: BattleMap) -> String {
        var parts: [String] = []
        if map.openness > 0.62 { parts.append("открытая") } else if map.openness < 0.42 { parts.append("закрытая") }
        if map.bushes > 0.6 { parts.append("много кустов") }
        if map.walls > 0.55 { parts.append("много стен") }
        return parts.isEmpty ? "сбалансированная" : parts.joined(separator: " · ")
    }
}
