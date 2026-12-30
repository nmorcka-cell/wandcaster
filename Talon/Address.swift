import Foundation

enum Address {
    static let home = URL(string: "https://www.google.com/")!

    /// Opens the text if it is a web address, otherwise searches Google for it.
    static func url(for input: String) -> URL {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.contains(where: \.isWhitespace) {
            if let url = URL(string: text), let scheme = url.scheme?.lowercased(),
               ["http", "https"].contains(scheme), url.host() != nil {
                return url
            }
            if let url = URL(string: "https://\(text)"), let host = url.host(), url.user() == nil {
                if host == "localhost" || isIPv4(host) {
                    return URL(string: "http://\(text)") ?? url
                }
                if looksLikeDomain(host) {
                    return url
                }
            }
        }
        var search = URLComponents(string: "https://www.google.com/search")!
        search.queryItems = [URLQueryItem(name: "q", value: text)]
        // URLComponents leaves "+" alone, and Google reads it as a space.
        search.percentEncodedQuery = search.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return search.url!
    }

    private static func looksLikeDomain(_ host: String) -> Bool {
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count > 1, labels.allSatisfy({ !$0.isEmpty }), let last = labels.last else { return false }
        return last.count > 1 && (last.allSatisfy(\.isLetter) || last.hasPrefix("xn--"))
    }

    private static func isIPv4(_ host: String) -> Bool {
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 4 && parts.allSatisfy { UInt8($0) != nil }
    }
}

extension URL {
    /// The host without "www.", as shown in the address bar and stored for ad blocker exceptions.
    var site: String? {
        guard let host = host()?.lowercased() else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}
