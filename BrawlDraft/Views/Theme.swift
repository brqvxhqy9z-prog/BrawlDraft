//
//  Theme.swift
//  BrawlDraft
//
//  Тёмная «киберспортивная» палитра: глубокий навигационный синий, фиолетовый акцент,
//  лайм для положительных сигналов и коралловый для бан-угроз.
//

import SwiftUI

enum Theme {
    static let background = Color(red: 0.043, green: 0.055, blue: 0.106)
    static let surface = Color(red: 0.086, green: 0.106, blue: 0.176)
    static let surfaceRaised = Color(red: 0.125, green: 0.149, blue: 0.239)
    static let stroke = Color.white.opacity(0.10)

    static let accent = Color(red: 0.545, green: 0.361, blue: 1.0)
    static let accentSoft = Color(red: 0.408, green: 0.698, blue: 1.0)
    static let positive = Color(red: 0.663, green: 0.945, blue: 0.353)
    static let danger = Color(red: 1.0, green: 0.396, blue: 0.396)
    static let warning = Color(red: 1.0, green: 0.741, blue: 0.325)

    static let corner: CGFloat = 18
}

// MARK: - Фон и карточки

struct ScreenBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.078, green: 0.071, blue: 0.180),
                Theme.background,
                Color(red: 0.031, green: 0.043, blue: 0.078)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(Theme.accent.opacity(0.28))
                .frame(width: 320, height: 320)
                .blur(radius: 120)
                .offset(x: 120, y: -140)
        }
        .overlay(alignment: .bottomLeading) {
            Circle()
                .fill(Theme.accentSoft.opacity(0.16))
                .frame(width: 280, height: 280)
                .blur(radius: 110)
                .offset(x: -110, y: 130)
        }
        .ignoresSafeArea()
    }
}

struct CardModifier: ViewModifier {
    var padding: CGFloat = 16
    var raised: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .fill(raised ? Theme.surfaceRaised : Theme.surface.opacity(0.92))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 1)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16, raised: Bool = false) -> some View {
        modifier(CardModifier(padding: padding, raised: raised))
    }

    /// Моноширинный счётчик с аккуратными цифрами.
    func scoreFont(size: CGFloat = 22) -> some View {
        font(.system(size: size, weight: .heavy, design: .rounded))
            .monospacedDigit()
    }
}

// MARK: - Метка бравлера

struct BrawlerAvatar: View {
    let brawler: Brawler?
    var name: String?
    var size: CGFloat = 44
    var showTier: Bool = false
    var muted: Bool = false

    var body: some View {
        let resolvedName = brawler?.name ?? name ?? "?"
        let resolvedTier = brawler?.tier
        let accent = brawler?.accent ?? Theme.surfaceRaised

        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [accent.opacity(0.85), accent.opacity(0.38)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Text(brawler?.monogram ?? monogram(resolvedName))
                .font(.system(size: size * 0.36, weight: .heavy, design: .rounded))
                .foregroundStyle(.white.opacity(0.96))
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .overlay(alignment: .bottomTrailing) {
            if showTier, let tier = resolvedTier {
                Text(tier.rawValue)
                    .font(.system(size: size * 0.24, weight: .black, design: .rounded))
                    .foregroundStyle(Color.black.opacity(0.85))
                    .padding(.horizontal, size * 0.11)
                    .padding(.vertical, size * 0.03)
                    .background(tier.color, in: Capsule())
                    .offset(x: size * 0.08, y: size * 0.08)
            }
        }
        .opacity(muted ? 0.4 : 1)
        .saturation(muted ? 0 : 1)
    }

    private func monogram(_ value: String) -> String {
        let letters = value
            .split(whereSeparator: { $0 == " " || $0 == "-" })
            .filter { $0 != "&" }
            .prefix(2)
            .compactMap(\.first)
        return String(letters).uppercased()
    }
}

// MARK: - Пилюля

struct Pill: View {
    let text: String
    var systemImage: String?
    var tint: Color = Theme.accentSoft

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(tint.opacity(0.14), in: Capsule())
    }
}
