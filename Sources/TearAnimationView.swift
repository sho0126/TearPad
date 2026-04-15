import SwiftUI

struct TearAnimationView: View {
    let tearProgress: CGFloat
    let isTearingComplete: Bool
    let pageImage: UIImage?

    @State private var flyAway = false

    var body: some View {
        ZStack {
            // スワイプ中：ミシン目が走る + 紙が浮き上がる演出
            if tearProgress > 0 && !isTearingComplete {
                // 赤いミシン目ライン
                GeometryReader { geo in
                    PerforationLine(progress: tearProgress)
                        .stroke(style: StrokeStyle(lineWidth: 2.5, dash: [6, 4]))
                        .foregroundColor(.red.opacity(0.5 + tearProgress * 0.5))
                        .frame(height: 3)
                        .position(x: geo.size.width / 2, y: 44)

                    // 進行度バーの影
                    PerforationLine(progress: tearProgress)
                        .stroke(style: StrokeStyle(lineWidth: 1))
                        .foregroundColor(.black.opacity(0.15))
                        .frame(height: 1)
                        .position(x: geo.size.width / 2, y: 46)
                }

                // 画面全体に軽いオーバーレイ（破れそうな緊張感）
                Color.red.opacity(Double(tearProgress) * 0.03)
                    .ignoresSafeArea()
            }

            // 破れた後：紙が上にカールして飛んでいく
            if isTearingComplete, let image = pageImage {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: UIScreen.main.bounds.width * 0.7)
                    .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
                    .rotation3DEffect(
                        .degrees(flyAway ? -120 : 0),
                        axis: (x: 1, y: 0.1, z: 0),
                        anchor: .top,
                        perspective: 0.4
                    )
                    .offset(y: flyAway ? -600 : 0)
                    .scaleEffect(flyAway ? 0.3 : 0.9)
                    .opacity(flyAway ? 0 : 1)
                    .onAppear {
                        flyAway = false
                        withAnimation(.easeIn(duration: 0.7)) {
                            flyAway = true
                        }
                    }
                    .onDisappear {
                        flyAway = false
                    }
            }
        }
        .allowsHitTesting(false)
    }
}

/// ミシン目の進行ライン
struct PerforationLine: Shape {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.width * progress, y: rect.midY))
        return path
    }
}
