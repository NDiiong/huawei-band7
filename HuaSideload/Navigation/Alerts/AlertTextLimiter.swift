import Foundation

protocol AlertTextLimiting {
    func limit(_ text: String) -> String
}

final class AlertTextLimiter: AlertTextLimiting {
    private let maximumBytes = 70
    private let ellipsis = "…"

    func limit(_ text: String) -> String {
        let separators = CharacterSet.whitespacesAndNewlines.union(.controlCharacters)
        let clean = text.components(separatedBy: separators).filter { !$0.isEmpty }.joined(separator: " ")
        guard clean.utf8.count > maximumBytes else {
            return clean
        }
        var result = ""
        for character in clean {
            guard result.utf8.count + String(character).utf8.count + ellipsis.utf8.count <= maximumBytes else {
                break
            }
            result.append(character)
        }
        return result + ellipsis
    }
}
