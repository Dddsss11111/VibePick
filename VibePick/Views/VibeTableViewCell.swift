import UIKit
import Kingfisher

final class VibeTableViewCell: UITableViewCell {

    // MARK: - Outlets

    @IBOutlet private weak var posterImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var matchLabel: UILabel!
    @IBOutlet private weak var scoreLabel: UILabel!

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        posterImageView.layer.cornerRadius = 8
        posterImageView.clipsToBounds = true
        posterImageView.backgroundColor = .secondarySystemBackground
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        posterImageView.kf.cancelDownloadTask()
        posterImageView.image = nil
    }

    // MARK: - Configuration

    func configure(with item: VibeItem) {
        titleLabel.text = item.title
        subtitleLabel.text = item.subtitle
        matchLabel.text = item.matchBadgeText
        scoreLabel.text = item.formattedScore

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
}
