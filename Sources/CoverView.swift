import SwiftUI

struct CoverView: View {
    @ObservedObject var settings: PadSettings
    var onOpen: () -> Void

    @State private var showSettings = false

    // ロディア風オレンジ
    private let coverOrange = Color(red: 0.94, green: 0.50, blue: 0.08)
    private let coverOrangeDark = Color(red: 0.82, green: 0.40, blue: 0.04)

    var body: some View {
        ZStack {
            coverSurface
                .onTapGesture {
                    if showSettings {
                        withAnimation(.spring(response: 0.35)) {
                            showSettings = false
                        }
                    } else {
                        onOpen()
                    }
                }
                .onLongPressGesture(minimumDuration: 0.5) {
                    withAnimation(.spring(response: 0.35)) {
                        showSettings.toggle()
                    }
                    let feedback = UIImpactFeedbackGenerator(style: .medium)
                    feedback.impactOccurred()
                }

            if showSettings {
                settingsPanel
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
    }

    // MARK: - Cover
    private var coverSurface: some View {
        ZStack {
            // オレンジのカバー
            coverOrange
                .ignoresSafeArea()

            // 微妙なグラデーション（質感）
            LinearGradient(
                colors: [.clear, .black.opacity(0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                    .frame(height: 80)

                // 上部の白い方眼エリア（ロディア風ラベル）
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(.white)

                    // 方眼模様
                    GridPreviewPattern()
                        .stroke(Color(white: 0.90), lineWidth: 0.5)
                        .clipShape(RoundedRectangle(cornerRadius: 4))

                    // タイトル
                    VStack(spacing: 6) {
                        // No. 表記
                        Text("N°")
                            .font(.system(size: 12, weight: .light, design: .serif))
                            .foregroundColor(.gray.opacity(0.5))

                        Text("Tearpad")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(coverOrangeDark)
                            .tracking(3)

                        // 罫線スタイル表示
                        Text(settings.gridStyle.rawValue.uppercased())
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.gray.opacity(0.4))
                            .tracking(4)
                    }
                }
                .frame(width: 200, height: 120)
                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)

                Spacer()

                // 下部のページ数表記
                Text("\(settings.pageCount.rawValue) SHEETS")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.6))
                    .tracking(3)
                    .padding(.bottom, 50)
            }

            // 左上にさりげないツリーマーク的なもの
            VStack {
                HStack {
                    treeIcon
                        .padding(.leading, 24)
                        .padding(.top, 24)
                    Spacer()
                }
                Spacer()
            }
        }
    }

    // ツリーアイコン（シンプルな幾何学）
    private var treeIcon: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height

            // 三角形（木）
            var tree = Path()
            tree.move(to: CGPoint(x: w * 0.5, y: 0))
            tree.addLine(to: CGPoint(x: w, y: h * 0.7))
            tree.addLine(to: CGPoint(x: 0, y: h * 0.7))
            tree.closeSubpath()
            context.fill(tree, with: .color(.white.opacity(0.25)))

            // 幹
            var trunk = Path()
            trunk.addRect(CGRect(x: w * 0.4, y: h * 0.7, width: w * 0.2, height: h * 0.3))
            context.fill(trunk, with: .color(.white.opacity(0.25)))
        }
        .frame(width: 16, height: 22)
    }

    // MARK: - Settings
    private var settingsPanel: some View {
        VStack(spacing: 32) {
            VStack(spacing: 12) {
                Text("罫線")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                    .tracking(2)

                HStack(spacing: 16) {
                    ForEach(GridStyle.allCases, id: \.self) { style in
                        gridStyleButton(style)
                    }
                }
            }

            VStack(spacing: 12) {
                Text("ページ")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                    .tracking(2)

                HStack(spacing: 16) {
                    ForEach(PageCount.allCases, id: \.self) { count in
                        pageCountButton(count)
                    }
                }
            }
        }
        .padding(40)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.black.opacity(0.6))
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
        )
    }

    private func gridStyleButton(_ style: GridStyle) -> some View {
        let isSelected = settings.gridStyle == style
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                settings.gridStyle = style
            }
        } label: {
            VStack(spacing: 8) {
                gridPreview(style)
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isSelected ? .white : .white.opacity(0.2), lineWidth: isSelected ? 2 : 0.5)
                    )

                Text(style.rawValue)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.5))
            }
        }
    }

    private func gridPreview(_ style: GridStyle) -> some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))

            let lineColor = Color(white: 0.82)
            let spacing: CGFloat = 8

            switch style {
            case .grid:
                for i in 1..<Int(size.width / spacing) {
                    let x = CGFloat(i) * spacing
                    var vPath = Path()
                    vPath.move(to: CGPoint(x: x, y: 0))
                    vPath.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(vPath, with: .color(lineColor), lineWidth: 0.5)
                }
                for i in 1..<Int(size.height / spacing) {
                    let y = CGFloat(i) * spacing
                    var hPath = Path()
                    hPath.move(to: CGPoint(x: 0, y: y))
                    hPath.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(hPath, with: .color(lineColor), lineWidth: 0.5)
                }
            case .ruled:
                for i in 1..<Int(size.height / spacing) {
                    let y = CGFloat(i) * spacing
                    var hPath = Path()
                    hPath.move(to: CGPoint(x: 0, y: y))
                    hPath.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(hPath, with: .color(lineColor), lineWidth: 0.5)
                }
            case .blank:
                break
            }
        }
    }

    private func pageCountButton(_ count: PageCount) -> some View {
        let isSelected = settings.pageCount == count
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                settings.pageCount = count
            }
        } label: {
            Text(count.label)
                .font(.system(size: 16, weight: isSelected ? .semibold : .regular, design: .monospaced))
                .foregroundColor(isSelected ? .white : .white.opacity(0.4))
                .frame(width: 56, height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? .white.opacity(0.15) : .clear)
                )
        }
    }
}

// カバー上のラベル用方眼
struct GridPreviewPattern: Shape {
    let spacing: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()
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
        return path
    }
}
