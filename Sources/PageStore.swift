import SwiftUI
import PencilKit

class PageStore: ObservableObject {
    @Published var pages: [PKDrawing]
    @Published var currentIndex: Int = 0
    @Published var version: Int = 0  // ページ構造が変わるたびにインクリメント

    /// CanvasView が設定する。実際のキャンバスから直接描画を取得する
    var liveCanvasDrawing: (() -> PKDrawing)?

    var currentPage: PKDrawing {
        get { pages[currentIndex] }
        set { pages[currentIndex] = newValue }
    }

    var pageCount: Int { pages.count }
    var isFirstPage: Bool { currentIndex == 0 }
    var isLastPage: Bool { currentIndex == pages.count - 1 }

    init(pageCount: Int = 80) {
        self.pages = (0..<pageCount).map { _ in PKDrawing() }
    }

    func reset(pageCount: Int) {
        self.pages = (0..<pageCount).map { _ in PKDrawing() }
        self.currentIndex = 0
        self.version += 1
    }

    func tearPage(at index: Int) -> PKDrawing {
        let drawing = pages.remove(at: index)
        version += 1
        if pages.isEmpty {
            return drawing
        } else if currentIndex >= pages.count {
            currentIndex = pages.count - 1
        }
        return drawing
    }

    var isEmpty: Bool { pages.isEmpty }

    func goToNext() {
        guard !isLastPage else { return }
        currentIndex += 1
    }

    func goToPrevious() {
        guard !isFirstPage else { return }
        currentIndex -= 1
    }
}
