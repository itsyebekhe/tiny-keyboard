import SwiftUI
import AVFoundation
@main struct TinyKeyboardApp: App { var body: some Scene { WindowGroup { ContentView() } } }
struct ContentView: View {
    @State private var status = "مجوز میکروفون را بدهید، بعد کیبورد را فعال کنید و Allow Full Access را روشن کنید."
    @State private var lang = "fa"
    @State private var recording = false
    @State private var engine = AVAudioEngine()
    @State private var pcm = Data()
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
            start()
        }
    }
    func start() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .measurement); try? session.setActive(true)
        pcm = Data()
        let input = engine.inputNode
        let hw = input.outputFormat(forBus: 0)
        let target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
        let converter = AVAudioConverter(from: hw, to: target)
        input.installTap(onBus: 0, bufferSize: 4096, format: hw) { buffer, _ in
            guard let converter else { return }
            let cap = AVAudioFrameCount(Double(buffer.frameLength) * 16000.0 / hw.sampleRate) + 1024
            guard let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: cap) else { return }
            var err: NSError?
            converter.convert(to: out, error: &err) { _, status in status.pointee = .haveData; return buffer }
            if let ch = out.floatChannelData {
                pcm.append(Data(bytes: ch[0], count: Int(out.frameLength) * MemoryLayout<Float>.size))
            }
        }
        do { try engine.start() } catch { status = "خطای ضبط: \(error.localizedDescription)"; return }
        recording = true; status = "در حال ضبط…"
    }
    func stop() {
        engine.stop(); engine.inputNode.removeTap(onBus: 0); recording = false; status = "در حال تبدیل…"
        let data = pcm; let l = lang
        DispatchQueue.global(qos: .userInitiated).async {
            let text = TinyASRBridge.transcribePCM(data, language: l)
            DispatchQueue.main.async {
                if let text, !text.isEmpty { UserDefaults(suiteName: "group.com.yebekhe.tinykeyboard")?.set(text, forKey: "pendingText"); UIPasteboard.general.string = text; status = "متن آماده شد ✅ برگردید، خودکار درج می‌شود:\n\(text)" }
                else { status = "متنی تشخیص داده نشد ❌" }
            }
        }
    }
}
