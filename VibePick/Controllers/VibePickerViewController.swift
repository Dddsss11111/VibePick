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

    // MARK: - Dynamic Controls

    private let formatTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Content Style"
        label.font = .preferredFont(forTextStyle: .headline)
        return label
    }()

    private lazy var formatSegmentedControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ContentFormat.allCases.map { $0.title })
        control.addTarget(self, action: #selector(formatChanged), for: .valueChanged)
        return control
    }()

    // MARK: - Properties

    weak var delegate: VibePickerDelegate?
    var currentProfile: VibeProfile = .defaultProfile

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        keywordTextField.delegate = self
        keywordTextField.addTarget(self, action: #selector(keywordDidChange), for: .editingChanged)
        injectFormatFilter()
        configureInitialState()
    }

    // MARK: - Setup

    private func injectFormatFilter() {
        guard let rootStack = moodSegmentedControl.superview as? UIStackView else { return }

        if let textFieldIndex = rootStack.arrangedSubviews.firstIndex(of: keywordTextField) {
            rootStack.insertArrangedSubview(formatTitleLabel, at: textFieldIndex + 1)
            rootStack.insertArrangedSubview(formatSegmentedControl, at: textFieldIndex + 2)
        } else {
            let safeIndex = min(4, rootStack.arrangedSubviews.count)
            rootStack.insertArrangedSubview(formatTitleLabel, at: safeIndex)
            rootStack.insertArrangedSubview(formatSegmentedControl, at: safeIndex + 1)
        }
    }

    private func configureInitialState() {
        moodSegmentedControl.selectedSegmentIndex = currentProfile.mood.rawValue
        moodHintLabel.text = currentProfile.mood.hintText
        keywordTextField.text = currentProfile.keyword
        topRatedSwitch.isOn = currentProfile.topRatedOnly
        formatSegmentedControl.selectedSegmentIndex = currentProfile.format.rawValue
    }

    // MARK: - Actions

    @IBAction private func closeTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func moodChanged(_ sender: UISegmentedControl) {
        guard let mood = UserMood(rawValue: sender.selectedSegmentIndex) else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        moodHintLabel.text = mood.hintText
    }

    @objc private func formatChanged() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    @IBAction private func applyTapped(_ sender: UIButton) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()

        let rawKeyword = keywordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let detectedMood = VibeProfile.detectMood(from: rawKeyword)
        let selectedMood = detectedMood
            ?? UserMood(rawValue: moodSegmentedControl.selectedSegmentIndex)
            ?? .chill
        let selectedFormat = ContentFormat(rawValue: formatSegmentedControl.selectedSegmentIndex) ?? .all

        let updatedProfile = VibeProfile(
            mood: selectedMood,
            keyword: rawKeyword,
            topRatedOnly: topRatedSwitch.isOn,
            format: selectedFormat
        )

        delegate?.vibePicker(self, didApply: updatedProfile)
        dismiss(animated: true)
    }

    @IBAction private func resetTapped(_ sender: UIButton) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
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
