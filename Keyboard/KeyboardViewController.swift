import UIKit
import AVFoundation

final class KeyboardViewController: UIInputViewController {
    private var isPersian = true
    private var isShift = false
    private let engine = AVAudioEngine()
    private var pcm = Data()
    private var recording = false

    override func viewDidLoad() { super.viewDidLoad(); buildKeyboard() }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let d = UserDefaults(suiteName: "group.com.yebekhe.tinykeyboard"),
           let text = d.string(forKey: "pendingText"), !text.isEmpty {
            textDocumentProxy.insertText(text + " ")
            d.removeObject(forKey: "pendingText")
        }
    }

    private func buildKeyboard() {
        view.subviews.forEach { $0.removeFromSuperview() }
        view.backgroundColor = UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
        let rows = isPersian
            ? [["ض","ص","ث","ق","ف","غ","ع","ه","خ","ح","ج","چ"],
               ["ش","س","ی","ب","ل","ا","ت","ن","م","ک","گ"],
               ["ظ","ط","ز","ر","ذ","د","پ","و","ژ"]]
            : [["q","w","e","r","t","y","u","i","o","p"],
               ["a","s","d","f","g","h","j","k","l"],
               ["z","x","c","v","b","n","m"]]
        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 11
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8)])
        for row in rows {
            let h = UIStackView(); h.axis = .horizontal; h.spacing = 6; h.distribution = .fillEqually
            for key in row {
                let label = (!isPersian && isShift) ? key.uppercased() : key
                h.addArrangedSubview(makeKey(label, white: true) { [weak self] in
                    self?.textDocumentProxy.insertText(label)
                    if self?.isShift == true { self?.isShift = false; self?.buildKeyboard() }
                })
            }
            stack.addArrangedSubview(h)
        }
        let bottom = UIStackView(); bottom.axis = .horizontal; bottom.spacing = 6; bottom.distribution = .fill
        if !isPersian {
            bottom.addArrangedSubview(makeKey("⇧", white: isShift) { [weak self] in self?.isShift.toggle(); self?.buildKeyboard() })
        }
        bottom.addArrangedSubview(makeKey(isPersian ? "🌐 EN" : "🌐 فا", white: false) { [weak self] in self?.isPersian.toggle(); self?.buildKeyboard() })
        bottom.addArrangedSubview(makeKey(recording ? "⏹️" : "🎙️", white: false) { [weak self] in self?.toggleVoice() })
        let space = makeKey(isPersian ? "فاصله" : "space", white: true) { [weak self] in self?.textDocumentProxy.insertText(" ") }
        space.widthAnchor.constraint(equalToConstant: 170).isActive = true
        bottom.addArrangedSubview(space)
        bottom.addArrangedSubview(makeKey("⌫", white: false) { [weak self] in self?.textDocumentProxy.deleteBackward() })
        bottom.addArrangedSubview(makeKey("↵", white: false) { [weak self] in self?.textDocumentProxy.insertText("\n") })
        stack.addArrangedSubview(bottom)
    }

    private func makeKey(_ title: String, white: Bool, action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .custom)
        b.setTitle(title, for: .normal)
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 22)
        b.backgroundColor = white ? UIColor(red: 0.22, green: 0.22, blue: 0.24, alpha: 1) : UIColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1)
        b.layer.cornerRadius = 9
        b.layer.shadowColor = UIColor.black.cgColor
        b.layer.shadowOpacity = 0.35
        b.layer.shadowOffset = CGSize(width: 0, height: 1)
        b.layer.shadowRadius = 0
        b.heightAnchor.constraint(equalToConstant: 46).isActive = true
        b.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return b
    }

    private func toggleVoice() {
        let lang = isPersian ? "fa" : "en"
        if let url = URL(string: "tinykeyboard://dictate?lang=\(lang)") {
            extensionContext?.open(url, completionHandler: nil)
        }
    }

    private func startVoice() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .measurement)
        try? session.setActive(true)
        pcm = Data()
        let input = engine.inputNode
        let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            guard let self, let ch = buffer.floatChannelData else { return }
            self.pcm.append(Data(bytes: ch[0], count: Int(buffer.frameLength) * MemoryLayout<Float>.size))
        }
        try? engine.start()
        recording = true
        buildKeyboard()
    }

    private func stopVoice() {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        recording = false
        buildKeyboard()
        let data = pcm
        let lang = isPersian ? "fa" : "en"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let text = TinyASRBridge.transcribePCM(data, language: lang)
            DispatchQueue.main.async {
                if let text, !text.isEmpty { self?.textDocumentProxy.insertText(text + " ") }
            }
        }
    }
}
