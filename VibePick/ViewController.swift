import UIKit

class ViewController: UIViewController {

    private let networkService = NetworkService()

    override func viewDidLoad() {
        super.viewDidLoad()

        networkService.fetchItems(category: .series, profile: .defaultProfile) { result in
            switch result {
            case .success(let items):
                print("Loaded \(items.count) items. First: \(items.first?.title ?? "none") — \(items.first?.matchBadgeText ?? "")")
            case .failure(let error):
                print("Error: \(error.userMessage)")
            }
        }
    }
}   
