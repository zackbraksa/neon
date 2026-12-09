import AppKit
import SwiftUI
import XCTest
@testable import OpenChat

/// Clicks the real copy button and compares its rendered pixels, so no test hook is needed in MessageView.
@MainActor final class CopyConfirmationTests: XCTestCase {
    private var savedPasteboard: [NSPasteboardItem] = []

    override func setUp() async throws {
        savedPasteboard = (NSPasteboard.general.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types { if let data = item.data(forType: type) { copy.setData(data, forType: type) } }
            return copy
        }
    }

    override func tearDown() async throws {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects(savedPasteboard)
    }

    func testCopyingPutsTheExactTextOnTheClipboard() async throws {
        for role in [Message.Role.user, .assistant] {
            let content = "**\(role.rawValue)** é 🎉\n\n- one\n- two\n"
            let button = CopyButtonHost(Message(role: role, content: content))
            defer { button.close() }
            await button.settle()
            NSPasteboard.general.clearContents()
            try button.click()
            await button.settle()
            XCTAssertEqual(NSPasteboard.general.string(forType: .string), content)
        }
    }

    func testCheckmarkClearsAfterTwoSeconds() async throws {
        let button = CopyButtonHost(Message(role: .assistant, content: "Answer"))
        defer { button.close() }
        await button.settle()
        let idle = try button.icon()
        try button.click()
        try await Task.sleep(for: .seconds(1))
        XCTAssertNotEqual(try button.icon(), idle, "The checkmark must stay visible")
        try await Task.sleep(for: .seconds(2))
        XCTAssertEqual(try button.icon(), idle, "The copy icon must return")
    }

    func testCopyingAgainRestartsTheTimeout() async throws {
        let button = CopyButtonHost(Message(role: .assistant, content: "Answer"))
        defer { button.close() }
        await button.settle()
        let idle = try button.icon()
        try button.click()
        try await Task.sleep(for: .milliseconds(1300))
        try button.click()
        try await Task.sleep(for: .milliseconds(1300))
        XCTAssertNotEqual(try button.icon(), idle, "The first timeout must not clear the second copy")
        try await Task.sleep(for: .milliseconds(1700))
        XCTAssertEqual(try button.icon(), idle)
    }

    func testCheckmarkDoesNotSurviveLeavingTheMessage() async throws {
        let button = CopyButtonHost(Message(role: .assistant, content: "Answer"))
        defer { button.close() }
        await button.settle()
        let idle = try button.icon()
        try button.click()
        await button.settle()
        XCTAssertNotEqual(try button.icon(), idle)
        button.leaveAndReturn()
        await button.settle()
        XCTAssertEqual(try button.icon(), idle)
    }
}

@MainActor private final class CopyButtonHost {
    private let message: Message
    private let host: NSHostingView<AnyView>
    private let window: NSWindow

    init(_ message: Message) {
        self.message = message
        host = NSHostingView(rootView: Self.view(message))
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
                          styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.makeKeyAndOrderFront(nil)
    }

    // Read-only keeps copy as the only action, pinned to a bottom corner of the message.
    private static func view(_ message: Message) -> AnyView {
        AnyView(MessageView(message: message, edit: {}, remove: {}, readOnly: true)
            .padding(20)
            .frame(width: 400, height: 300, alignment: .bottom))
    }

    /// The 44-point button overhangs the 20-point padding by 13 points on the message's own side.
    private var frame: NSRect {
        let x: CGFloat = message.role == .user ? 400 - 20 + 13 - 44 : 20 - 13
        return NSRect(x: x, y: host.isFlipped ? 300 - 20 - 44 : 20, width: 44, height: 44)
    }

    func click() throws {
        let point = host.convert(NSPoint(x: frame.midX, y: frame.midY), to: nil)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = try XCTUnwrap(NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                                                         timestamp: ProcessInfo.processInfo.systemUptime,
                                                         windowNumber: window.windowNumber, context: nil,
                                                         eventNumber: 0, clickCount: 1, pressure: 1))
            window.sendEvent(event)
        }
    }

    func icon() throws -> Data {
        host.layoutSubtreeIfNeeded()
        let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: frame))
        host.cacheDisplay(in: frame, to: bitmap)
        return try XCTUnwrap(bitmap.tiffRepresentation)
    }

    func leaveAndReturn() {
        host.rootView = AnyView(Color.clear.frame(width: 400, height: 300))
        host.layoutSubtreeIfNeeded()
        host.rootView = Self.view(message)
    }

    func settle() async {
        host.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(200))
    }

    func close() { window.close() }
}
