import UIKit
import PencilKit
import Photos

enum PhotoSaver {
    static func save(drawing: PKDrawing, canvasSize: CGSize) async -> Bool {
        guard !drawing.strokes.isEmpty else { return true }

        let image = renderImage(drawing: drawing, canvasSize: canvasSize)

        return await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                guard status == .authorized || status == .limited else {
                    continuation.resume(returning: false)
                    return
                }

                PHPhotoLibrary.shared().performChanges {
                    let request = PHAssetCreationRequest.forAsset()
                    if let data = image.pngData() {
                        request.addResource(with: .photo, data: data, options: nil)
                    }
                } completionHandler: { success, _ in
                    continuation.resume(returning: success)
                }
            }
        }
    }

    /// 白背景 + 描画を合成した画像を生成
    static func renderImage(drawing: PKDrawing, canvasSize: CGSize) -> UIImage {
        let scale: CGFloat = 2.0
        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        return renderer.image { ctx in
            // 白背景を描画
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvasSize))
            // PencilKit の描画を重ねる
            let drawingImage = drawing.image(from: CGRect(origin: .zero, size: canvasSize), scale: scale)
            drawingImage.draw(in: CGRect(origin: .zero, size: canvasSize))
        }
    }
}
