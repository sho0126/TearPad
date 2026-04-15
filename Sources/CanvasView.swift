import SwiftUI
import PencilKit

struct CanvasView: UIViewRepresentable {
    @ObservedObject var store: PageStore
    var onSwipeForward: () -> Bool = { false }
    var onSwipeBackward: () -> Bool = { false }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .clear
        container.clipsToBounds = true

        let canvas = PKCanvasView()
        canvas.drawing = store.currentPage
        canvas.tool = PKInkingTool(.pen, color: .darkGray, width: 3)
        canvas.drawingPolicy = .pencilOnly
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.delegate = context.coordinator
        canvas.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(canvas)

        NSLayoutConstraint.activate([
            canvas.topAnchor.constraint(equalTo: container.topAnchor),
            canvas.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            canvas.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePageSwipe(_:)))
        pan.delegate = context.coordinator
        pan.allowedTouchTypes = [UITouch.TouchType.direct.rawValue as NSNumber]
        canvas.addGestureRecognizer(pan)

        let toolPicker = PKToolPicker()
        toolPicker.setVisible(true, forFirstResponder: canvas)
        toolPicker.addObserver(canvas)
        context.coordinator.toolPicker = toolPicker
        context.coordinator.canvas = canvas
        context.coordinator.container = container
        context.coordinator.store = store

        // NotepadView から canvas の描画を直接取れるようにする
        store.liveCanvasDrawing = { [weak canvas] in
            canvas?.drawing ?? PKDrawing()
        }

        DispatchQueue.main.async {
            canvas.becomeFirstResponder()
        }

        return container
    }

    func updateUIView(_ container: UIView, context: Context) {
        let coord = context.coordinator
        coord.store = store
        coord.onSwipeForward = onSwipeForward
        coord.onSwipeBackward = onSwipeBackward

        guard let canvas = coord.canvas else { return }

        let needsSync = coord.lastSyncedIndex != store.currentIndex
            || coord.lastSyncedVersion != store.version

        if !coord.isAnimating && needsSync {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            coord.isUpdating = true
            canvas.drawing = store.currentPage
            coord.isUpdating = false
            CATransaction.commit()
            coord.lastSyncedIndex = store.currentIndex
            coord.lastSyncedVersion = store.version
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store, onSwipeForward: onSwipeForward, onSwipeBackward: onSwipeBackward)
    }

    class Coordinator: NSObject, PKCanvasViewDelegate, UIGestureRecognizerDelegate {
        var store: PageStore
        var toolPicker: PKToolPicker?
        var isUpdating = false
        var isAnimating = false
        var lastSyncedIndex: Int = 0
        var lastSyncedVersion: Int = 0
        var onSwipeForward: () -> Bool
        var onSwipeBackward: () -> Bool
        weak var canvas: PKCanvasView?
        weak var container: UIView?

        init(store: PageStore, onSwipeForward: @escaping () -> Bool, onSwipeBackward: @escaping () -> Bool) {
            self.store = store
            self.onSwipeForward = onSwipeForward
            self.onSwipeBackward = onSwipeBackward
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            guard !isUpdating && !isAnimating else { return }
            store.pages[store.currentIndex] = canvasView.drawing
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > 100 || abs(velocity.y) > 100
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            return false
        }

        @objc func handlePageSwipe(_ pan: UIPanGestureRecognizer) {
            guard pan.state == .ended else { return }
            guard !isAnimating else { return }

            let translation = pan.translation(in: pan.view)

            let horizontalSwipe = abs(translation.x) > 50
            let verticalSwipe = abs(translation.y) > 50
            guard horizontalSwipe || verticalSwipe else { return }

            let goingForward: Bool
            if abs(translation.x) > abs(translation.y) {
                goingForward = translation.x < 0
            } else {
                goingForward = translation.y < 0
            }

            performPageCurl(forward: goingForward)
        }

        private func performPageCurl(forward: Bool) {
            guard let canvas = canvas, let container = container else { return }

            // 1. 現在の描画を store に保存
            store.pages[store.currentIndex] = canvas.drawing

            // 2. 先にフラグを立てて updateUIView による書き換えをブロック
            isAnimating = true

            // 3. ページ遷移
            let success = forward ? onSwipeForward() : onSwipeBackward()
            guard success else {
                isAnimating = false
                return
            }

            lastSyncedIndex = store.currentIndex
            lastSyncedVersion = store.version

            // 4. 新しいページの描画
            let newDrawing = store.currentPage

            // 4. transitionCurlUp/Down（上綴じメモ帳）
            //    UIView.transition がスナップショットを撮る → ブロック内で描画変更 → カールアニメーション
            let transition: UIView.AnimationOptions = forward
                ? .transitionCurlUp      // 下から上にめくれる（次ページ）
                : .transitionCurlDown    // 上から下にめくれる（前ページ）

            UIView.transition(with: container, duration: 0.5, options: [transition, .allowAnimatedContent]) {
                // PKCanvasView の内部アニメーションを無効化（ストロークの補間を防ぐ）
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                self.isUpdating = true
                canvas.drawing = newDrawing
                self.isUpdating = false
                CATransaction.commit()
            } completion: { _ in
                self.isAnimating = false
            }
        }
    }
}
