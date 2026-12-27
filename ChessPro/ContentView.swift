import SwiftUI

// MARK: - Theme

struct BoardTheme {
    let name: String
    let light: Color
    let dark: Color
    let accent: Color
    let glow: Color

    static let all: [BoardTheme] = [
        BoardTheme(name: "Xanh lá",
                   light: Color(red: 0.933, green: 0.933, blue: 0.824),
                   dark: Color(red: 0.463, green: 0.588, blue: 0.337),
                   accent: .green, glow: Color.green.opacity(0.55)),
        BoardTheme(name: "Gỗ",
                   light: Color(red: 0.941, green: 0.851, blue: 0.710),
                   dark: Color(red: 0.710, green: 0.533, blue: 0.388),
                   accent: .orange, glow: Color.orange.opacity(0.55)),
        BoardTheme(name: "Đại dương",
                   light: Color(red: 0.871, green: 0.918, blue: 0.961),
                   dark: Color(red: 0.322, green: 0.529, blue: 0.741),
                   accent: .cyan, glow: Color.cyan.opacity(0.55)),
        BoardTheme(name: "Neon",
                   light: Color(red: 0.780, green: 0.729, blue: 0.910),
                   dark: Color(red: 0.373, green: 0.169, blue: 0.639),
                   accent: .purple, glow: Color.purple.opacity(0.65))
    ]
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .brightness(configuration.isPressed ? -0.08 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Main view

struct ContentView: View {
    @StateObject private var vm = GameViewModel()
    @AppStorage("boardTheme") private var themeIndex = 0
    @State private var appeared = false
    @State private var pulse = false

    private var theme: BoardTheme {
        BoardTheme.all[min(max(themeIndex, 0), BoardTheme.all.count - 1)]
    }

    var body: some View {
        ZStack {
            AnimatedBackground(accent: theme.accent)

            ScrollView {
                VStack(spacing: 14) {
                    header.entrance(appeared, delay: 0.00)
                    evaluationBar.entrance(appeared, delay: 0.08)
                    capturedRow(byWhite: false).entrance(appeared, delay: 0.14)
                    BoardView(vm: vm, theme: theme)
                        .aspectRatio(1, contentMode: .fit)
                        .entrance(appeared, delay: 0.20)
                    capturedRow(byWhite: true).entrance(appeared, delay: 0.26)
                    suggestionCard.entrance(appeared, delay: 0.32)
                    controls.entrance(appeared, delay: 0.38)
                    settingsCard.entrance(appeared, delay: 0.44)
                    moveHistory.entrance(appeared, delay: 0.50)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }

            if vm.confettiTrigger > 0 {
                ConfettiView(trigger: vm.confettiTrigger)
                    .allowsHitTesting(false)
            }
            if !vm.pendingPromotion.isEmpty {
                promotionOverlay
            }
            if vm.position.isGameOver {
                gameOverOverlay
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85)) { appeared = true }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    // MARK: Sections

    private var header: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                Text("♞")
                    .font(.system(size: 38))
                    .foregroundStyle(LinearGradient(colors: [.yellow, .orange],
                                                    startPoint: .top, endPoint: .bottom))
                    .shadow(color: .orange.opacity(0.7), radius: pulse ? 12 : 4)
                    .offset(y: pulse ? -4 : 2)
                    .rotationEffect(.degrees(pulse ? -6 : 6))
                Text("Cờ Vua Pro")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, theme.accent.opacity(0.9)],
                                                    startPoint: .top, endPoint: .bottom))
                    .shadow(color: theme.glow, radius: 10)
            }
            HStack(spacing: 8) {
                Circle()
                    .fill(vm.position.turn == .white ? Color.white : Color.black)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
                    .scaleEffect(pulse ? 1.25 : 0.9)
                if vm.isThinking {
                    ProgressView().tint(.white).scaleEffect(0.8)
                }
                Text(vm.statusText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white.opacity(0.9))
            }
            .animation(.easeInOut(duration: 0.25), value: vm.statusText)
        }
    }

    private var evaluationBar: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LinearGradient(colors: [Color(white: 0.10), Color(white: 0.22)],
                                             startPoint: .leading, endPoint: .trailing))
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LinearGradient(colors: [Color(white: 0.85), .white, Color(white: 0.92)],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(12, geo.size.width * vm.whiteBarFraction))
                        .shadow(color: .white.opacity(0.45), radius: 5)
                    // Shimmer sweep
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LinearGradient(colors: [.clear, Color.white.opacity(0.35), .clear],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: 70)
                        .offset(x: pulse ? geo.size.width - 40 : -80)
                    Rectangle()
                        .fill(Color.orange)
                        .frame(width: 2.5)
                        .offset(x: geo.size.width / 2 - 1)
                        .shadow(color: .orange, radius: 3)
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(height: 16)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.3), lineWidth: 1))
            .animation(.spring(response: 0.7, dampingFraction: 0.85), value: vm.whiteBarFraction)

            HStack {
                Label("Đánh giá thế cờ", systemImage: "chart.bar.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.65))
                Spacer()
                Text(vm.evaluationText)
                    .font(.caption.weight(.heavy))
                    .foregroundColor(vm.evaluationCP >= 0 ? .green : .red)
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.3), value: vm.evaluationCP)
            }
        }
        .glassCard()
    }

    private func capturedRow(byWhite: Bool) -> some View {
        let pieces = byWhite ? vm.capturedByWhite : vm.capturedByBlack
        return HStack(spacing: 1) {
            Text(byWhite ? "Trắng ăn:" : "Đen ăn:")
                .font(.caption2.weight(.semibold))
                .foregroundColor(.white.opacity(0.55))
                .frame(width: 58, alignment: .leading)
            ForEach(pieces) { piece in
                Text(piece.type.glyph)
                    .font(.system(size: 20))
                    .foregroundColor(piece.color == .white ? .white : .black)
                    .shadow(color: piece.color == .white ? .black.opacity(0.7) : .white.opacity(0.5),
                            radius: 1, x: 0, y: 0.5)
                    .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
            Spacer()
            if byWhite, vm.materialDiff != 0 {
                Text(vm.materialDiff > 0 ? "+\(vm.materialDiff)" : "\(vm.materialDiff)")
                    .font(.caption.weight(.heavy))
                    .foregroundColor(vm.materialDiff > 0 ? .green : .red)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.white.opacity(0.12)))
            }
        }
        .frame(height: 24)
        .animation(.spring(response: 0.45, dampingFraction: 0.7), value: pieces.count)
    }

    private var suggestionCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Gợi ý nước đi tốt nhất", systemImage: "lightbulb.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.yellow)
                    .shadow(color: .yellow.opacity(pulse ? 0.9 : 0.3), radius: pulse ? 8 : 2)
                Spacer()
                Toggle("", isOn: $vm.showSuggestion)
                    .labelsHidden()
                    .tint(.green)
                    .onChange(of: vm.showSuggestion) { _ in vm.suggestionToggled() }
            }
            if vm.showSuggestion {
                if let hint = vm.hintNotation, let move = vm.hintMove,
                   let piece = vm.position.piece(at: move.from) {
                    HStack(spacing: 8) {
                        Text(piece.type.glyph)
                            .font(.system(size: 34))
                            .foregroundColor(piece.color == .white ? .white : .black)
                            .shadow(color: .orange.opacity(0.8), radius: 6)
                            .scaleEffect(pulse ? 1.12 : 0.96)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(piece.type.vietnameseName): \(squareName(move.from)) → \(squareName(move.to))  (\(hint))")
                                .font(.title3.weight(.heavy))
                                .foregroundColor(.white)
                            if vm.principalVariation.count > 1 {
                                Text("Diễn biến: " + vm.principalVariation.joined(separator: "  "))
                                    .font(.footnote)
                                    .foregroundColor(.white.opacity(0.75))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .leading)))
                } else {
                    HStack(spacing: 8) {
                        ProgressView().tint(.yellow).scaleEffect(0.85)
                        Text(vm.position.isGameOver ? "Ván đấu đã kết thúc." : "Đang phân tích thế cờ…")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.75))
                    }
                }
            } else {
                Text("Đã tắt gợi ý tự động. Bấm “Gợi ý” khi cần xem nước tốt nhất.")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(glow: Color.yellow.opacity(0.18))
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: vm.hintNotation)
    }

    private var controls: some View {
        HStack(spacing: 10) {
            controlButton(title: "Gợi ý", icon: "lightbulb.fill", colors: [.orange, .red]) {
                vm.requestHint()
            }
            controlButton(title: "Đi lại", icon: "arrow.uturn.backward", colors: [.blue, .indigo]) {
                vm.undo()
            }
            controlButton(title: "Lật bàn", icon: "arrow.up.arrow.down", colors: [.purple, .pink]) {
                vm.toggleFlip()
            }
            controlButton(title: "Ván mới", icon: "plus.circle.fill", colors: [.green, .teal]) {
                vm.newGame()
            }
        }
    }

    private func controlButton(title: String, icon: String, colors: [Color],
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .bold))
                Text(title)
                    .font(.caption.weight(.bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .cornerRadius(14)
            .shadow(color: colors.first?.opacity(0.55) ?? .clear, radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableButtonStyle())
    }

    private var settingsCard: some View {
        VStack(spacing: 10) {
            Picker("Chế độ", selection: $vm.playAgainstAI) {
                Text("Đấu với máy").tag(true)
                Text("2 người chơi").tag(false)
            }
            .pickerStyle(.segmented)
            .onChange(of: vm.playAgainstAI) { _ in vm.newGame() }

            if vm.playAgainstAI {
                Picker("Độ khó", selection: $vm.difficulty) {
                    Text("😊 Dễ").tag(1)
                    Text("😐 Trung bình").tag(2)
                    Text("😈 Khó").tag(3)
                }
                .pickerStyle(.segmented)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            HStack(spacing: 10) {
                Text("Bàn cờ:")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white.opacity(0.7))
                ForEach(Array(BoardTheme.all.enumerated()), id: \.offset) { index, item in
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
                            themeIndex = index
                        }
                    } label: {
                        ZStack {
                            HStack(spacing: 0) {
                                Rectangle().fill(item.light)
                                Rectangle().fill(item.dark)
                            }
                            .frame(width: 44, height: 30)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            if themeIndex == index {
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.white, lineWidth: 2.5)
                                    .frame(width: 44, height: 30)
                                    .shadow(color: item.glow, radius: 7)
                            }
                        }
                        .scaleEffect(themeIndex == index ? 1.14 : 1.0)
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel(item.name)
                }
                Spacer()
                Text(theme.name)
                    .font(.caption.weight(.bold))
                    .foregroundColor(theme.accent)
            }
        }
        .glassCard()
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: vm.playAgainstAI)
    }

    private var moveHistory: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Lịch sử nước đi", systemImage: "list.number")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
            if vm.movePairs.isEmpty {
                Text("Chưa có nước đi nào. Trắng đi trước — chạm hoặc kéo quân để đi!")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.65))
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                    GridItem(.flexible()), GridItem(.flexible())],
                          alignment: .leading, spacing: 6) {
                    ForEach(vm.movePairs) { pair in
                        Text("\(pair.number). \(pair.white) \(pair.black)")
                            .font(.footnote.monospaced().weight(.semibold))
                            .foregroundColor(.white.opacity(0.92))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white.opacity(pair.number == vm.movePairs.last?.number ? 0.20 : 0.07)))
                            .overlay(RoundedRectangle(cornerRadius: 8)
                                .stroke(theme.accent.opacity(pair.number == vm.movePairs.last?.number ? 0.8 : 0),
                                        lineWidth: 1))
                            .transition(.scale(scale: 0.7).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.45, dampingFraction: 0.75), value: vm.movePairs.count)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    // MARK: Overlays

    private var promotionOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
                .onTapGesture { vm.cancelPromotion() }
            VStack(spacing: 16) {
                Text("✨ Phong cấp tốt thành ✨")
                    .font(.headline.weight(.heavy))
                    .foregroundColor(.white)
                HStack(spacing: 14) {
                    ForEach(Array([PieceType.queen, .rook, .bishop, .knight].enumerated()),
                            id: \.offset) { index, type in
                        Button {
                            vm.choosePromotion(type)
                        } label: {
                            VStack(spacing: 2) {
                                Text(type.glyph)
                                    .font(.system(size: 46))
                                    .foregroundColor(vm.position.turn == .white ? .white : .black)
                                    .shadow(color: .yellow.opacity(0.8), radius: 7)
                                Text(type.vietnameseName)
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.white)
                            }
                            .frame(width: 70, height: 88)
                            .background(LinearGradient(colors: [Color.white.opacity(0.22),
                                                                Color.white.opacity(0.07)],
                                                       startPoint: .top, endPoint: .bottom))
                            .cornerRadius(16)
                            .overlay(RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.yellow.opacity(0.55), lineWidth: 1.5))
                        }
                        .buttonStyle(PressableButtonStyle())
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                        .animation(.spring(response: 0.45, dampingFraction: 0.65)
                            .delay(Double(index) * 0.07), value: vm.pendingPromotion.count)
                    }
                }
            }
            .padding(22)
            .background(.ultraThinMaterial)
            .cornerRadius(24)
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.25), lineWidth: 1))
            .shadow(color: .yellow.opacity(0.35), radius: 26)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: vm.pendingPromotion.count)
    }

    private var gameOverOverlay: some View {
        VStack {
            Spacer()
            VStack(spacing: 12) {
                Text(vm.statusText)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(LinearGradient(colors: [.yellow, .orange],
                                                    startPoint: .leading, endPoint: .trailing))
                    .multilineTextAlignment(.center)
                    .scaleEffect(pulse ? 1.05 : 0.98)
                Button {
                    vm.newGame()
                } label: {
                    Label("Chơi ván mới", systemImage: "arrow.counterclockwise")
                        .font(.headline.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 13)
                        .background(LinearGradient(colors: [.green, .teal],
                                                   startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(16)
                        .shadow(color: .green.opacity(0.6), radius: 12, y: 5)
                }
                .buttonStyle(PressableButtonStyle())
            }
            .padding(20)
            .background(.ultraThinMaterial)
            .cornerRadius(24)
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(Color.yellow.opacity(0.5), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.55), radius: 20, y: 10)
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: vm.position.isGameOver)
    }
}

// MARK: - View helpers

extension View {
    func glassCard(glow: Color = Color.white.opacity(0.10)) -> some View {
        self
            .padding(12)
            .background(.ultraThinMaterial)
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16)
                .stroke(LinearGradient(colors: [Color.white.opacity(0.35), Color.white.opacity(0.05)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1))
            .shadow(color: glow, radius: 12, y: 4)
    }

    func entrance(_ appeared: Bool, delay: Double) -> some View {
        self
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 26)
            .scaleEffect(appeared ? 1 : 0.96)
            .animation(.spring(response: 0.65, dampingFraction: 0.85).delay(delay), value: appeared)
    }
}

// MARK: - Animated background

struct AnimatedBackground: View {
    let accent: Color
    private let glyphs: [(String, CGFloat, CGFloat, CGFloat, Double)] = [
        ("♞", 0.10, 0.14, 74, 0.0), ("♜", 0.88, 0.10, 62, 1.3),
        ("♛", 0.82, 0.42, 88, 2.6), ("♝", 0.06, 0.55, 58, 0.7),
        ("♟", 0.16, 0.86, 66, 1.9), ("♚", 0.90, 0.82, 80, 3.4),
        ("♞", 0.55, 0.06, 46, 2.1), ("♟", 0.45, 0.94, 52, 0.4)
    ]

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                ZStack {
                    LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.11),
                                            Color(red: 0.08, green: 0.13, blue: 0.10),
                                            Color(red: 0.10, green: 0.07, blue: 0.16)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Circle()
                        .fill(accent.opacity(0.34))
                        .frame(width: 340, height: 340)
                        .blur(radius: 85)
                        .position(x: geo.size.width * (0.22 + 0.10 * sin(t * 0.24)),
                                  y: geo.size.height * (0.18 + 0.07 * cos(t * 0.19)))
                    Circle()
                        .fill(Color.purple.opacity(0.30))
                        .frame(width: 300, height: 300)
                        .blur(radius: 90)
                        .position(x: geo.size.width * (0.85 + 0.08 * cos(t * 0.21)),
                                  y: geo.size.height * (0.72 + 0.09 * sin(t * 0.17)))
                    Circle()
                        .fill(Color.orange.opacity(0.20))
                        .frame(width: 240, height: 240)
                        .blur(radius: 80)
                        .position(x: geo.size.width * (0.55 + 0.12 * sin(t * 0.15 + 2)),
                                  y: geo.size.height * (0.45 + 0.10 * cos(t * 0.13)))
                    ForEach(Array(glyphs.enumerated()), id: \.offset) { _, item in
                        Text(item.0)
                            .font(.system(size: item.3))
                            .foregroundColor(.white.opacity(0.055))
                            .rotationEffect(.degrees(sin(t * 0.5 + item.4) * 10))
                            .position(x: geo.size.width * item.1,
                                      y: geo.size.height * item.2 + sin(t * 0.7 + item.4) * 14)
                    }
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Confetti

struct ConfettiView: View {
    let trigger: Int
    @State private var progress: CGFloat = 0

    private struct Particle {
        let x: CGFloat
        let size: CGFloat
        let color: Color
        let sway: Double
        let spin: Double
        let delay: Double
        let round: Bool
    }

    private var particles: [Particle] {
        var rng = SeededGenerator(seed: UInt64(trigger) &* 2654435761 &+ 97)
        let colors: [Color] = [.yellow, .orange, .green, .cyan, .pink, .purple, .white]
        return (0..<90).map { _ in
            Particle(x: CGFloat(rng.nextDouble()),
                     size: CGFloat(6 + rng.nextDouble() * 8),
                     color: colors[Int(rng.nextDouble() * Double(colors.count)) % colors.count],
                     sway: 14 + rng.nextDouble() * 42,
                     spin: 260 + rng.nextDouble() * 560,
                     delay: rng.nextDouble() * 0.22,
                     round: rng.nextDouble() > 0.5)
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(Array(particles.enumerated()), id: \.offset) { _, p in
                    let local = min(max((progress - p.delay) / (1 - p.delay), 0), 1)
                    Group {
                        if p.round {
                            Circle().fill(p.color)
                        } else {
                            RoundedRectangle(cornerRadius: 2).fill(p.color)
                        }
                    }
                    .frame(width: p.size, height: p.size * (p.round ? 1 : 0.55))
                    .rotationEffect(.degrees(Double(local) * p.spin))
                    .position(x: geo.size.width * p.x + sin(Double(local) * 6 + p.sway) * p.sway * 0.5,
                              y: -30 + local * (geo.size.height + 80))
                    .opacity(local <= 0 ? 0 : 1 - Double(local) * 0.85)
                }
            }
        }
        .id(trigger)
        .onAppear {
            progress = 0
            withAnimation(.easeOut(duration: 2.6)) { progress = 1 }
        }
    }
}

struct SeededGenerator {
    var state: UInt64
    mutating func nextDouble() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double((state >> 33) % 100_000) / 100_000.0
    }
}
