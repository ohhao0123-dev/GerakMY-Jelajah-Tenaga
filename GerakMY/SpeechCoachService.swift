import AVFoundation
import Foundation
import Observation

enum CoachLanguage: String, CaseIterable, Identifiable, Sendable {
    case malay
    case english
    case chinese

    var id: Self { self }

    var title: String {
        switch self {
        case .malay: "Bahasa Melayu"
        case .english: "English"
        case .chinese: "中文"
        }
    }

    var shortTitle: String {
        switch self {
        case .malay: "BM"
        case .english: "EN"
        case .chinese: "中文"
        }
    }

    var locale: String {
        switch self {
        case .malay: "ms-MY"
        case .english: "en-SG"
        case .chinese: "zh-CN"
        }
    }

    var azureVoice: String {
        switch self {
        case .malay: "ms-MY-YasminNeural"
        case .english: "en-SG-LunaNeural"
        case .chinese: "zh-CN-XiaoxiaoMultilingualNeural"
        }
    }

    var rejectedRepMessage: String {
        switch self {
        case .malay: "Cuba lagi. Postur salah. Ulangan tidak dikira."
        case .english: "Try again. Wrong form. No rep."
        case .chinese: "再试一次。姿势不正确。本次不计数。"
        }
    }
}

@MainActor
@Observable
final class SpeechCoachService: NSObject {
    private(set) var isUsingAzure = false
    private(set) var statusMessage = "Device voice ready"

    @ObservationIgnored private let nativeSynthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private var audioPlayer: AVAudioPlayer?
    @ObservationIgnored private var synthesisTask: Task<Void, Never>?
    @ObservationIgnored private var lastMessage = ""
    @ObservationIgnored private var lastSpokenAt = Date.distantPast

    func speakRejectedRep(language: CoachLanguage) {
        speak(language.rejectedRepMessage, language: language)
    }

    func stop() {
        synthesisTask?.cancel()
        nativeSynthesizer.stopSpeaking(at: .immediate)
        audioPlayer?.stop()
    }

    private func speak(_ message: String, language: CoachLanguage) {
        // Pose analysis can update many times per second. Suppress duplicate speech
        // while keeping the visual cue live.
        guard message != lastMessage || Date().timeIntervalSince(lastSpokenAt) > 4 else { return }
        lastMessage = message
        lastSpokenAt = .now
        synthesisTask?.cancel()

        synthesisTask = Task { [weak self] in
            guard let self else { return }
            if let configuration = AzureSpeechConfiguration.fromBundle {
                do {
                    let audio = try await Self.azureAudio(
                        message: message,
                        language: language,
                        configuration: configuration
                    )
                    try Task.checkCancellation()
                    try self.play(audio)
                    self.isUsingAzure = true
                    self.statusMessage = "Azure neural voice"
                    return
                } catch is CancellationError {
                    return
                } catch {
                    self.statusMessage = "Azure unavailable · device voice"
                }
            }
            self.isUsingAzure = false
            self.speakOnDevice(message, language: language)
        }
    }

    private func speakOnDevice(_ message: String, language: CoachLanguage) {
        let utterance = AVSpeechUtterance(string: message)
        utterance.voice = AVSpeechSynthesisVoice(language: language.locale)
        utterance.rate = 0.48
        nativeSynthesizer.stopSpeaking(at: .immediate)
        nativeSynthesizer.speak(utterance)
    }

    private func play(_ data: Data) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try session.setActive(true)
        audioPlayer = try AVAudioPlayer(data: data)
        audioPlayer?.prepareToPlay()
        audioPlayer?.play()
    }

    nonisolated private static func azureAudio(
        message: String,
        language: CoachLanguage,
        configuration: AzureSpeechConfiguration
    ) async throws -> Data {
        guard let url = URL(string: "https://\(configuration.region).tts.speech.microsoft.com/cognitiveservices/v1") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(configuration.key, forHTTPHeaderField: "Ocp-Apim-Subscription-Key")
        request.setValue("application/ssml+xml", forHTTPHeaderField: "Content-Type")
        request.setValue("audio-24khz-48kbitrate-mono-mp3", forHTTPHeaderField: "X-Microsoft-OutputFormat")
        request.setValue("GerakMY", forHTTPHeaderField: "User-Agent")
        let safeMessage = message
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
        request.httpBody = """
        <speak version='1.0' xml:lang='\(language.locale)'>
          <voice name='\(language.azureVoice)'>\(safeMessage)</voice>
        </speak>
        """.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.userAuthenticationRequired)
        }
        return data
    }
}

private struct AzureSpeechConfiguration: Sendable {
    let key: String
    let region: String

    static var fromBundle: Self? {
        guard
            let key = Bundle.main.object(forInfoDictionaryKey: "AzureSpeechKey") as? String,
            let region = Bundle.main.object(forInfoDictionaryKey: "AzureSpeechRegion") as? String,
            !key.isEmpty,
            !region.isEmpty,
            !key.contains("$("),
            !region.contains("$(")
        else { return nil }
        return .init(key: key, region: region)
    }
}
