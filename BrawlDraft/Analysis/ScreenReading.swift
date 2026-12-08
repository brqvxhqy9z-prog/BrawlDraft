//
//  ScreenReading.swift
//  BrawlDraft
//
//  Распознавание состава по снимку экрана игры: Vision + каталог бравлеров.
//  Работает внутри приложения и не требует общего контейнера с расширениями.
//

import Foundation
import UIKit
import Vision

enum ScreenReading {
    /// Возвращает имена бравлеров, найденные на снимке экрана.
    static func read(_ image: UIImage) -> [String] {
        guard let cgImage = image.cgImage else { return [] }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]

        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: orientation(for: image.imageOrientation),
            options: [:]
        )
        do {
            try handler.perform([request])
        } catch {
            return []
        }
        guard let observations = request.results else { return [] }

        var found: [String] = []
        for observation in observations {
            guard let candidate = observation.topCandidates(1).first else { continue }
            guard let name = match(candidate.string) else { continue }
            if !found.contains(name) {
                found.append(name)
            }
        }
        return found
    }

    /// Сопоставляет распознанную строку с именем бравлера, терпя ошибки OCR.
    static func match(_ raw: String) -> String? {
        let cleaned = raw
            .lowercased()
            .replacingOccurrences(of: "’", with: "")
            .replacingOccurrences(of: "'", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count >= 3 else { return nil }

        for brawler in BrawlerCatalog.all {
            let target = brawler.name.lowercased()
            if cleaned == target { return brawler.name }
            if cleaned.contains(target) { return brawler.name }
        }

        // Нечёткое сравнение для случаев, когда OCR путает буквы.
        for brawler in BrawlerCatalog.all {
            let target = brawler.name.lowercased()
            guard abs(target.count - cleaned.count) <= 2 else { continue }
            let distance = editDistance(target, cleaned)
            if distance <= 1 || (target.count >= 6 && distance <= 2) {
                return brawler.name
            }
        }
        return nil
    }

    private static func editDistance(_ lhs: String, _ rhs: String) -> Int {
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

    private static func orientation(for value: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch value {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
}
