import UIKit
import Kingfisher

final class DetailViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var coverImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var infoLabel: UILabel!
    @IBOutlet private weak var scoreLabel: UILabel!
    @IBOutlet private weak var matchLabel: UILabel!
    @IBOutlet private weak var synopsisTextView: UITextView!

    // MARK: - Properties

    var item: VibeItem?
    var poolItems: [VibeItem] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupAppearance()
        configureUI()
    }

    // MARK: - Setup

    private func setupAppearance() {
        coverImageView.layer.cornerRadius = 12
        coverImageView.clipsToBounds = true
        coverImageView.backgroundColor = .secondarySystemBackground

        scoreLabel.setContentHuggingPriority(.required, for: .horizontal)
        scoreLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        matchLabel.setContentHuggingPriority(.required, for: .horizontal)
        matchLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        synopsisTextView.textContainerInset = .zero
        synopsisTextView.textContainer.lineFragmentPadding = 0
    }

    private func configureUI() {
        guard let item = item else { return }

        titleLabel.text = item.title
        infoLabel.text = "\(item.category.title) • \(item.lengthInfo)"
        scoreLabel.text = item.formattedScore
        matchLabel.text = item.matchBadgeText
        synopsisTextView.text = item.synopsis
        synopsisTextView.setContentOffset(.zero, animated: false)

        let placeholder = UIImage(systemName: "photo")
        if let urlString = item.imageURLString, let url = URL(string: urlString) {
            coverImageView.kf.indicatorType = .activity
            coverImageView.kf.setImage(
                with: url,
                placeholder: placeholder,
                options: [.transition(.fade(0.25))]
            )
        } else {
            coverImageView.image = placeholder
        }
    }

    // MARK: - Actions

    @IBAction private func pickRandomTapped(_ sender: UIButton) {
        guard !poolItems.isEmpty else { return }

        let candidates = poolItems.filter { $0.id != item?.id }
        if let nextItem = (candidates.isEmpty ? poolItems : candidates).randomElement() {
            item = nextItem
            UIView.transition(
                with: view,
                duration: 0.25,
                options: .transitionCrossDissolve
            ) {
                self.configureUI()
            }
        }
    }
}
