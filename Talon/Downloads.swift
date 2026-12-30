import Observation
import WebKit

/// Saves downloads to the app's folder in Files.
@Observable
final class Downloads: NSObject, WKDownloadDelegate {
    var isShowingResult = false
    private(set) var result = ""
    @ObservationIgnored private var names: [WKDownload: String] = [:]

    func download(
        _ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String
    ) async -> URL? {
        let name = URL(filePath: suggestedFilename).lastPathComponent
        let stem = (name as NSString).deletingPathExtension
        let ending = (name as NSString).pathExtension
        var file = URL.documentsDirectory.appending(path: name)
        var copy = 2
        while FileManager.default.fileExists(atPath: file.path) {
            file = .documentsDirectory.appending(path: ending.isEmpty ? "\(stem) \(copy)" : "\(stem) \(copy).\(ending)")
            copy += 1
        }
        names[download] = file.lastPathComponent
        return file
    }

    func downloadDidFinish(_ download: WKDownload) {
        show(String(localized: "\(names.removeValue(forKey: download) ?? "") is in Files, in the Talon folder."))
    }

    func download(_ download: WKDownload, didFailWithError error: any Error, resumeData: Data?) {
        names[download] = nil
        show(String(localized: "The download failed. \(error.localizedDescription)"))
    }

    private func show(_ text: String) {
        result = text
        isShowingResult = true
    }
}
