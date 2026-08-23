import Foundation

func isUnauthorized(_ error: Error) -> Bool {
    if case APIError.server(let code, _) = error { return code == 401 }
    return false
}
