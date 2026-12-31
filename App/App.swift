import SwiftUI
import AVFoundation
import UIKit

@main struct TinyKeyboardApp: App { var body: some Scene { WindowGroup { ContentView() } } }

struct ContentView: View {
    @State private var status = "مجوز میکروفون را بدهید، بعد کیبورد را فعال کنید و Allow Full Access را روشن کنید."
    @State private var lang = "fa"
    @State private var recording = false
    @State private var engine = AVAudioEngine()
    @State private var pcm = Data()
    @State private var converter: AVAudioConverter?

    var body: some View {
        VStack(spacing: 20) {
            Text("TinyKeyboard ⚡").font(.largeTitle.bold())
            Text(status).multilineTextAlignment(.center)
            Button("دادن مجوز میکروفون") {
                AVAudioSession.sharedInstance().requestRecordPermission { ok in
                    DispatchQueue.main.async { status = ok ? "مجوز داده شد ✅" : "مجوز رد شد ❌" }
                }
            }.buttonStyle(.borderedProminent)
            Button(recording ? "⏹️ توقف و تبدیل" : "🎙️ شروع دیکته") { recording ? stop() : start() }
                .buttonStyle(.bordered)
        }.padding()
        .onOpenURL { url in
            if let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
               let l = q.first(where: { $0.name == "lang" })?.value { lang = l }
            if !recording { start() }
        }
    }

    func start() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch { status = "خطای صدا: \(error.localizedDescription)"; return }
        pcm = Data()
        let input = engine.inputNode
        let hw = input.outputFormat(forBus: 0)
        guard hw.sampleRate > 0,
              let target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false),
              let conv = AVAudioConverter(from: hw, to: target) else {
            status = "فرمت میکروفون پشتیبانی نمی‌شود ❌"; return
        }
        converter = conv
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 4096, format: hw) { buffer, _ in
            let cap = AVAudioFrameCount(Double(buffer.frameLength) * 16000.0 / hw.sampleRate) + 1024
            guard let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: cap) else { return }
            var err: NSError?
            var consumed = false
            conv.convert(to: out, error: &err) { _, status in
                if consumed { status.pointee = .noDataNow; return nil }
                consumed = true; status.pointee = .haveData; return buffer
            }
            if let ch = out.floatChannelData, out.frameLength > 0 {
                pcm.append(Data(bytes: ch[0], count: Int(out.frameLength) * MemoryLayout<Float>.size))
            }
        }
        engine.prepare()
        do { try engine.start() } catch { status = "خطای ضبط: \(error.localizedDescription)"; return }
        recording = true; status = "در حال ضبط… صحبت کنید."
    }

    func stop() {
        engine.stop(); engine.inputNode.removeTap(onBus: 0); recording = false
        guard pcm.count > 16000 else { status = "صدایی ضبط نشد ❌"; return }
        status = "در حال تبدیل…"
        let data = pcm; let l = lang
        DispatchQueue.global(qos: .userInitiated).async {
            let text = TinyASRBridge.transcribePCM(data, language: l)
            DispatchQueue.main.async {
                if let text, !text.isEmpty {
                    UserDefaults(suiteName: "group.com.yebekhe.tinykeyboard")?.set(text, forKey: "pendingText")
                    UIPasteboard.general.string = text
                    status = "متن آماده شد ✅ برگردید، خودکار درج می‌شود:\n\(text)"
                } else { status = "متنی تشخیص داده نشد ❌" }
            }
        }
    }
}
