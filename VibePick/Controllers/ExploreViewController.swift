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
    private var items: [VibeItem] = []
    private var selectedItem: VibeItem?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        updateVibeStatusLabel()
        loadItems()
    }

    // MARK: - Setup

    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 112

        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl
    }

    // MARK: - Data Loading

    private func loadItems(showLoadingState: Bool = true) {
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
                    self.apply(state: .error("No titles match your current vibe. Try adjusting filters."))
                } else {
                    self.items = filtered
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

    private func applyLocalFilter(to fetchedItems: [VibeItem], profile: VibeProfile) -> [VibeItem] {
        guard profile.topRatedOnly else { return fetchedItems }
        return fetchedItems.filter { ($0.score ?? 0) >= 8.0 }
    }

    // MARK: - State Management

    private func apply(state: ViewState) {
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
            errorMessageLabel.text = message
            errorStackView.isHidden = false
        }
    }

    private func updateVibeStatusLabel() {
        var parts = ["Vibe: \(currentProfile.mood.title)"]
        if !currentProfile.keyword.isEmpty {
            parts.append("\"\(currentProfile.keyword)\"")
        }
        if currentProfile.topRatedOnly {
            parts.append("8.0+")
        }
        vibeStatusLabel.text = parts.joined(separator: " • ")
    }

    // MARK: - Actions

    @IBAction private func categoryChanged(_ sender: UISegmentedControl) {
        guard let category = VibeCategory(rawValue: sender.selectedSegmentIndex) else { return }
        currentCategory = category
        loadItems()
    }

    @IBAction private func randomTapped(_ sender: UIBarButtonItem) {
        guard let randomItem = items.randomElement() else { return }
        selectedItem = randomItem
        performSegue(withIdentifier: "showDetail", sender: self)
    }

    @IBAction private func retryTapped(_ sender: UIButton) {
        loadItems()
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
        cell.configure(with: items[indexPath.row])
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
        currentProfile = profile
        updateVibeStatusLabel()
        loadItems()
    }
}
