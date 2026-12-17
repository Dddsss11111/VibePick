import UIKit

// MARK: - Delegate

protocol VibePickerDelegate: AnyObject {
    func vibePicker(_ controller: VibePickerViewController, didApply profile: VibeProfile)
}

// MARK: - VibePickerViewController

final class VibePickerViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var moodSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var moodHintLabel: UILabel!
    @IBOutlet private weak var keywordTextField: UITextField!
    @IBOutlet private weak var topRatedSwitch: UISwitch!

    // MARK: - Properties

    weak var delegate: VibePickerDelegate?
    var currentProfile: VibeProfile = .defaultProfile

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        keywordTextField.delegate = self
        keywordTextField.addTarget(self, action: #selector(keywordDidChange), for: .editingChanged)
        configureInitialState()
    }

    // MARK: - Setup

    private func configureInitialState() {
        moodSegmentedControl.selectedSegmentIndex = currentProfile.mood.rawValue
        moodHintLabel.text = currentProfile.mood.hintText
        keywordTextField.text = currentProfile.keyword
        topRatedSwitch.isOn = currentProfile.topRatedOnly
    }

    // MARK: - Actions

    @IBAction private func closeTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func moodChanged(_ sender: UISegmentedControl) {
        guard let mood = UserMood(rawValue: sender.selectedSegmentIndex) else { return }
        moodHintLabel.text = mood.hintText
    }

    @IBAction private func applyTapped(_ sender: UIButton) {
        let rawKeyword = keywordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let detectedMood = VibeProfile.detectMood(from: rawKeyword)
        let selectedMood = detectedMood
            ?? UserMood(rawValue: moodSegmentedControl.selectedSegmentIndex)
            ?? .chill

        let updatedProfile = VibeProfile(
            mood: selectedMood,
            keyword: rawKeyword,
            topRatedOnly: topRatedSwitch.isOn
        )

        delegate?.vibePicker(self, didApply: updatedProfile)
        dismiss(animated: true)
    }

    @IBAction private func resetTapped(_ sender: UIButton) {
        delegate?.vibePicker(self, didApply: .defaultProfile)
        dismiss(animated: true)
    }

    @objc private func keywordDidChange() {
        let text = keywordTextField.text ?? ""
        if let detectedMood = VibeProfile.detectMood(from: text) {
            moodSegmentedControl.selectedSegmentIndex = detectedMood.rawValue
            moodHintLabel.text = detectedMood.hintText
        }
    }
}

// MARK: - UITextFieldDelegate

extension VibePickerViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
