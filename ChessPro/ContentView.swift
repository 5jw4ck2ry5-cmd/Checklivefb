import SwiftUI

struct ContentView: View {
    @StateObject private var vm = GameViewModel()

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.07, green: 0.09, blue: 0.13),
                                    Color(red: 0.10, green: 0.16, blue: 0.12)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    header
                    evaluationBar
                    capturedRow(byWhite: false)
                    BoardView(vm: vm)
                        .aspectRatio(1, contentMode: .fit)
                    capturedRow(byWhite: true)
                    suggestionCard
                    controls
                    settingsCard
                    moveHistory
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }

            if !vm.pendingPromotion.isEmpty {
                promotionOverlay
            }
            if vm.position.isGameOver {
                gameOverOverlay
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 4) {
            Text("♞ Cờ Vua Pro")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            HStack(spacing: 8) {
                if vm.isThinking {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.8)
                }
                Text(vm.statusText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white.opacity(0.85))
            }
            .animation(.easeInOut(duration: 0.2), value: vm.statusText)
        }
    }

    private var evaluationBar: some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color(white: 0.16))
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color(white: 0.95))
                        .frame(width: max(10, geo.size.width * vm.whiteBarFraction))
                    Rectangle()
                        .fill(Color.orange)
                        .frame(width: 2)
                        .offset(x: geo.size.width / 2 - 1)
                }
            }
            .frame(height: 14)
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.white.opacity(0.25), lineWidth: 1))

            HStack {
                Text("Đánh giá thế cờ")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
                Text(vm.evaluationText)
                    .font(.caption.weight(.bold))
                    .foregroundColor(vm.evaluationCP >= 0 ? .green : .red)
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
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
                    .font(.system(size: 19))
                    .foregroundColor(piece.color == .white ? .white : .black)
                    .shadow(color: piece.color == .white ? .black.opacity(0.7) : .white.opacity(0.45),
                            radius: 1, x: 0, y: 0.5)
            }
            Spacer()
            if byWhite, vm.materialDiff != 0 {
                Text(vm.materialDiff > 0 ? "+\(vm.materialDiff)" : "\(vm.materialDiff)")
                    .font(.caption.weight(.bold))
                    .foregroundColor(vm.materialDiff > 0 ? .green : .red)
            }
        }
        .frame(height: 22)
        .animation(.easeInOut(duration: 0.3), value: pieces.count)
    }

    private var suggestionCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Gợi ý nước đi tốt nhất", systemImage: "lightbulb.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.yellow)
                Spacer()
                Toggle("", isOn: $vm.showSuggestion)
                    .labelsHidden()
                    .tint(.green)
                    .onChange(of: vm.showSuggestion) { _ in vm.suggestionToggled() }
            }
            if vm.showSuggestion {
                if let hint = vm.hintNotation, let move = vm.hintMove,
                   let piece = vm.position.piece(at: move.from) {
                    Text("\(piece.type.glyph) \(piece.type.vietnameseName): \(squareName(move.from)) → \(squareName(move.to))  (\(hint))")
                        .font(.title3.weight(.heavy))
                        .foregroundColor(.white)
                        .transition(.opacity)
                    if vm.principalVariation.count > 1 {
                        Text("Diễn biến dự kiến: " + vm.principalVariation.joined(separator: "  "))
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.75))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text(vm.position.isGameOver ? "Ván đấu đã kết thúc." : "Đang phân tích…")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                }
            } else {
                Text("Đã tắt gợi ý tự động. Bấm “Gợi ý” khi cần xem nước tốt nhất.")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
        .animation(.easeInOut(duration: 0.3), value: vm.hintNotation)
    }

    private var controls: some View {
        HStack(spacing: 10) {
            controlButton(title: "Gợi ý", icon: "lightbulb.fill", color: .orange) {
                vm.requestHint()
            }
            controlButton(title: "Đi lại", icon: "arrow.uturn.backward", color: .blue) {
                vm.undo()
            }
            controlButton(title: "Lật bàn", icon: "arrow.up.arrow.down", color: .purple) {
                vm.toggleFlip()
            }
            controlButton(title: "Ván mới", icon: "plus.circle.fill", color: .green) {
                vm.newGame()
            }
        }
    }

    private func controlButton(title: String, icon: String, color: Color,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                Text(title)
                    .font(.caption.weight(.bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(color.opacity(0.85))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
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
                    Text("Dễ").tag(1)
                    Text("Trung bình").tag(2)
                    Text("Khó").tag(3)
                }
                .pickerStyle(.segmented)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
    }

    private var moveHistory: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Lịch sử nước đi", systemImage: "list.number")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
            if vm.movePairs.isEmpty {
                Text("Chưa có nước đi nào. Trắng đi trước!")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.6))
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                    GridItem(.flexible()), GridItem(.flexible())],
                          alignment: .leading, spacing: 6) {
                    ForEach(vm.movePairs) { pair in
                        Text("\(pair.number). \(pair.white) \(pair.black)")
                            .font(.footnote.monospaced().weight(.semibold))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.07))
                            .cornerRadius(8)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
    }

    // MARK: - Overlays

    private var promotionOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { vm.cancelPromotion() }
            VStack(spacing: 14) {
                Text("Phong cấp tốt thành:")
                    .font(.headline)
                    .foregroundColor(.white)
                HStack(spacing: 14) {
                    ForEach([PieceType.queen, .rook, .bishop, .knight], id: \.self) { type in
                        Button {
                            vm.choosePromotion(type)
                        } label: {
                            VStack(spacing: 2) {
                                Text(type.glyph)
                                    .font(.system(size: 44))
                                    .foregroundColor(vm.position.turn == .white ? .white : .black)
                                    .shadow(color: .gray, radius: 2)
                                Text(type.vietnameseName)
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.white)
                            }
                            .frame(width: 68, height: 84)
                            .background(Color.white.opacity(0.14))
                            .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
            .background(Color(white: 0.13))
            .cornerRadius(20)
            .shadow(radius: 20)
            .transition(.scale.combined(with: .opacity))
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: vm.pendingPromotion.count)
    }

    private var gameOverOverlay: some View {
        VStack {
            Spacer()
            VStack(spacing: 10) {
                Text(vm.statusText)
                    .font(.title3.weight(.heavy))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                Button {
                    vm.newGame()
                } label: {
                    Label("Chơi ván mới", systemImage: "arrow.counterclockwise")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 12)
                        .background(Color.green)
                        .cornerRadius(14)
                }
                .buttonStyle(.plain)
            }
            .padding(18)
            .background(Color.black.opacity(0.78))
            .cornerRadius(20)
            .shadow(radius: 16)
            .padding(.bottom, 28)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: vm.position.isGameOver)
    }
}

// MARK: - Board

struct BoardView: View {
    @ObservedObject var vm: GameViewModel

    private let lightSquare = Color(red: 0.933, green: 0.933, blue: 0.824)
    private let darkSquare = Color(red: 0.463, green: 0.588, blue: 0.337)

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let cell = size / 8
            ZStack {
                squares(cell: cell)
                highlights(cell: cell)
                legalDots(cell: cell)
                hintArrow(cell: cell)
                pieces(cell: cell)
                coordinates(cell: cell)
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .stroke(Color.black.opacity(0.45), lineWidth: 3))
            .shadow(color: .black.opacity(0.5), radius: 14, x: 0, y: 8)
        }
    }

    private func square(row: Int, col: Int) -> Int {
        let rank = vm.flipped ? row : 7 - row
        let file = vm.flipped ? 7 - col : col
        return squareAt(file: file, rank: rank)
    }

    private func center(of square: Int, cell: CGFloat) -> CGPoint {
        let col = vm.flipped ? 7 - fileOf(square) : fileOf(square)
        let row = vm.flipped ? rankOf(square) : 7 - rankOf(square)
        return CGPoint(x: (CGFloat(col) + 0.5) * cell,
                       y: (CGFloat(row) + 0.5) * cell)
    }

    private func squares(cell: CGFloat) -> some View {
        ZStack {
            ForEach(0..<8, id: \.self) { row in
                ForEach(0..<8, id: \.self) { col in
                    let sq = square(row: row, col: col)
                    Rectangle()
                        .fill((row + col) % 2 == 0 ? lightSquare : darkSquare)
                        .frame(width: cell, height: cell)
                        .position(x: (CGFloat(col) + 0.5) * cell,
                                  y: (CGFloat(row) + 0.5) * cell)
                        .onTapGesture { vm.tap(square: sq) }
                }
            }
        }
    }

    private func highlights(cell: CGFloat) -> some View {
        ZStack {
            if let last = vm.lastMove {
                ForEach([last.from, last.to], id: \.self) { sq in
                    Rectangle()
                        .fill(Color.yellow.opacity(0.45))
                        .frame(width: cell, height: cell)
                        .position(center(of: sq, cell: cell))
                }
            }
            if let selected = vm.selected {
                Rectangle()
                    .fill(Color.orange.opacity(0.55))
                    .frame(width: cell, height: cell)
                    .position(center(of: selected, cell: cell))
            }
            if vm.position.isInCheck(vm.position.turn),
               let king = vm.position.kingSquare(of: vm.position.turn) {
                Circle()
                    .fill(RadialGradient(colors: [.red.opacity(0.85), .red.opacity(0.15)],
                                         center: .center, startRadius: 2, endRadius: cell * 0.55))
                    .frame(width: cell, height: cell)
                    .position(center(of: king, cell: cell))
            }
            if let hint = vm.hintMove {
                ForEach([hint.from, hint.to], id: \.self) { sq in
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.orange, lineWidth: 3)
                        .frame(width: cell - 5, height: cell - 5)
                        .position(center(of: sq, cell: cell))
                }
            }
        }
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.25), value: vm.selected)
        .animation(.easeInOut(duration: 0.25), value: vm.lastMove)
    }

    private func legalDots(cell: CGFloat) -> some View {
        ZStack {
            ForEach(Array(vm.legalMovesFromSelected.enumerated()), id: \.offset) { _, move in
                let isCapture = vm.position.capturedPiece(by: move) != nil
                Group {
                    if isCapture {
                        Circle()
                            .stroke(Color.black.opacity(0.28), lineWidth: cell * 0.09)
                            .frame(width: cell * 0.92, height: cell * 0.92)
                    } else {
                        Circle()
                            .fill(Color.black.opacity(0.24))
                            .frame(width: cell * 0.30, height: cell * 0.30)
                    }
                }
                .position(center(of: move.to, cell: cell))
                .transition(.scale.combined(with: .opacity))
            }
        }
        .allowsHitTesting(false)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: vm.selected)
    }

    private func hintArrow(cell: CGFloat) -> some View {
        Group {
            if let hint = vm.hintMove {
                let start = center(of: hint.from, cell: cell)
                let end = center(of: hint.to, cell: cell)
                let angle = atan2(end.y - start.y, end.x - start.x)
                let shortenedEnd = CGPoint(x: end.x - cos(angle) * cell * 0.28,
                                           y: end.y - sin(angle) * cell * 0.28)
                ZStack {
                    Path { path in
                        path.move(to: start)
                        path.addLine(to: shortenedEnd)
                    }
                    .stroke(Color.orange.opacity(0.9),
                            style: StrokeStyle(lineWidth: cell * 0.13, lineCap: .round))
                    Path { path in
                        let tip = end
                        let left = CGPoint(x: end.x - cos(angle - 0.42) * cell * 0.42,
                                           y: end.y - sin(angle - 0.42) * cell * 0.42)
                        let right = CGPoint(x: end.x - cos(angle + 0.42) * cell * 0.42,
                                            y: end.y - sin(angle + 0.42) * cell * 0.42)
                        path.move(to: tip)
                        path.addLine(to: left)
                        path.addLine(to: right)
                        path.closeSubpath()
                    }
                    .fill(Color.orange.opacity(0.95))
                }
                .transition(.opacity)
            }
        }
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.35), value: vm.hintMove)
    }

    private func pieces(cell: CGFloat) -> some View {
        ZStack {
            ForEach(vm.position.board.compactMap { $0 }) { piece in
                if let square = vm.position.board.firstIndex(where: { $0?.id == piece.id }) {
                    Text(piece.type.glyph)
                        .font(.system(size: cell * 0.80))
                        .foregroundColor(piece.color == .white ? .white : Color(white: 0.08))
                        .shadow(color: piece.color == .white
                                ? .black.opacity(0.75) : .white.opacity(0.35),
                                radius: 1.2, x: 0, y: 1)
                        .scaleEffect(vm.selected == square ? 1.14 : 1.0)
                        .position(center(of: square, cell: cell))
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                        .zIndex(vm.lastMove?.to == square ? 2 : 1)
                }
            }
        }
        .allowsHitTesting(false)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: vm.position)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: vm.selected)
    }

    private func coordinates(cell: CGFloat) -> some View {
        ZStack {
            ForEach(0..<8, id: \.self) { index in
                let fileSquare = square(row: 7, col: index)
                Text(String(squareName(fileSquare).prefix(1)))
                    .font(.system(size: cell * 0.20, weight: .bold))
                    .foregroundColor(index % 2 == 0 ? darkSquare : lightSquare)
                    .position(x: (CGFloat(index) + 0.88) * cell, y: 7.88 * cell)
                let rankSquare = square(row: index, col: 0)
                Text(String(rankOf(rankSquare) + 1))
                    .font(.system(size: cell * 0.20, weight: .bold))
                    .foregroundColor(index % 2 == 0 ? darkSquare : lightSquare)
                    .position(x: 0.13 * cell, y: (CGFloat(index) + 0.14) * cell)
            }
        }
        .allowsHitTesting(false)
    }
}
