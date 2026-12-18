import UIKit

final class ExploreViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var categorySegmentedControl: UISegmentedControl!
    @IBOutlet private weak var vibeStatusLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var loadingStackView: UIStackView!
    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorStackView: UIStackView!
    @IBOutlet private weak var errorMessageLabel: UILabel!

    // MARK: - Properties

    private let networkService = NetworkService()
    private let refreshControl = UIRefreshControl()

    private var currentCategory: VibeCategory = .series
    private var currentProfile: VibeProfile = .defaultProfile
    private var currentSort: VibeSortOption = .match
    private var isWatchlistMode = false

    private var items: [VibeItem] = []
    private var selectedItem: VibeItem?

    private lazy var watchlistBarButton: UIBarButtonItem = {
        let button = UIBarButtonItem(
            image: UIImage(systemName: "bookmark"),
            style: .plain,
            target: self,
            action: #selector(toggleWatchlistMode)
        )
        button.tintColor = .systemIndigo
        return button
    }()

    private lazy var sortBarButton: UIBarButtonItem = {
        let button = UIBarButtonItem(
            image: UIImage(systemName: "arrow.up.arrow.down"),
            menu: makeSortMenu()
        )
        button.tintColor = .systemIndigo
        return button
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupAppearance()
        setupNavigationItems()
        setupTableView()
        updateVibeStatusLabel()
        loadItems()
    }

    override var canBecomeFirstResponder: Bool {
        return true
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if isWatchlistMode {
            showWatchlistItems()
        } else {
            tableView.reloadData()
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }

    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        guard motion == .motionShake else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        openRandomItem()
    }

    // MARK: - Setup

    private func setupAppearance() {
        view.backgroundColor = .systemGroupedBackground
    }

    private func setupNavigationItems() {
        if let existingDice = navigationItem.leftBarButtonItem {
            navigationItem.leftBarButtonItems = [existingDice, watchlistBarButton]
        } else {
            navigationItem.leftBarButtonItem = watchlistBarButton
        }

        if let existingFilter = navigationItem.rightBarButtonItem {
            navigationItem.rightBarButtonItems = [existingFilter, sortBarButton]
        } else {
            navigationItem.rightBarButtonItem = sortBarButton
        }
    }

    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 116
        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: 16, right: 0)

        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl
    }

    private func makeSortMenu() -> UIMenu {
        let actions = VibeSortOption.allCases.map { option in
            UIAction(
                title: option.title,
                state: option == currentSort ? .on : .off
            ) { [weak self] _ in
                self?.selectSortOption(option)
            }
        }
        return UIMenu(title: "Sort By", children: actions)
    }

    // MARK: - Data Loading

    private func loadItems(showLoadingState: Bool = true) {
        if isWatchlistMode {
            refreshControl.endRefreshing()
            showWatchlistItems()
            return
        }

        if showLoadingState {
            apply(state: .loading)
        }

        let requestedCategory = currentCategory
        let requestedProfile = currentProfile

        networkService.fetchItems(category: requestedCategory, profile: requestedProfile) { [weak self] result in
            guard let self = self else { return }
            self.refreshControl.endRefreshing()

            switch result {
            case .success(let fetchedItems):
                let filtered = self.applyLocalFilter(to: fetchedItems, profile: requestedProfile)
                if filtered.isEmpty {
                    self.items = []
                    self.tableView.reloadData()
                    self.apply(
                        state: .error("No titles match your current vibe. Try adjusting filters."),
                        errorTitle: "No Matches Found"
                    )
                } else {
                    self.items = self.sortItems(filtered)
                    self.tableView.reloadData()
                    self.apply(state: .loaded)
                }

            case .failure(let error):
                self.items = []
                self.tableView.reloadData()
                self.apply(state: .error(error.userMessage))
            }
        }
    }

    private func showWatchlistItems() {
        let saved = WatchlistStore.shared.allItems()
        items = sortItems(saved)
        tableView.reloadData()
        updateVibeStatusLabel()

        if items.isEmpty {
            apply(
                state: .error("Your Watchlist is empty. Tap the bookmark icon on any title to save it."),
                errorTitle: "Watchlist is Empty"
            )
        } else {
            apply(state: .loaded)
        }
    }

    private func applyLocalFilter(to fetchedItems: [VibeItem], profile: VibeProfile) -> [VibeItem] {
        guard profile.topRatedOnly else { return fetchedItems }
        return fetchedItems.filter { item in
            if let score = item.score {
                return score >= 8.0
            }
            return item.source == .itunes && item.matchScore >= 78
        }
    }

    private func sortItems(_ source: [VibeItem]) -> [VibeItem] {
        switch currentSort {
        case .match:
            return source.sorted {
                if $0.matchScore != $1.matchScore { return $0.matchScore > $1.matchScore }
                return ($0.score ?? 0) > ($1.score ?? 0)
            }
        case .rating:
            return source.sorted {
                if ($0.score ?? 0) != ($1.score ?? 0) { return ($0.score ?? 0) > ($1.score ?? 0) }
                return $0.matchScore > $1.matchScore
            }
        case .title:
            return source.sorted {
                $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
            }
        }
    }

    private func selectSortOption(_ option: VibeSortOption) {
        currentSort = option
        UISelectionFeedbackGenerator().selectionChanged()
        sortBarButton.menu = makeSortMenu()
        items = sortItems(items)
        tableView.reloadData()
        updateVibeStatusLabel()
    }

    // MARK: - State Management

    private func apply(state: ViewState, errorTitle: String = "Connection Failed") {
            switch state {
            case .loading:
                tableView.isHidden = true
                errorStackView.isHidden = true
                loadingStackView.isHidden = false
                activityIndicator.startAnimating()

            case .loaded:
                activityIndicator.stopAnimating()
                loadingStackView.isHidden = true
                errorStackView.isHidden = true
                tableView.isHidden = false

            case .error(let message):
                activityIndicator.stopAnimating()
                loadingStackView.isHidden = true
                tableView.isHidden = true
                if let titleLabel = errorStackView.arrangedSubviews
                    .compactMap({ $0 as? UILabel })
                    .first(where: { $0 !== errorMessageLabel }) {
                    titleLabel.text = errorTitle
                }
                errorMessageLabel.text = message
                errorStackView.isHidden = false
            }
        }

    private func updateVibeStatusLabel() {
        if isWatchlistMode {
            let count = items.count
            vibeStatusLabel.text = "Watchlist • \(count) saved • \(currentSort.title)"
            return
        }

        var parts = ["Vibe: \(currentProfile.mood.title)"]
        if currentProfile.format != .all && currentCategory != .manga {
            parts.append(currentProfile.format.title)
        }
        if !currentProfile.keyword.isEmpty {
            parts.append("\"\(currentProfile.keyword)\"")
        }
        if currentProfile.topRatedOnly {
            parts.append("8.0+")
        }
        if currentSort != .match {
            parts.append(currentSort.title)
        }
        vibeStatusLabel.text = parts.joined(separator: " • ")
    }

    private func openRandomItem() {
        guard let randomItem = items.randomElement() else { return }
        selectedItem = randomItem
        performSegue(withIdentifier: "showDetail", sender: self)
    }

    // MARK: - Actions

    @IBAction private func categoryChanged(_ sender: UISegmentedControl) {
        guard let category = VibeCategory(rawValue: sender.selectedSegmentIndex) else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        if isWatchlistMode {
            isWatchlistMode = false
            watchlistBarButton.image = UIImage(systemName: "bookmark")
            navigationItem.title = "What to Watch?"
        }
        currentCategory = category
        updateVibeStatusLabel()
        loadItems()
    }

    @IBAction private func randomTapped(_ sender: UIBarButtonItem) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        openRandomItem()
    }

    @IBAction private func retryTapped(_ sender: UIButton) {
        if isWatchlistMode {
            toggleWatchlistMode()
        } else {
            loadItems()
        }
    }

    @objc private func toggleWatchlistMode() {
        UISelectionFeedbackGenerator().selectionChanged()
        isWatchlistMode.toggle()
        watchlistBarButton.image = UIImage(systemName: isWatchlistMode ? "bookmark.fill" : "bookmark")
        navigationItem.title = isWatchlistMode ? "Watchlist" : "What to Watch?"
        if isWatchlistMode {
            showWatchlistItems()
        } else {
            updateVibeStatusLabel()
            loadItems()
        }
    }

    @objc private func handleRefresh() {
        loadItems(showLoadingState: false)
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showDetail",
           let detailVC = segue.destination as? DetailViewController {
            detailVC.item = selectedItem
            detailVC.poolItems = items
        } else if segue.identifier == "showVibePicker",
                  let pickerVC = segue.destination as? VibePickerViewController {
            pickerVC.currentProfile = currentProfile
            pickerVC.delegate = self
        }
    }
}

// MARK: - UITableViewDataSource

extension ExploreViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "VibeCell", for: indexPath) as? VibeTableViewCell else {
            return UITableViewCell()
        }
        let item = items[indexPath.row]
        let saved = WatchlistStore.shared.contains(id: item.id)
        cell.configure(with: item, isSaved: saved)
        return cell
    }
}

// MARK: - UITableViewDelegate

extension ExploreViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        selectedItem = items[indexPath.row]
        performSegue(withIdentifier: "showDetail", sender: self)
    }
}

// MARK: - VibePickerDelegate

extension ExploreViewController: VibePickerDelegate {
    func vibePicker(_ controller: VibePickerViewController, didApply profile: VibeProfile) {
        if isWatchlistMode {
            isWatchlistMode = false
            watchlistBarButton.image = UIImage(systemName: "bookmark")
            navigationItem.title = "What to Watch?"
        }
        currentProfile = profile
        updateVibeStatusLabel()
        loadItems()
    }
}
