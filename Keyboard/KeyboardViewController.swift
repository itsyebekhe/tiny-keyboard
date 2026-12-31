import UIKit
import AVFoundation

final class KeyboardViewController: UIInputViewController {
    private var isPersian = true
    private let recorder = AVAudioRecorder.self
    override func viewDidLoad() {
        super.viewDidLoad()
        buildKeyboard()
    }
    private func buildKeyboard() {
        view.subviews.forEach { $0.removeFromSuperview() }
        let rows = isPersian
            ? [["ض","ص","ث","ق","ف","غ","ع","ه","خ","ح"],["ش","س","ی","ب","ل","ا","ت","ن","م","ک"],["گ","چ","پ","ژ","د","ذ","ر","ز","ط","ظ"]]
            : [["q","w","e","r","t","y","u","i","o","p"],["a","s","d","f","g","h","j","k","l"],["z","x","c","v","b","n","m"]]
        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 6)])
        for row in rows {
            let h = UIStackView(); h.axis = .horizontal; h.spacing = 4; h.distribution = .fillEqually
            for key in row { h.addArrangedSubview(makeKey(key) { [weak self] in self?.textDocumentProxy.insertText(key) }) }
            stack.addArrangedSubview(h)
        }
        let bottom = UIStackView(); bottom.axis = .horizontal; bottom.spacing = 4; bottom.distribution = .fillEqually
        bottom.addArrangedSubview(makeKey(isPersian ? "EN" : "فا") { [weak self] in self?.isPersian.toggle(); self?.buildKeyboard() })
        bottom.addArrangedSubview(makeKey("🎙️") { [weak self] in self?.toggleVoice() })
        bottom.addArrangedSubview(makeKey("␣") { [weak self] in self?.textDocumentProxy.insertText(" ") })
        bottom.addArrangedSubview(makeKey("⌫") { [weak self] in self?.textDocumentProxy.deleteBackward() })
        stack.addArrangedSubview(bottom)
    }
    private func makeKey(_ title: String, action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .system); b.setTitle(title, for: .normal)
        b.backgroundColor = .secondarySystemBackground; b.layer.cornerRadius = 6
        b.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return b
    }
    private func toggleVoice() {
        // TinyASR on-device transcription hook:
        // record with AVAudioEngine, run the bundled TinyASR model,
        // then insert the recognized text via textDocumentProxy.
        textDocumentProxy.insertText("")
    }
}
