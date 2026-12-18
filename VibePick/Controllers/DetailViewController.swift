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

    private lazy var bookmarkBarButton: UIBarButtonItem = {
        let button = UIBarButtonItem(
            image: UIImage(systemName: "bookmark"),
            style: .plain,
            target: self,
            action: #selector(bookmarkTapped)
        )
        button.tintColor = .systemIndigo
        return button
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = bookmarkBarButton
        setupAppearance()
        configureUI()
    }

    // MARK: - Setup

    private func setupAppearance() {
        view.backgroundColor = .systemGroupedBackground

        coverImageView.layer.cornerRadius = 14
        coverImageView.clipsToBounds = true
        coverImageView.backgroundColor = .secondarySystemBackground

        if let container = coverImageView.superview {
            let shadowView = UIView()
            shadowView.translatesAutoresizingMaskIntoConstraints = false
            shadowView.backgroundColor = .systemBackground
            shadowView.layer.cornerRadius = 14
            shadowView.layer.shadowColor = UIColor.black.cgColor
            shadowView.layer.shadowOpacity = 0.16
            shadowView.layer.shadowRadius = 10
            shadowView.layer.shadowOffset = CGSize(width: 0, height: 5)
            container.insertSubview(shadowView, belowSubview: coverImageView)

            NSLayoutConstraint.activate([
                shadowView.topAnchor.constraint(equalTo: coverImageView.topAnchor),
                shadowView.bottomAnchor.constraint(equalTo: coverImageView.bottomAnchor),
                shadowView.leadingAnchor.constraint(equalTo: coverImageView.leadingAnchor),
                shadowView.trailingAnchor.constraint(equalTo: coverImageView.trailingAnchor)
            ])
        }

        scoreLabel.setContentHuggingPriority(.required, for: .horizontal)
        scoreLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        matchLabel.setContentHuggingPriority(.required, for: .horizontal)
        matchLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        matchLabel.layer.cornerRadius = 8
        matchLabel.clipsToBounds = true
        matchLabel.textAlignment = .center

        synopsisTextView.backgroundColor = .clear
        synopsisTextView.textContainerInset = UIEdgeInsets(top: 10, left: 0, bottom: 12, right: 0)
        synopsisTextView.textContainer.lineFragmentPadding = 0

        if let container = synopsisTextView.superview {
            let divider = UIView()
            divider.translatesAutoresizingMaskIntoConstraints = false
            divider.backgroundColor = .separator.withAlphaComponent(0.5)
            container.addSubview(divider)

            NSLayoutConstraint.activate([
                divider.heightAnchor.constraint(equalToConstant: 0.5),
                divider.leadingAnchor.constraint(equalTo: synopsisTextView.leadingAnchor),
                divider.trailingAnchor.constraint(equalTo: synopsisTextView.trailingAnchor),
                divider.topAnchor.constraint(equalTo: synopsisTextView.topAnchor)
            ])
        }
    }

    private func configureUI() {
        guard let item = item else { return }

        titleLabel.text = item.title
        infoLabel.text = "\(item.source.rawValue) • \(item.category.title) • \(item.lengthInfo)"
        scoreLabel.text = item.formattedScore

        matchLabel.text = "\u{00A0}\u{00A0}\(item.matchBadgeText)\u{00A0}\u{00A0}"
        applyMatchBadgeStyle(score: item.matchScore)

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 4
        synopsisTextView.attributedText = NSAttributedString(
            string: item.synopsis,
            attributes: [
                .font: UIFont.preferredFont(forTextStyle: .body),
                .foregroundColor: UIColor.secondaryLabel,
                .paragraphStyle: paragraphStyle
            ]
        )
        synopsisTextView.setContentOffset(.zero, animated: false)

        updateBookmarkIcon()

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

    private func applyMatchBadgeStyle(score: Int) {
        if score >= 85 {
            matchLabel.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.16)
            matchLabel.textColor = .systemGreen
        } else if score >= 70 {
            matchLabel.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.15)
            matchLabel.textColor = .systemIndigo
        } else {
            matchLabel.backgroundColor = .systemGray5
            matchLabel.textColor = .secondaryLabel
        }
    }

    private func updateBookmarkIcon() {
        guard let item = item else { return }
        let saved = WatchlistStore.shared.contains(id: item.id)
        bookmarkBarButton.image = UIImage(systemName: saved ? "bookmark.fill" : "bookmark")
    }

    // MARK: - Actions

    @objc private func bookmarkTapped() {
        guard let item = item else { return }
        WatchlistStore.shared.toggle(item)
        let feedback = UIImpactFeedbackGenerator(style: .light)
        feedback.impactOccurred()
        updateBookmarkIcon()
    }

    @IBAction private func pickRandomTapped(_ sender: UIButton) {
        guard !poolItems.isEmpty else { return }

        let feedback = UIImpactFeedbackGenerator(style: .medium)
        feedback.impactOccurred()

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
