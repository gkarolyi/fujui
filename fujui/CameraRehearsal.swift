import Foundation

enum RehearsalConnection: Equatable {
    case disconnected
    case searching
    case connected
    case disconnecting
}

enum RehearsalOperation: Equatable {
    case idle
    case applying(slot: Int)
    case confirmed(slot: Int)
    case partial(slot: Int, details: [String])
    case failed(slot: Int, message: String)
}
