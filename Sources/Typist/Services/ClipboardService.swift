import AppKit

final class ClipboardService {
    func copy(_ text: String) -> Bool {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.writeObjects([text as NSString])
    }
}
