import WidgetKit
import SwiftUI
import ActivityKit

// MARK: - Атрибуты (копия, должна совпадать с приложением)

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

// MARK: - Палитра

private enum Palette {
    static let accent = Color(red: 0.545, green: 0.361, blue: 1.0)
    static let accentSoft = Color(red: 0.408, green: 0.698, blue: 1.0)
    static let positive = Color(red: 0.663, green: 0.945, blue: 0.353)
    static let danger = Color(red: 1.0, green: 0.396, blue: 0.396)
}

private func monogram(_ name: String) -> String {
    let letters = name
        .split(whereSeparator: { $0 == " " || $0 == "-" })
        .filter { $0 != "&" }
        .prefix(2)
        .compactMap(\.first)
    return String(letters).uppercased()
}

private func hue(for name: String) -> Color {
    var hash: UInt64 = 0xcbf2_9ce4_8422_2325
    for byte in name.utf8 {
        hash ^= UInt64(byte)
        hash = hash &* 0x0000_0100_0000_01b3
    }
    return Color(hue: Double(hash % 360) / 360.0, saturation: 0.52, brightness: 0.98)
}

private struct Chip: View {
    let name: String?
    let tint: Color
    var size: CGFloat = 26

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(name.map { hue(for: $0).opacity(0.85) } ?? Color.white.opacity(0.10))
            Text(name.map { monogram($0) } ?? "·")
                .font(.system(size: size * 0.42, weight: .heavy, design: .rounded))
                .foregroundStyle(name == nil ? Color.white.opacity(0.3) : Color.white)
                .minimumScaleFactor(0.6)
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 1)
        )
    }
}

// MARK: - Live Activity

struct DraftLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DraftActivityAttributes.self) { context in
            LockScreenView(state: context.state)
                .activityBackgroundTint(Color(red: 0.043, green: 0.055, blue: 0.106))
                .activitySystemActionForegroundColor(Color.white)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("ПИК")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                            .kerning(0.6)
                            .foregroundStyle(Palette.positive)
                        if let name = state.topPick {
                            HStack(spacing: 6) {
                                Chip(name: name, tint: Palette.positive, size: 24)
                                Text(name)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        } else {
                            Text("—")
                                .foregroundStyle(Color.white.opacity(0.4))
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("БАН")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                            .kerning(0.6)
                            .foregroundStyle(Palette.danger)
                        if let name = state.topBan {
                            HStack(spacing: 6) {
                                Text(name)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Chip(name: name, tint: Palette.danger, size: 24)
                            }
                        } else {
                            Text("—")
                                .foregroundStyle(Color.white.opacity(0.4))
                        }
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Text("\(state.modeTitle) · \(state.mapName)")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 7) {
                        HStack(spacing: 4) {
                            ForEach(0..<3, id: \.self) { index in
                                Chip(
                                    name: state.pickNames.indices.contains(index) ? state.pickNames[index] : nil,
                                    tint: Palette.positive,
                                    size: 30
                                )
                            }
                            Spacer(minLength: 8)
                            Text(state.turnLabel)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(Palette.accentSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        HStack(spacing: 6) {
                            ForEach(state.enemyPicks, id: \.self) { name in
                                Text(name)
                                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                    .lineLimit(1)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Palette.danger.opacity(0.15), in: Capsule())
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: "square.grid.3x3.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentSoft)
                    if let name = state.topPick {
                        Chip(name: name, tint: Palette.positive, size: 20)
                    }
                }
            } compactTrailing: {
                if let name = state.topPick {
                    Text(name)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.positive)
                        .lineLimit(1)
                        .frame(maxWidth: 66)
                        .minimumScaleFactor(0.6)
                } else {
                    Text("—").foregroundStyle(Color.white.opacity(0.4))
                }
            } minimal: {
                if let name = state.topPick {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(hue(for: name).opacity(0.9))
                        Text(monogram(name))
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color.white)
                    }
                    .frame(width: 22, height: 22)
                } else {
                    Image(systemName: "square.grid.3x3.fill")
                        .foregroundStyle(Palette.accentSoft)
                }
            }
            .keylineTint(Palette.accent)
        }
    }
}

// MARK: - Экран блокировки

struct LockScreenView: View {
    let state: DraftActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(state.modeTitle.uppercased())
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .kerning(0.9)
                    .foregroundStyle(Palette.accentSoft)
                Text("·")
                    .foregroundStyle(Color.white.opacity(0.25))
                Text(state.mapName)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.5))
                    .lineLimit(1)
                Spacer()
                Text(state.turnLabel)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.65))
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ЛУЧШИЙ ПИК")
                        .font(.system(size: 8.5, weight: .black, design: .rounded))
                        .kerning(0.6)
                        .foregroundStyle(Palette.positive)
                    Text(state.topPick ?? "—")
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("БАН")
                        .font(.system(size: 8.5, weight: .black, design: .rounded))
                        .kerning(0.6)
                        .foregroundStyle(Palette.danger)
                    Text(state.topBan ?? "—")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }

            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Chip(
                        name: state.pickNames.indices.contains(index) ? state.pickNames[index] : nil,
                        tint: Palette.positive,
                        size: 26
                    )
                }
                Image(systemName: "arrow.left.and.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.2))
                    .padding(.horizontal, 2)
                ForEach(0..<3, id: \.self) { index in
                    Chip(
                        name: state.enemyPicks.indices.contains(index) ? state.enemyPicks[index] : nil,
                        tint: Palette.danger,
                        size: 26
                    )
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
    }
}

// MARK: - Виджет на домашнем экране

struct DraftWidgetEntry: TimelineEntry {
    let date: Date
    let title: String
    let line: String
    let picks: [String]
}

struct DraftWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> DraftWidgetEntry {
        DraftWidgetEntry(
            date: Date(),
            title: "Пик Lou",
            line: "Кристаллы · Hard Rock Mine",
            picks: ["Lou", "Colt", "Poco"]
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (DraftWidgetEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DraftWidgetEntry>) -> Void) {
        let next = Date().addingTimeInterval(600)
        completion(Timeline(entries: [entry()], policy: .after(next)))
    }

    private func entry() -> DraftWidgetEntry {
        let defaults = UserDefaults(suiteName: "group.com.organizationName.BrawlDraft.shared") ?? .standard
        let title = defaults.string(forKey: "brawldraft.widget.title") ?? "Драфт не начат"
        let line = defaults.string(forKey: "brawldraft.widget.line") ?? "Откройте BrawlDraft"
        let picks = defaults.stringArray(forKey: "brawldraft.capture.detected.picks") ?? []
        return DraftWidgetEntry(date: Date(), title: title, line: line, picks: picks)
    }
}

struct DraftWidgetEntryView: View {
    var entry: DraftWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "square.grid.3x3.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.accentSoft)
                Text("BRAULDRAFT")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .kerning(0.8)
                    .foregroundStyle(Palette.accentSoft)
            }
            Text(entry.title)
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(entry.line)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Chip(
                        name: entry.picks.indices.contains(index) ? entry.picks[index] : nil,
                        tint: Palette.positive,
                        size: 22
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .containerBackground(for: .widget) {
            Color(red: 0.043, green: 0.055, blue: 0.106)
        }
    }
}

struct DraftWidgetWidget: Widget {
    let kind: String = "com.organizationName.BrawlDraft.draftwidget.widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DraftWidgetProvider()) { entry in
            DraftWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Драфт")
        .description("Текущий совет драфта и последний подобранный состав.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct DraftWidgetBundle: WidgetBundle {
    var body: some Widget {
        DraftWidgetWidget()
        DraftLiveActivity()
    }
}
