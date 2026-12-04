import SwiftUI

struct MarkdownBody: View, Equatable {
    let content: String
    let streaming: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(iOS)
    @ScaledMetric(relativeTo: .body) private var paragraphGap: CGFloat = 14
    @ScaledMetric(relativeTo: .body) private var compactGap: CGFloat = 8
    @ScaledMetric(relativeTo: .body) private var sectionGap: CGFloat = 22
    #endif

    var body: some View {
        let blocks = MarkdownDocument.parse(content)
        blockStack(blocks)
            .font(ChatAppearance.body)
            .animation(streaming && !reduceMotion ? .easeOut(duration: 0.14) : nil, value: blocks.last?.id)
            .environment(\.openURL, OpenURLAction { url in
                ["https", "http", "mailto"].contains(url.scheme?.lowercased() ?? "") ? .systemAction : .discarded
            })
    }

    @ViewBuilder private func blockStack(_ blocks: [MarkdownBlock]) -> some View {
        #if os(iOS)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                MarkdownBlockView(block: block).equatable()
                    .padding(.top, index == 0 ? 0 : gap(after: blocks[index - 1].kind, before: block.kind))
                    .transition(.opacity)
            }
        }
        #else
        VStack(alignment: .leading, spacing: 14) {
            ForEach(blocks) { block in
                MarkdownBlockView(block: block).equatable().transition(.opacity)
            }
        }
        #endif
    }

    #if os(iOS)
    private func gap(after previous: MarkdownBlock.Kind, before next: MarkdownBlock.Kind) -> CGFloat {
        switch (previous, next) {
        case (.heading, _), (.list, .list): compactGap
        case (_, .heading): sectionGap
        default: paragraphGap
        }
    }
    #endif

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.content == rhs.content && lhs.streaming == rhs.streaming
    }
}
private struct MarkdownBlockView: View, Equatable {
    let block: MarkdownBlock
    #if os(iOS)
    @ScaledMetric(relativeTo: .body) private var markerWidth: CGFloat = 26
    #else
    private let markerWidth: CGFloat = 18
    #endif

    var body: some View {
        switch block.kind {
        case .paragraph:
            SelectableText(text: inline(block.text))
        case .heading(let level):
            Text(inline(block.text)).font(headingFont(level)).textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)
        case .code(let language):
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(language.isEmpty ? "Code" : language).font(ChatAppearance.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Copy code", systemImage: "doc.on.doc") { Clipboard.copy(block.text) }.font(ChatAppearance.caption)
                }
                ScrollView(.horizontal) {
                    Text(CodeHighlighter.highlight(block.text, language: language))
                        .font(ChatAppearance.code).textSelection(.enabled).fixedSize(horizontal: true, vertical: false)
                }
            }.padding(14).background(.quaternary.opacity(0.4), in: .rect(cornerRadius: 12))
        case .quote:
            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 2).fill(.indigo.opacity(0.5)).frame(width: 3)
                SelectableText(text: inline(block.text))
            }.fixedSize(horizontal: false, vertical: true)
        case .list(let marker):
            HStack(alignment: .top, spacing: 10) {
                Text(marker).foregroundStyle(.secondary)
                    #if os(iOS)
                    .fixedSize(horizontal: true, vertical: false)
                    #endif
                    .frame(minWidth: markerWidth, alignment: .trailing)
                SelectableText(text: inline(block.text))
            }
        case .rule:
            Divider()
        case .table:
            ScrollView(.horizontal) {
                Grid(alignment: .topLeading, horizontalSpacing: 18, verticalSpacing: 12) {
                    ForEach(block.rows) { row in
                        GridRow {
                            ForEach(row.cells) { cell in
                                Text(inline(cell.text)).fontWeight(row.id == block.rows.first?.id ? .semibold : .regular)
                                    .textSelection(.enabled).frame(maxWidth: 320, alignment: .leading)
                            }
                        }
                    }
                }.padding(14)
            }.background(.quaternary.opacity(0.25), in: .rect(cornerRadius: 10))
        }
    }

    private func headingFont(_ level: Int) -> Font {
        #if os(iOS)
        if level == 2 { return .title3.weight(.semibold) }
        #endif
        return level == 1 ? .title2.bold() : ChatAppearance.headline
    }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.block == rhs.block }

    private func inline(_ text: String) -> AttributedString {
        var value = (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(text)
        for run in value.runs {
            if let link = run.link, !["http", "https", "mailto"].contains(link.scheme?.lowercased() ?? "") { value[run.range].link = nil }
        }
        return value
    }
}

enum CodeHighlighter {
    /// Small, bounded lexical highlighting. Unknown languages remain plain text.
    static func highlight(_ source: String, language: String) -> AttributedString {
        var value = AttributedString(source)
        let known = ["swift", "javascript", "js", "typescript", "ts", "jsx", "tsx", "python", "py", "json", "bash", "sh", "c", "cpp", "java", "rust", "go", "sql"]
        guard known.contains(language.lowercased()), source.utf16.count < 100_000 else { return value }
        let patterns: [(String, Color)] = [
            (#"\b(?:let|var|const|func|function|class|struct|enum|import|from|def|return|if|else|for|while|try|catch|throw|throws|async|await|public|private|static|final|true|false|null|nil|None|True|False|SELECT|FROM|WHERE|INSERT|UPDATE|DELETE)\b"#, .purple),
            (#"\b\d+(?:\.\d+)?\b"#, .orange),
            (#"\"(?:\\.|[^\"\\])*\"|'(?:\\.|[^'\\])*'"#, .green),
            (#"//[^\n]*|(?m)^\s*#[^\n]*"#, .secondary),
        ]
        for (pattern, color) in patterns {
            guard let expression = try? NSRegularExpression(pattern: pattern) else { continue }
            for match in expression.matches(in: source, range: NSRange(source.startIndex..., in: source)) {
                guard let range = Range(match.range, in: source),
                      let lower = AttributedString.Index(range.lowerBound, within: value),
                      let upper = AttributedString.Index(range.upperBound, within: value) else { continue }
                value[lower..<upper].foregroundColor = color
            }
        }
        return value
    }
}
