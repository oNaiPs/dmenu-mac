import XCTest
@testable import dmenu_mac

final class CalculatorTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var pasteboard: NSPasteboard!
    private var provider: CalculatorProvider!

    override func setUp() {
        super.setUp()
        suiteName = "CalculatorTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        pasteboard = NSPasteboard.withUniqueName()
        let shortcuts = SearchShortcutProvider(wrapping: MockListProvider(),
                                               settings: SearchShortcutSettings(defaults: defaults))
        provider = CalculatorProvider(wrapping: shortcuts,
                                      settings: CalculatorSettings(defaults: defaults),
                                      pasteboard: pasteboard)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        pasteboard.releaseGlobally()
        provider = nil
        super.tearDown()
    }

    func testEvaluatesExpressions() {
        let expected = ["2 + 3 * 4": "14", "(2+3)*4": "20", "10-4-3": "3", "7/2": "3.5", "0.1+0.2": "0.3", "2*-3": "-6"]
        for (expression, result) in expected {
            XCTAssertEqual(Calculator.result(for: expression), result, expression)
        }
    }

    func testRejectsInvalidExpressions() {
        for expression in ["", "3+", "(1+2", "3 4", "1.2.3", "1/0", "abc", String(repeating: "(", count: 100_000)] {
            XCTAssertNil(Calculator.result(for: expression), String(expression.prefix(20)))
        }
    }

    func testCalculatesOnlyWhenEnabledAndInputEndsWithEquals() {
        XCTAssertEqual(provider.items(for: "3 + 4 =").items.map(\.name), ["7"])
        XCTAssertTrue(provider.items(for: "3 + 4").items.isEmpty)
        XCTAssertEqual(provider.items(for: "g swift").items.count, 1, "search shortcuts still work")

        defaults.set(false, forKey: CalculatorSettings.enabledKey)
        XCTAssertTrue(provider.items(for: "3 + 4 =").items.isEmpty)
    }

    func testTabContinuesWithResultAndEnterCopiesIt() throws {
        let field = InputField(frame: NSRect(x: 0, y: 0, width: 200, height: 30))
        let window = NSWindow(contentRect: field.frame, styleMask: .titled, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView?.addSubview(field)
        let controller = SearchViewController()
        controller.setValue(field, forKey: "searchText")
        controller.setValue(ResultsView(frame: field.frame), forKey: "resultsText")
        controller.listProvider = provider
        controller.searchService = SearchService(provider: provider)
        // A non-empty prompt keeps closeApp() from hiding the test host.
        controller.promptValue = "prompt"
        field.delegate = controller
        window.makeFirstResponder(field)
        let editor = try XCTUnwrap(field.currentEditor() as? NSTextView)

        editor.insertText("3 + 4 =", replacementRange: editor.selectedRange())
        editor.doCommand(by: #selector(NSResponder.insertTab(_:)))
        XCTAssertEqual(field.stringValue, "7")

        editor.insertText(" * 2 =", replacementRange: editor.selectedRange())
        editor.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        XCTAssertEqual(pasteboard.string(forType: .string), "14")
    }
}
