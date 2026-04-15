import SwiftUI
import UIKit

/// 上部を横になぞると「破る」ジェスチャーを検知するビュー
struct TearGestureOverlay: UIViewRepresentable {
    let tearZoneHeight: CGFloat = 60
    var onTearProgress: (CGFloat) -> Void
    var onTearComplete: () -> Void
    var onTearCancel: () -> Void

    func makeUIView(context: Context) -> PassthroughView {
        let view = PassthroughView()
        view.tearZoneHeight = tearZoneHeight
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: PassthroughView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(
            tearZoneHeight: tearZoneHeight,
            onTearProgress: onTearProgress,
            onTearComplete: onTearComplete,
            onTearCancel: onTearCancel
        )
    }

    class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let tearZoneHeight: CGFloat
        let onTearProgress: (CGFloat) -> Void
        let onTearComplete: () -> Void
        let onTearCancel: () -> Void

        private var isTearing = false
        private let feedbackGenerator = UIImpactFeedbackGenerator(style: .light)
        private var lastFeedbackProgress: CGFloat = 0

        init(tearZoneHeight: CGFloat,
             onTearProgress: @escaping (CGFloat) -> Void,
             onTearComplete: @escaping () -> Void,
             onTearCancel: @escaping () -> Void) {
            self.tearZoneHeight = tearZoneHeight
            self.onTearProgress = onTearProgress
            self.onTearComplete = onTearComplete
            self.onTearCancel = onTearCancel
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer,
                  let view = gestureRecognizer.view else { return false }

            let location = pan.location(in: view)
            let velocity = pan.velocity(in: view)

            return location.y < tearZoneHeight && abs(velocity.x) > abs(velocity.y) * 1.5
        }

        @objc func handlePan(_ pan: UIPanGestureRecognizer) {
            guard let view = pan.view else { return }

            let translation = pan.translation(in: view)
            let viewWidth = view.bounds.width
            let progress = min(abs(translation.x) / (viewWidth * 0.6), 1.0)

            switch pan.state {
            case .began:
                isTearing = true
                feedbackGenerator.prepare()
                lastFeedbackProgress = 0

            case .changed:
                onTearProgress(progress)

                let step = floor(progress * 20) / 20
                if step > lastFeedbackProgress {
                    feedbackGenerator.impactOccurred(intensity: 0.4 + progress * 0.6)
                    lastFeedbackProgress = step
                }

            case .ended:
                if progress > 0.5 {
                    let finalFeedback = UIImpactFeedbackGenerator(style: .medium)
                    finalFeedback.impactOccurred()
                    onTearComplete()
                } else {
                    onTearCancel()
                }
                isTearing = false

            case .cancelled, .failed:
                onTearCancel()
                isTearing = false

            default:
                break
            }
        }
    }
}

/// 上部のtearZone以外のタッチを下に通すビュー
class PassthroughView: UIView {
    var tearZoneHeight: CGFloat = 60

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if point.y < tearZoneHeight {
            return super.hitTest(point, with: event)
        }
        return nil
    }
}
