//
//  CaptureView.swift
//  BrawlDraft
//
//  Подключение записи экрана: системный пикер ReplayKit, пояснение и
//  применение распознанных пиков к доске драфта.
//

import SwiftUI
import UIKit
import ReplayKit
import PhotosUI

/// Обёртка над RPSystemBroadcastPickerView — единственный способ,
/// которым iOS позволяет начать трансляцию экрана.
struct BroadcastPicker: UIViewRepresentable {
    let preferredExtension: String

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(
            frame: CGRect(x: 0, y: 0, width: 60, height: 60)
        )
        picker.preferredExtension = preferredExtension
        picker.showsMicrophoneButton = false
        picker.backgroundColor = .clear
        for view in picker.subviews {
            if let button = view as? UIButton {
                button.imageView?.tintColor = .white
            }
        }
        return picker
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}

struct CaptureView: View {
    @Bindable var store: DraftStore
    @State private var pulse = false
    @State private var photoItem: PhotosPickerItem?
    @State private var readingScreenshot = false

    /// Идентификатор расширения строится от идентификатора приложения:
    /// подпись на устройстве может сменить префикс, а суффикс остаётся.
    private var broadcastExtensionID: String {
        (Bundle.main.bundleIdentifier ?? "com.organizationName.BrawlDraft") + ".screencapture"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                statusCard
                screenshotCard
                if AppGroup.isShared {
                    pickerCard
                } else {
                    sharedWarning
                }
                detectedCard
                howItWorks
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(ScreenBackground())
        .navigationTitle("Запись экрана")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.refreshCaptureStatus()
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            readScreenshot(item)
        }
    }

    private var statusCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(store.captureRunning ? Theme.danger.opacity(0.18) : Theme.surfaceRaised)
                    .frame(width: 54, height: 54)
                Circle()
                    .fill(store.captureRunning ? Theme.danger : .white.opacity(0.35))
                    .frame(width: 14, height: 14)
                    .scaleEffect(store.captureRunning && pulse ? 1.25 : 1)
                if store.captureRunning {
                    Circle()
                        .stroke(Theme.danger.opacity(0.5), lineWidth: 1.5)
                        .frame(width: 34, height: 34)
                        .scaleEffect(pulse ? 1.1 : 0.85)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(statusTitle)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(statusText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .card(raised: true)
    }

    private var statusTitle: String {
        if !AppGroup.isShared { return "Распознавание по снимку" }
        return store.captureRunning ? "Запись идёт" : "Запись не запущена"
    }

    private var statusText: String {
        if !AppGroup.isShared {
            return "Снимок экрана игры читается здесь, в приложении, без расширения."
        }
        return store.captureRunning
            ? "Расширение читает экран и передаёт пики в драфт."
            : "Начните трансляцию, чтобы приложение видело драфт в игре."
    }

    private var screenshotCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.accent.opacity(0.18))
                            .frame(width: 56, height: 56)
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Theme.accentSoft)
                    }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Выбрать снимок драфта")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Сделайте снимок экрана в игре — приложение прочитает имена с картинки.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            if readingScreenshot {
                HStack(spacing: 8) {
                    ProgressView()
                        .tint(Theme.accentSoft)
                    Text("Читаю снимок…")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    Spacer(minLength: 0)
                }
            }
        }
        .card()
    }

    private func readScreenshot(_ item: PhotosPickerItem) {
        Task { @MainActor in
            readingScreenshot = true
            defer { readingScreenshot = false }
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else { return }
            store.detectedPicks = ScreenReading.read(image)
        }
    }

    private var pickerCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                BroadcastPicker(preferredExtension: broadcastExtensionID)
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Начать трансляцию")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Нажмите кнопку, выберите «BrawlDraft» и подтвердите запуск.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            Divider().overlay(Theme.stroke)

            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.warning)
                Text("iOS не запускает запись молча — запуск всегда подтверждаете вы.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
    }

    private var detectedCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Распознано с экрана")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .textCase(.uppercase)
                    .kerning(0.8)
                Spacer()
                Button {
                    store.refreshCaptureStatus()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.accentSoft)
                }
            }

            if store.detectedPicks.isEmpty {
                Text("Пока ничего. Пики появятся здесь, когда расширение увидит их в игре.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(spacing: 8) {
                    ForEach(store.detectedPicks, id: \.self) { name in
                        VStack(spacing: 5) {
                            BrawlerAvatar(brawler: BrawlerCatalog.named(name), name: name, size: 44, showTier: true)
                            Text(name)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }

                Button {
                    withAnimation(.snappy) { store.applyDetectedPicks() }
                } label: {
                    Text("Добавить в драфт")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.positive.opacity(0.16),
                                    in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .foregroundStyle(Theme.positive)
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }

    /// Сборка без права на App Group (бесплатный Apple ID): расширение
    /// пишет в свой контейнер, приложение его не читает.
    private var sharedWarning: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.warning)
            Text("Сборка подписана без App Group: расширение записи не может передать имена в приложение. Работает снимок экрана ниже.")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .card()
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Как это работает")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .textCase(.uppercase)
                .kerning(0.8)

            ForEach(Array(steps.indices), id: \.self) { index in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(.black.opacity(0.85))
                        .frame(width: 18, height: 18)
                        .background(Theme.accentSoft, in: Circle())
                    Text(steps[index])
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.58))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .card()
    }

    private var steps: [String] {
        if !AppGroup.isShared {
            return [
                "Включите Live Activity на экране драфта — советы останутся в Dynamic Island, пока вы в игре.",
                "Когда состав виден на экране, сделайте снимок экрана кнопками iPhone.",
                "Вернитесь сюда, нажмите «Выбрать снимок драфта» и укажите этот снимок.",
                "Проверьте распознанные имена и нажмите «Добавить в драфт» — советы пересчитаются.",
                "После матча отметьте победу или поражение: модель обновит оценки на основе вашей статистики."
            ]
        }
        return [
            "Запустите трансляцию и сверните приложение — Live Activity продолжит показывать советы в Dynamic Island.",
            "Зайдите в Ranked и начните драфт: расширение снимает кадры экрана и распознаёт выбранных бравлеров.",
            "Вернитесь сюда и нажмите «Добавить в драфт» — рекомендации пересчитаются под реальный состав.",
            "После матча отметьте победу или поражение: модель обновит оценки на основе вашей статистики.",
            "Запись работает только на реальном iPhone; в симуляторе расширение не запускается."
        ]
    }
}
