import SwiftUI
import PencilKit

struct NotepadView: View {
    @StateObject private var settings = PadSettings()
    @StateObject private var store = PageStore()

    @State private var isOpen = false
    @State private var tearProgress: CGFloat = 0
    @State private var isTearingComplete = false
    @State private var tornPageImage: UIImage?
    @State private var showSavedToast = false
    @State private var canvasSize: CGSize = .zero

    var body: some View {
        ZStack {
            if isOpen {
                notepadBody
                    .transition(.opacity)
            } else {
                CoverView(settings: settings) {
                    store.reset(pageCount: settings.pageCount.rawValue)
                    withAnimation(.easeInOut(duration: 0.4)) {
                        isOpen = true
                    }
                }
                .transition(.opacity)
            }
        }
        .statusBarHidden(true)
    }

    // MARK: - Notepad Body
    private var notepadBody: some View {
        ZStack {
            Color(white: 0.93)
                .ignoresSafeArea()

            paperView
                .offset(y: isTearingComplete ? -20 : tearProgress > 0 ? -tearProgress * 10 : 0)
                .rotation3DEffect(
                    .degrees(tearProgress > 0 && !isTearingComplete ? Double(tearProgress) * -8 : 0),
                    axis: (x: 1, y: 0, z: 0),
                    anchor: .top
                )

            TearGestureOverlay(
                onTearProgress: { progress in
                    withAnimation(.interactiveSpring()) {
                        tearProgress = progress
                    }
                },
                onTearComplete: {
                    performTear()
                },
                onTearCancel: {
                    withAnimation(.spring(response: 0.3)) {
                        tearProgress = 0
                    }
                }
            )

            TearAnimationView(
                tearProgress: tearProgress,
                isTearingComplete: isTearingComplete,
                pageImage: tornPageImage
            )

            // ページインジケーター
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text("\(store.currentIndex + 1)/\(store.pageCount)")
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundColor(.gray.opacity(0.4))
                        .padding(12)
                }
            }

            if showSavedToast {
                VStack {
                    Spacer()
                    Text("写真に保存しました")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(.black.opacity(0.7)))
                        .padding(.bottom, 40)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

        }
    }

    // MARK: - Paper
    private var paperView: some View {
        GeometryReader { geo in
            ZStack {
                Rectangle()
                    .fill(.white)

                // 罫線（設定に応じて切り替え）
                gridView

                // ミシン目
                VStack {
                    Rectangle()
                        .fill(.clear)
                        .frame(height: 44)
                        .overlay(alignment: .bottom) {
                            PerforationGuide()
                                .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 5]))
                                .foregroundColor(.gray.opacity(0.25))
                                .frame(height: 1)
                        }
                    Spacer()
                }

                CanvasView(
                    store: store,
                    onSwipeForward: {
                        guard !store.isLastPage else { return false }
                        store.goToNext()
                        return true
                    },
                    onSwipeBackward: {
                        guard !store.isFirstPage else { return false }
                        store.goToPrevious()
                        return true
                    }
                )
                .padding(.top, 48)
            }
            .onAppear {
                canvasSize = geo.size
            }
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var gridView: some View {
        switch settings.gridStyle {
        case .grid:
            GridPattern(style: .grid)
                .stroke(Color(white: 0.88), lineWidth: 0.5)
        case .ruled:
            GridPattern(style: .ruled)
                .stroke(Color(white: 0.88), lineWidth: 0.5)
        case .blank:
            EmptyView()
        }
    }

    // MARK: - Tear Action
    private func performTear() {
        // canvas から直接取得（store との同期ズレを防ぐ）
        let drawing = store.liveCanvasDrawing?() ?? store.currentPage
        let hasStrokes = !drawing.strokes.isEmpty

        // store にも反映しておく
        store.pages[store.currentIndex] = drawing

        // ひらひら用の画像を先に取得
        if hasStrokes {
            tornPageImage = PhotoSaver.renderImage(drawing: drawing, canvasSize: canvasSize)
        }

        // 即座にページを破る（保存完了を待たない）
        _ = store.tearPage(at: store.currentIndex)

        withAnimation(.easeOut(duration: 0.3)) {
            isTearingComplete = true
        }

        // 写真保存は裏で非同期実行
        if hasStrokes {
            Task {
                let saved = await PhotoSaver.save(drawing: drawing, canvasSize: canvasSize)
                await MainActor.run {
                    if saved {
                        withAnimation(.spring()) { showSavedToast = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { showSavedToast = false }
                        }
                    }
                }
            }
        }

        // 全部使い切ったらカバーに戻る
        if store.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    isOpen = false
                    isTearingComplete = false
                    tearProgress = 0
                    tornPageImage = nil
                }
            }
            return
        }

        // アニメーションリセット
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation(.spring()) {
                isTearingComplete = false
                tearProgress = 0
                tornPageImage = nil
            }
        }
    }
}

// MARK: - Grid Pattern
struct GridPattern: Shape {
    let style: GridStyle
    let spacing: CGFloat = 20

    func path(in rect: CGRect) -> Path {
        var path = Path()

        switch style {
        case .grid:
            var x: CGFloat = spacing
            while x < rect.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: rect.height))
                x += spacing
            }
            var y: CGFloat = spacing
            while y < rect.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: rect.width, y: y))
                y += spacing
            }

        case .ruled:
            var y: CGFloat = spacing
            while y < rect.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: rect.width, y: y))
                y += spacing
            }

        case .blank:
            break
        }

        return path
    }
}

// MARK: - ミシン目ガイド
struct PerforationGuide: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.width, y: rect.midY))
        return path
    }
}

#Preview {
    NotepadView()
}
