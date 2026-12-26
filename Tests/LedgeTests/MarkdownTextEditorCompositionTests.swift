import AppKit
import SwiftUI
import XCTest
@testable import Ledge

/// Typing through an input method: the text view holds uncommitted "marked"
/// text that the note does not have yet. Driven through the same
/// `NSTextInputClient` calls an input method makes.
@MainActor
final class MarkdownTextEditorCompositionTests: XCTestCase {
    private final class Model: ObservableObject {
        @Published var text: String
        @Published var revision = 0

        init(text: String) { self.text = text }
    }

    private struct Host: View {
        @ObservedObject var model: Model
        let proxy: MarkdownEditorProxy

        var body: some View {
            MarkdownTextEditor(text: $model.text, proxy: proxy, rendersMarkdown: true, isVisible: true)
                .accessibilityLabel("Revision \(model.revision)")
        }
    }

    private static let noReplacement = NSRange(location: NSNotFound, length: 0)

    private var window: NSWindow!
    private var model: Model!
    private var textView: NSTextView!

    override func tearDown() async throws {
        window?.contentView = nil
        window = nil
        textView = nil
        model = nil
    }

    func testChineseAlreadyInTheNoteStaysDrawnWhileComposing() throws {
        try mount("- 锅\n- 碗\n- ")
        textView.setSelectedRange(NSRange(location: 10, length: 0))

        compose("dian zi")

        XCTAssertEqual(textView.string, "- 锅\n- 碗\n- dian zi")
        XCTAssertTrue(isDrawn(at: 2))
        XCTAssertTrue(isDrawn(at: 6))
    }

    /// The autosave does exactly this: it publishes the saved note, which
    /// updates the editor with text that lacks the composition.
    func testAViewUpdateDoesNotDiscardTheComposition() throws {
        try mount("- \n## Bathroom\n")
        textView.setSelectedRange(NSRange(location: 2, length: 0))
        compose("dian zi")

        updateEditor()

        XCTAssertEqual(textView.string, "- dian zi\n## Bathroom\n")
        XCTAssertTrue(textView.hasMarkedText())

        textView.insertText("电子", replacementRange: Self.noReplacement)

        XCTAssertEqual(textView.string, "- 电子\n## Bathroom\n")
        XCTAssertEqual(model.text, "- 电子\n## Bathroom\n")
        XCTAssertTrue(isDrawn(at: 2))
    }

    func testCancellingACompositionOverASelectionReachesTheNote() throws {
        try mount("- milk\n")
        textView.setSelectedRange(NSRange(location: 2, length: 4))
        compose("hao")

        compose("")
        updateEditor()

        XCTAssertEqual(textView.string, "- \n")
        XCTAssertEqual(model.text, "- \n")

        textView.undoManager?.undo()

        XCTAssertEqual(textView.string, "- milk\n")
        XCTAssertEqual(model.text, "- milk\n")
    }

    // MARK: - Helpers

    private func mount(_ text: String) throws {
        model = Model(text: text)
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 400),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: Host(model: model, proxy: MarkdownEditorProxy()))
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        textView = try XCTUnwrap(Self.firstTextView(in: host))
        window.makeFirstResponder(textView)
    }

    private func compose(_ text: String) {
        textView.setMarkedText(
            text,
            selectedRange: NSRange(location: (text as NSString).length, length: 0),
            replacementRange: Self.noReplacement
        )
    }

    private func updateEditor() {
        model.revision += 1
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        window.contentView?.layoutSubtreeIfNeeded()
    }

    private func isDrawn(at index: Int) -> Bool {
        guard let layoutManager = textView.layoutManager, let container = textView.textContainer else { return false }
        layoutManager.ensureLayout(for: container)
        let glyph = layoutManager.glyphIndexForCharacter(at: index)
        return layoutManager.propertyForGlyph(at: glyph) != .null && layoutManager.cgGlyph(at: glyph) != 0
    }

    private static func firstTextView(in view: NSView) -> NSTextView? {
        if let textView = view as? NSTextView { return textView }
        return view.subviews.lazy.compactMap { firstTextView(in: $0) }.first
    }
}
