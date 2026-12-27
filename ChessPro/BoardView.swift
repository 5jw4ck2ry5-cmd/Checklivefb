import SwiftUI

struct BoardView: View {
    @ObservedObject var vm: GameViewModel
    let theme: BoardTheme

    @State private var pulse = false
    @State private var dashPhase: CGFloat = 0
    @State private var dragSquare: Int? = nil
    @State private var dragOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let cell = size / 8
            ZStack {
                squares(cell: cell)
                highlights(cell: cell)
                legalDots(cell: cell)
                hintArrow(cell: cell)
                captureGhost(cell: cell)
                pieces(cell: cell)
                coordinates(cell: cell)
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(LinearGradient(colors: [theme.accent, .yellow.opacity(0.8), theme.accent],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 3.5))
            .shadow(color: theme.glow, radius: pulse ? 22 : 12, x: 0, y: 8)
            .scaleEffect(vm.justMovedSquare != nil ? 1.008 : 1.0)
            .animation(.spring(response: 0.4, dampingFraction: 0.6), value: vm.justMovedSquare)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                pulse = true
            }
            withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                dashPhase = -36
            }
        }
    }

    // MARK: Geometry helpers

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

    private func squareAtPoint(_ point: CGPoint, cell: CGFloat) -> Int? {
        let col = Int(point.x / cell)
        let row = Int(point.y / cell)
        guard (0..<8).contains(col), (0..<8).contains(row) else { return nil }
        return square(row: row, col: col)
    }

    // MARK: Layers

    private func squares(cell: CGFloat) -> some View {
        ZStack {
            ForEach(0..<8, id: \.self) { row in
                ForEach(0..<8, id: \.self) { col in
                    let sq = square(row: row, col: col)
                    let isLight = (row + col) % 2 == 0
                    let base = isLight ? theme.light : theme.dark
                    Rectangle()
                        .fill(LinearGradient(colors: [base, base.opacity(0.86)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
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
                        .fill(Color.yellow.opacity(0.48))
                        .frame(width: cell, height: cell)
                        .position(center(of: sq, cell: cell))
                }
            }
            if let selected = vm.selected {
                ZStack {
                    Rectangle()
                        .fill(Color.orange.opacity(pulse ? 0.55 : 0.35))
                        .frame(width: cell, height: cell)
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.orange, lineWidth: 3.5)
                        .frame(width: cell - 4, height: cell - 4)
                        .scaleEffect(pulse ? 1.03 : 0.96)
                        .shadow(color: .orange, radius: pulse ? 9 : 3)
                }
                .position(center(of: selected, cell: cell))
                .transition(.opacity)
            }
            if vm.position.isInCheck(vm.position.turn),
               let king = vm.position.kingSquare(of: vm.position.turn) {
                Circle()
                    .fill(RadialGradient(colors: [.red.opacity(0.95), .red.opacity(0.10)],
                                         center: .center, startRadius: 2, endRadius: cell * 0.58))
                    .frame(width: cell, height: cell)
                    .scaleEffect(pulse ? 1.14 : 0.92)
                    .position(center(of: king, cell: cell))
            }
            if let hint = vm.hintMove {
                ForEach([hint.from, hint.to], id: \.self) { sq in
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.orange, lineWidth: 3)
                        .frame(width: cell - 5, height: cell - 5)
                        .scaleEffect(pulse ? 1.04 : 0.97)
                        .shadow(color: .orange.opacity(0.8), radius: pulse ? 8 : 3)
                        .position(center(of: sq, cell: cell))
                }
            }
            if let dragSquare {
                let targetPoint = CGPoint(x: center(of: dragSquare, cell: cell).x + dragOffset.width,
                                          y: center(of: dragSquare, cell: cell).y + dragOffset.height)
                if let target = squareAtPoint(targetPoint, cell: cell), target != dragSquare {
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.white, lineWidth: 3)
                        .frame(width: cell - 4, height: cell - 4)
                        .shadow(color: .white.opacity(0.8), radius: 6)
                        .position(center(of: target, cell: cell))
                }
            }
        }
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.22), value: vm.selected)
        .animation(.easeInOut(duration: 0.22), value: vm.lastMove)
        .animation(.easeInOut(duration: 0.3), value: vm.hintMove)
    }

    private func legalDots(cell: CGFloat) -> some View {
        ZStack {
            ForEach(Array(vm.legalMovesFromSelected.enumerated()), id: \.offset) { _, move in
                let isCapture = vm.position.capturedPiece(by: move) != nil
                Group {
                    if isCapture {
                        Circle()
                            .stroke(Color.red.opacity(0.75), lineWidth: cell * 0.085)
                            .frame(width: cell * 0.92, height: cell * 0.92)
                            .shadow(color: .red.opacity(0.6), radius: 4)
                    } else {
                        Circle()
                            .fill(RadialGradient(colors: [Color.black.opacity(0.38),
                                                          Color.black.opacity(0.20)],
                                                 center: .center, startRadius: 1,
                                                 endRadius: cell * 0.18))
                            .frame(width: cell * 0.32, height: cell * 0.32)
                    }
                }
                .scaleEffect(pulse ? 1.16 : 0.88)
                .position(center(of: move.to, cell: cell))
                .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
        }
        .allowsHitTesting(false)
        .animation(.spring(response: 0.32, dampingFraction: 0.68), value: vm.selected)
    }

    private func hintArrow(cell: CGFloat) -> some View {
        Group {
            if let hint = vm.hintMove {
                let start = center(of: hint.from, cell: cell)
                let end = center(of: hint.to, cell: cell)
                let angle = atan2(end.y - start.y, end.x - start.x)
                let shortenedEnd = CGPoint(x: end.x - cos(angle) * cell * 0.30,
                                           y: end.y - sin(angle) * cell * 0.30)
                ZStack {
                    Path { path in
                        path.move(to: start)
                        path.addLine(to: shortenedEnd)
                    }
                    .stroke(Color.orange.opacity(0.35),
                            style: StrokeStyle(lineWidth: cell * 0.20, lineCap: .round))
                    Path { path in
                        path.move(to: start)
                        path.addLine(to: shortenedEnd)
                    }
                    .stroke(Color.orange,
                            style: StrokeStyle(lineWidth: cell * 0.12, lineCap: .round,
                                               dash: [cell * 0.22, cell * 0.14],
                                               dashPhase: dashPhase))
                    .shadow(color: .orange.opacity(0.85), radius: 6)
                    Path { path in
                        let tip = end
                        let left = CGPoint(x: end.x - cos(angle - 0.42) * cell * 0.44,
                                           y: end.y - sin(angle - 0.42) * cell * 0.44)
                        let right = CGPoint(x: end.x - cos(angle + 0.42) * cell * 0.44,
                                            y: end.y - sin(angle + 0.42) * cell * 0.44)
                        path.move(to: tip)
                        path.addLine(to: left)
                        path.addLine(to: right)
                        path.closeSubpath()
                    }
                    .fill(Color.orange)
                    .shadow(color: .orange.opacity(0.9), radius: 7)
                }
                .transition(.opacity)
            }
        }
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.35), value: vm.hintMove)
    }

    private func captureGhost(cell: CGFloat) -> some View {
        Group {
            if let ghost = vm.capturedGhost {
                GhostView(piece: ghost.piece, cell: cell)
                    .position(center(of: ghost.square, cell: cell))
                    .id(ghost.id)
            }
        }
        .allowsHitTesting(false)
    }

    private func pieces(cell: CGFloat) -> some View {
        ZStack {
            ForEach(vm.position.board.compactMap { $0 }) { piece in
                if let square = vm.position.board.firstIndex(where: { $0?.id == piece.id }) {
                    let isDragging = dragSquare == square
                    let isSelected = vm.selected == square
                    let justMoved = vm.justMovedSquare == square
                    Text(piece.type.glyph)
                        .font(.system(size: cell * 0.84))
                        .foregroundStyle(pieceGradient(piece))
                        .shadow(color: piece.color == .white
                                ? .black.opacity(0.80) : .white.opacity(0.40),
                                radius: isDragging ? 3 : 1.4, x: 0, y: isDragging ? 7 : 1.5)
                        .shadow(color: isSelected ? .orange.opacity(0.9) : .clear,
                                radius: isSelected ? 10 : 0)
                        .frame(width: cell, height: cell)
                        .scaleEffect(isDragging ? 1.30 : (justMoved ? 1.20 : (isSelected ? 1.14 : 1.0)))
                        .rotationEffect(.degrees(isDragging ? Double(dragOffset.width) * 0.03 : 0))
                        .position(x: center(of: square, cell: cell).x + (isDragging ? dragOffset.width : 0),
                                  y: center(of: square, cell: cell).y + (isDragging ? dragOffset.height - cell * 0.12 : 0))
                        .zIndex(isDragging ? 10 : (justMoved ? 3 : 1))
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                        .gesture(dragGesture(for: square, cell: cell))
                }
            }
        }
        .animation(.spring(response: 0.62, dampingFraction: 0.76), value: vm.position)
        .animation(.spring(response: 0.30, dampingFraction: 0.65), value: vm.selected)
        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: vm.justMovedSquare)
    }

    private func pieceGradient(_ piece: Piece) -> LinearGradient {
        if piece.color == .white {
            return LinearGradient(colors: [.white, Color(white: 0.82), .white],
                                  startPoint: .top, endPoint: .bottom)
        }
        return LinearGradient(colors: [Color(white: 0.32), Color(white: 0.05), Color(white: 0.20)],
                              startPoint: .top, endPoint: .bottom)
    }

    private func dragGesture(for square: Int, cell: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if dragSquare != square {
                    dragSquare = square
                    vm.select(square: square)
                }
                dragOffset = value.translation
            }
            .onEnded { value in
                let start = center(of: square, cell: cell)
                let dropPoint = CGPoint(x: start.x + value.translation.width,
                                        y: start.y + value.translation.height)
                let target = squareAtPoint(dropPoint, cell: cell)
                withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                    dragSquare = nil
                    dragOffset = .zero
                }
                if let target {
                    if abs(value.translation.width) < 6, abs(value.translation.height) < 6 {
                        vm.tap(square: square)
                    } else {
                        vm.attemptMove(from: square, to: target)
                    }
                }
            }
    }

    private func coordinates(cell: CGFloat) -> some View {
        ZStack {
            ForEach(0..<8, id: \.self) { index in
                let fileSquare = square(row: 7, col: index)
                Text(String(squareName(fileSquare).prefix(1)))
                    .font(.system(size: cell * 0.20, weight: .heavy))
                    .foregroundColor(index % 2 == 0 ? theme.dark : theme.light)
                    .position(x: (CGFloat(index) + 0.88) * cell, y: 7.88 * cell)
                let rankSquare = square(row: index, col: 0)
                Text(String(rankOf(rankSquare) + 1))
                    .font(.system(size: cell * 0.20, weight: .heavy))
                    .foregroundColor(index % 2 == 0 ? theme.dark : theme.light)
                    .position(x: 0.13 * cell, y: (CGFloat(index) + 0.14) * cell)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Capture ghost + burst

struct GhostView: View {
    let piece: Piece
    let cell: CGFloat
    @State private var exploded = false

    var body: some View {
        ZStack {
            ForEach(0..<16, id: \.self) { index in
                let angle = Double(index) / 16.0 * 2 * Double.pi
                Circle()
                    .fill(index % 3 == 0 ? Color.yellow : (index % 3 == 1 ? Color.orange : Color.red))
                    .frame(width: cell * 0.11, height: cell * 0.11)
                    .offset(x: exploded ? cos(angle) * cell * 0.62 : 0,
                            y: exploded ? sin(angle) * cell * 0.62 : 0)
                    .opacity(exploded ? 0 : 1)
                    .scaleEffect(exploded ? 0.4 : 1.1)
            }
            Text(piece.type.glyph)
                .font(.system(size: cell * 0.84))
                .foregroundColor(.red.opacity(0.9))
                .shadow(color: .red, radius: 10)
                .scaleEffect(exploded ? 1.85 : 0.95)
                .rotationEffect(.degrees(exploded ? 38 : 0))
                .opacity(exploded ? 0 : 0.95)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.78)) { exploded = true }
        }
    }
}
