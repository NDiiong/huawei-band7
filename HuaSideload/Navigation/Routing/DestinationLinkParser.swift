import Foundation

protocol DestinationParsing {
    func parse(_ text: String) async throws -> DestinationInput
}

final class DestinationLinkParser: DestinationParsing {
    private let client: HTTPClient
    private let hosts = ["maps.app.goo.gl", "goo.gl", "google.com", "google.com.vn"]
    private let queryNames = ["destination", "daddr", "q", "query", "ll"]

    init(client: HTTPClient) {
        self.client = client
    }

    func parse(_ text: String) async throws -> DestinationInput {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let link = firstLink(in: trimmed) else {
            return input(from: trimmed)
        }
        guard isGoogleMaps(link) else {
            throw NavigationError.unreadableLink
        }
        if let input = read(link) {
            return input
        }
        let resolved = try await client.send(URLRequest(url: link)).url
        guard let resolved, isGoogleMaps(resolved), let input = read(resolved) else {
            throw NavigationError.unreadableLink
        }
        return input
    }

    private func read(_ url: URL) -> DestinationInput? {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let name = placeName(in: components?.path ?? "")
        if let point = pinned(in: url.absoluteString.removingPercentEncoding ?? url.absoluteString) {
            return .place(Destination(name: name ?? "Điểm đã ghim", location: point))
        }
        for key in queryNames {
            guard let value = components?.queryItems?.first(where: { $0.name == key })?.value, !value.isEmpty else {
                continue
            }
            return input(from: value.replacingOccurrences(of: "+", with: " "))
        }
        guard let name else {
            return nil
        }
        return input(from: name)
    }

    private func input(from text: String) -> DestinationInput {
        guard let point = coordinate(in: text) else {
            return .query(text)
        }
        return .place(Destination(name: text, location: point))
    }

    private func pinned(in address: String) -> GeoPoint? {
        let pattern = "!3d(-?[0-9]+\\.[0-9]+)!4d(-?[0-9]+\\.[0-9]+)"
        return matches(pattern, in: address).last.flatMap(point)
    }

    private func coordinate(in text: String) -> GeoPoint? {
        let pattern = "^\\(?\\s*(-?[0-9]{1,2}\\.[0-9]+)\\s*,\\s*(-?[0-9]{1,3}\\.[0-9]+)\\s*\\)?$"
        return matches(pattern, in: text).first.flatMap(point)
    }

    private func placeName(in path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        guard let index = parts.firstIndex(where: { $0 == "place" || $0 == "search" }), index + 1 < parts.count else {
            return nil
        }
        let name = parts[index + 1].replacingOccurrences(of: "+", with: " ").trimmingCharacters(in: .whitespaces)
        return name.isEmpty || name.hasPrefix("@") ? nil : name
    }

    private func matches(_ pattern: String, in text: String) -> [[String]] {
        guard let expression = try? NSRegularExpression(pattern: pattern) else {
            return []
        }
        let source = text as NSString
        return expression.matches(in: text, range: NSRange(location: 0, length: source.length)).map { match in
            (1..<match.numberOfRanges).map { source.substring(with: match.range(at: $0)) }
        }
    }

    private func point(_ values: [String]) -> GeoPoint? {
        guard values.count == 2, let latitude = Double(values[0]), let longitude = Double(values[1]) else {
            return nil
        }
        let point = GeoPoint(latitude: latitude, longitude: longitude)
        return point.isValid ? point : nil
    }

    private func firstLink(in text: String) -> URL? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(location: 0, length: (text as NSString).length)
        return detector?.matches(in: text, range: range).compactMap(\.url).first { $0.scheme == "https" || $0.scheme == "http" }
    }

    private func isGoogleMaps(_ url: URL) -> Bool {
        guard let host = url.host()?.lowercased() else {
            return false
        }
        return hosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}
