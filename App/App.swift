import SwiftUI
import AVFoundation
@main struct TinyKeyboardApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}
struct ContentView: View {
    @State private var status = "مجوز میکروفون را بدهید، بعد کیبورد را از تنظیمات فعال کنید و Allow Full Access را روشن کنید."
    var body: some View {
        VStack(spacing: 20) {
            Text("TinyKeyboard ⚡").font(.largeTitle.bold())
            Text(status).multilineTextAlignment(.center)
            Button("دادن مجوز میکروفون") {
                AVAudioSession.sharedInstance().requestRecordPermission { ok in
                    DispatchQueue.main.async { status = ok ? "مجوز داده شد ✅ حالا کیبورد را فعال کنید." : "مجوز رد شد ❌ از تنظیمات فعالش کنید." }
                }
            }.buttonStyle(.borderedProminent)
        }.padding()
    }
}
