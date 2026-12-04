import SwiftUI

struct TranscriptScrollView<Content: View>: View {
    let bottomRequest: Int
    let streaming: Bool
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scroll = TranscriptScrollTracker()
    @Namespace private var coordinateSpace
    private let bottomID = "transcript-bottom"

    var body: some View {
        ScrollViewReader { proxy in
            observedScroll(proxy: proxy)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: bottomRequest) { requestBottom(proxy) }
                .overlay(alignment: .bottomTrailing) {
                    if scroll.showsArrow {
                        Button { requestBottom(proxy, animation: .easeOut(duration: 0.2)) } label: { Image(systemName: "arrow.down") }
                            .buttonStyle(ChatRoundButtonStyle()).padding(16)
                            .accessibilityLabel("Go to latest response")
                    }
                }

        }
    }

    @ViewBuilder private func observedScroll(proxy: ScrollViewProxy) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            scrollContent
                .onScrollGeometryChange(for: TranscriptScrollMetrics.self) { geometry in
                    TranscriptScrollMetrics(offset: geometry.contentOffset.y + geometry.contentInsets.top,
                                            contentHeight: geometry.contentSize.height + geometry.contentInsets.top,
                                            viewportHeight: geometry.containerSize.height,
                                            viewportWidth: geometry.containerSize.width)
                } action: { _, next in
                    #if os(iOS)
                    follow(next, proxy: proxy, animateGrowth: streaming)
                    #else
                    follow(next, proxy: proxy)
                    #endif
                }
                .onScrollPhaseChange { _, phase in
                    switch phase {
                    case .tracking, .interacting, .decelerating: scroll.interactionBegan()
                    case .idle:
                        if scroll.scrollBecameIdle() { scrollToBottom(proxy) }
                    default: break
                    }
                }
        } else {
            scrollContent
                .coordinateSpace(name: coordinateSpace)
                .background {
                    GeometryReader { geometry in
                        Color.clear.preference(key: TranscriptLegacyPreference.self, value: TranscriptLegacyGeometry(viewport: geometry.size))
                    }
                }
                .onPreferenceChange(TranscriptLegacyPreference.self) { geometry in
                    guard let viewport = geometry.viewport, let frame = geometry.contentFrame,
                          viewport.height > 0, frame.height > 0 else { return }
                    let next = TranscriptScrollMetrics(offset: -frame.minY, contentHeight: frame.height,
                                                       viewportHeight: viewport.height, viewportWidth: viewport.width)
                    follow(next, proxy: proxy)
                }
                .simultaneousGesture(DragGesture(minimumDistance: 6).onChanged { value in
                    if abs(value.translation.height) > abs(value.translation.width) { scroll.interactionBegan() }
                }.onEnded { _ in
                    if scroll.scrollBecameIdle() { scrollToBottom(proxy) }
                })
        }
    }

    private var scrollContent: some View {
        ScrollView {
            transcriptStack
            .frame(maxWidth: 780).padding(.horizontal, 24).padding(.top, 12).frame(maxWidth: .infinity)
            .background {
                if #unavailable(iOS 18.0, macOS 15.0) {
                    GeometryReader { geometry in
                        Color.clear.preference(key: TranscriptLegacyPreference.self, value: TranscriptLegacyGeometry(contentFrame: geometry.frame(in: .named(coordinateSpace))))
                    }
                }
            }
        }
    }

    private var transcriptStack: some View {
        #if os(macOS)
        // Measure offscreen messages so the native scrollbar has a stable scroll range.
        VStack(alignment: .leading, spacing: 22) { transcriptRows }
        #else
        LazyVStack(alignment: .leading, spacing: 22) { transcriptRows }
        #endif
    }

    @ViewBuilder private var transcriptRows: some View {
        content
        Color.clear.frame(height: 25).id(bottomID)
    }

    private func follow(_ metrics: TranscriptScrollMetrics, proxy: ScrollViewProxy, animateGrowth: Bool = false) {
        guard let adjustment = scroll.receive(metrics, animateGrowth: animateGrowth && !reduceMotion) else { return }
        scrollToBottom(proxy, animation: adjustment == .animated ? .easeOut(duration: 0.12) : nil)
    }

    private func requestBottom(_ proxy: ScrollViewProxy, animation: Animation? = nil) {
        scroll.requestBottom()
        scrollToBottom(proxy, animation: animation)
    }
    private func scrollToBottom(_ proxy: ScrollViewProxy, animation: Animation? = nil) {
        guard !scroll.interacting else { return }
        if let animation, !reduceMotion {
            withAnimation(animation) { proxy.scrollTo(bottomID, anchor: .bottom) }
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { proxy.scrollTo(bottomID, anchor: .bottom) }
        }
    }
}

private struct TranscriptLegacyGeometry: Equatable {
    var viewport: CGSize?
    var contentFrame: CGRect?
}
private struct TranscriptLegacyPreference: PreferenceKey {
    static var defaultValue = TranscriptLegacyGeometry()
    static func reduce(value: inout TranscriptLegacyGeometry, nextValue: () -> TranscriptLegacyGeometry) {
        let next = nextValue()
        if let viewport = next.viewport { value.viewport = viewport }
        if let frame = next.contentFrame { value.contentFrame = frame }
    }
}
