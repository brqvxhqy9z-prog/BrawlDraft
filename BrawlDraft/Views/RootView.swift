//
//  RootView.swift
//  BrawlDraft
//
//  Разделы приложения и первый запуск.
//

import SwiftUI

struct RootView: View {
    @State private var store = DraftStore()
    @State private var showingIntro = !AppGroup.defaults.bool(forKey: "brawldraft.intro.done")

    var body: some View {
        TabView {
            NavigationStack {
                DraftBoardView(store: store)
            }
            .tabItem {
                Label("Драфт", systemImage: "square.grid.3x3.fill")
            }

            NavigationStack {
                CaptureView(store: store)
            }
            .tabItem {
                Label("Запись", systemImage: "record.circle")
            }

            NavigationStack {
                InsightsView(store: store)
            }
            .tabItem {
                Label("Обучение", systemImage: "brain.head.profile")
            }
        }
        .tint(Theme.accentSoft)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingIntro) {
            IntroSheet {
                AppGroup.defaults.set(true, forKey: "brawldraft.intro.done")
                showingIntro = false
            }
            .interactiveDismissDisabled()
        }
    }
}

// MARK: - Первый запуск

struct IntroSheet: View {
    var onStart: () -> Void
    @State private var page = 0

    private let pages: [(glyph: String, title: String, text: String, tint: Color)] = [
        (
            "square.grid.3x3.fill",
            "Ведите драфт",
            "Отмечайте баны и пики обеих команд. Приложение сразу считает, кого брать и кого закрывать баном на этой карте и в этом режиме.",
            Theme.accentSoft
        ),
        (
            "bolt.horizontal.circle.fill",
            "Советы в Dynamic Island",
            "Включите Live Activity — и лучший пик с оценкой останется на виду, пока игра открыта.",
            Theme.positive
        ),
        (
            "record.circle",
            "Запись экрана",
            "Расширение снимает экран игры и передаёт распознанные пики прямо в доску драфта.",
            Theme.warning
        ),
        (
            "brain.head.profile",
            "Учится на ваших матчах",
            "Стартовые оценки — тир-лист меты и про-драфты. Дальше модель подстраивается под ваши победы и поражения.",
            Theme.danger
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(Array(pages.indices), id: \.self) { index in
                    let item = pages[index]
                    VStack(spacing: 18) {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(item.tint.opacity(0.16))
                                .frame(width: 118, height: 118)
                            Image(systemName: item.glyph)
                                .font(.system(size: 44, weight: .semibold))
                                .foregroundStyle(item.tint)
                        }
                        Text(item.title)
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Text(item.text)
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 28)
                        Spacer()
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < pages.count - 1 {
                    withAnimation(.snappy) { page += 1 }
                } else {
                    onStart()
                }
            } label: {
                Text(page < pages.count - 1 ? "Дальше" : "Начать драфт")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.bottom, 34)
            .padding(.top, 12)
        }
        .background(ScreenBackground())
        .preferredColorScheme(.dark)
    }
}
