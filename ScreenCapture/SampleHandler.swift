//
//  SampleHandler.swift
//  ScreenCapture
//
//  Расширение записи экрана: раз в несколько секунд снимает кадр, распознаёт
//  на нём имена бравлеров и складывает найденное в общий контейнер.
//  Приложение забирает пики и пересчитывает советы драфта.
//

import ReplayKit
import Vision
import CoreVideo
import UIKit

final class SampleHandler: RPBroadcastSampleHandler {

    private let groupID = "group.com.organizationName.BrawlDraft.shared"
    private var lastAnalysis = Date.distantPast
    private let analysisInterval: TimeInterval = 1.4
    private let queue = DispatchQueue(label: "com.brawldraft.screen.analysis", qos: .utility)
    private var knownNames: Set<String> = []
    private var detected: [String] = []
    private var isAnalyzing = false

    private var defaults: UserDefaults {
        UserDefaults(suiteName: groupID) ?? .standard
    }

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        defaults.set(true, forKey: "brawldraft.capture.running")
        knownNames = Set(defaults.stringArray(forKey: "brawldraft.catalog.names") ?? [])
        defaults.set([], forKey: "brawldraft.capture.detected.picks")
        defaults.set(Date(), forKey: "brawldraft.capture.detected.at")
        detected = []
    }

    override func broadcastPaused() {}

    override func broadcastResumed() {}

    override func broadcastFinished() {
        defaults.set(false, forKey: "brawldraft.capture.running")
        defaults.set(detected, forKey: "brawldraft.capture.detected.picks")
        defaults.set(Date(), forKey: "brawldraft.capture.detected.at")
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }
        guard Date().timeIntervalSince(lastAnalysis) >= analysisInterval else { return }
        guard !isAnalyzing else { return }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        lastAnalysis = Date()
        isAnalyzing = true

        queue.async { [weak self] in
            guard let self else { return }
            self.analyze(pixelBuffer)
            self.isAnalyzing = false
        }
    }

    // MARK: Распознавание

    private func analyze(_ pixelBuffer: CVPixelBuffer) {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return
        }

        guard let observations = request.results, !observations.isEmpty else { return }

        var found: [String] = []
        for observation in observations {
            guard let candidate = observation.topCandidates(1).first else { continue }
            if let match = matchName(candidate.string) {
                found.append(match)
            }
        }
        guard !found.isEmpty else { return }

        var changed = false
        for name in found where !detected.contains(name) {
            detected.append(name)
            changed = true
        }
        if detected.count > 6 {
            detected = Array(detected.suffix(6))
            changed = true
        }
        guard changed else { return }

        defaults.set(detected, forKey: "brawldraft.capture.detected.picks")
        defaults.set(Date(), forKey: "brawldraft.capture.detected.at")
    }

    /// Сопоставляет распознанную строку с именем бравлера, терпя ошибки OCR.
    private func matchName(_ raw: String) -> String? {
        let cleaned = raw
            .lowercased()
            .replacingOccurrences(of: "’", with: "")
            .replacingOccurrences(of: "'", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count >= 3 else { return nil }

        for name in knownNames {
            let target = name.lowercased()
            if cleaned == target { return name }
            if cleaned.contains(target) { return name }
        }

        // Нечёткое сравнение для случаев, когда OCR путает буквы.
        for name in knownNames {
            let target = name.lowercased()
            guard abs(target.count - cleaned.count) <= 2 else { continue }
            let distance = editDistance(target, cleaned)
            if distance <= 1 || (target.count >= 6 && distance <= 2) {
                return name
            }
        }
        return nil
    }

    private func editDistance(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs)
        let b = Array(rhs)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }

        var previous = Array(0...b.count)
        for i in 1...a.count {
            var current = [i]
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                current.append(min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost))
            }
            previous = current
        }
        return previous[b.count]
    }
}
