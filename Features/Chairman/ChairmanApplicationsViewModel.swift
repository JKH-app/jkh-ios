import Foundation
import Combine

@MainActor
final class ChairmanApplicationsViewModel: ObservableObject {
    let objectWillChange = PassthroughSubject<Void, Never>()
}
