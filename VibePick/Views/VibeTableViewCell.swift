import UIKit
import Kingfisher

final class VibeTableViewCell: UITableViewCell {

    // MARK: - Outlets

    @IBOutlet private weak var posterImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var matchLabel: UILabel!
    @IBOutlet private weak var scoreLabel: UILabel!

    // MARK: - Card Container

    private let cardBackgroundView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .secondarySystemGroupedBackground
        view.layer.cornerRadius = 14
        view.layer.borderWidth = 0.5
        view.layer.borderColor = UIColor.separator.withAlphaComponent(0.35).cgColor
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.06
        view.layer.shadowRadius = 6
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        return view
    }()

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        setupCardAppearance()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        posterImageView.kf.cancelDownloadTask()
        posterImageView.image = nil
    }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        let scale: CGFloat = highlighted ? 0.98 : 1.0
        UIView.animate(withDuration: 0.15) {
            self.cardBackgroundView.transform = CGAffineTransform(scaleX: scale, y: scale)
        }
    }

    // MARK: - Setup

    private func setupCardAppearance() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        contentView.insertSubview(cardBackgroundView, at: 0)
        NSLayoutConstraint.activate([
            cardBackgroundView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            cardBackgroundView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            cardBackgroundView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            cardBackgroundView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10)
        ])

        posterImageView.layer.cornerRadius = 10
        posterImageView.clipsToBounds = true
        posterImageView.backgroundColor = .tertiarySystemFill

        matchLabel.layer.cornerRadius = 8
        matchLabel.clipsToBounds = true
        matchLabel.textAlignment = .center
        let minHeight = matchLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 22)
        minHeight.priority = .defaultHigh
        minHeight.isActive = true
    }

    // MARK: - Configuration

    func configure(with item: VibeItem, isSaved: Bool) {
        titleLabel.text = isSaved ? "★ \(item.title)" : item.title
        subtitleLabel.text = item.subtitle
        scoreLabel.text = item.formattedScore

        matchLabel.text = "\u{00A0}\u{00A0}\(item.matchBadgeText)\u{00A0}\u{00A0}"
        applyMatchBadgeStyle(score: item.matchScore)

        let placeholder = UIImage(systemName: "film")
        if let urlString = item.imageURLString, let url = URL(string: urlString) {
            posterImageView.kf.indicatorType = .activity
            posterImageView.kf.setImage(
                with: url,
                placeholder: placeholder,
                options: [.transition(.fade(0.2))]
            )
        } else {
            posterImageView.image = placeholder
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
}
