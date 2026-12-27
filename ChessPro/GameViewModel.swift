import AudioToolbox
import Foundation
import SwiftUI
import UIKit

struct GhostPiece: Identifiable {
    let id = UUID()
    let piece: Piece
    let square: Int
}

struct MovePair: Identifiable {
    let number: Int
    let white: String
    let black: String
    var id: Int { number }
}

struct HistoryEntry: Identifiable {
    let id = UUID()
    let positionBefore: Position
    let move: Move
    let notation: String
    let captured: Piece?
}

@MainActor
final class GameViewModel: ObservableObject {
    @Published var position: Position = .initial()
    @Published var selected: Int? = nil
    @Published var history: [HistoryEntry] = []
    @Published var lastMove: Move? = nil
    @Published var hintMove: Move? = nil
    @Published var hintNotation: String? = nil
    @Published var principalVariation: [String] = []
    @Published var evaluationCP: Int = 0
    @Published var mateIn: Int? = nil
    @Published var isThinking = false
    @Published var flipped = false
    @Published var playAgainstAI = true
    @Published var difficulty = 2 // 1 = Dễ, 2 = Trung bình, 3 = Khó
    @Published var showSuggestion = true
    @Published var pendingPromotion: [Move] = []
    @Published var capturedGhost: GhostPiece? = nil
    @Published var justMovedSquare: Int? = nil
    @Published var confettiTrigger = 0
    @Published var moveCount = 0

    let playerColor: ChessColor = .white
    private var analysisGeneration = 0

    init() {
        refreshAnalysis()
    }

    var legalMovesFromSelected: [Move] {
        guard let selected else { return [] }
        return position.legalMoves(from: selected)
    }

    var statusText: String {
        switch position.status {
        case .checkmate(let winner):
            return "Chiếu hết! \(winner.name) thắng 🏆"
        case .stalemate:
            return "Hết nước đi — Hòa 🤝"
        case .draw:
            return "Hòa 🤝"
        case .check:
            return "\(position.turn.name) đang bị chiếu!"
        case .playing:
            if isThinking { return "Máy đang nghĩ…" }
            if playAgainstAI {
                return position.turn == playerColor ? "Lượt của bạn (Trắng)" : "Lượt của máy (Đen)"
            }
            return "Lượt của \(position.turn.name)"
        }
    }

    var evaluationText: String {
        if let mateIn {
            if mateIn == 0 { return "Chiếu hết" }
            return mateIn > 0 ? "Trắng chiếu hết trong \(mateIn)" : "Đen chiếu hết trong \(-mateIn)"
        }
        let pawns = Double(evaluationCP) / 100.0
        if abs(pawns) < 0.15 { return "Cân bằng (0.0)" }
        let formatted = String(format: "%+.1f", pawns)
        return pawns > 0 ? "Trắng lợi thế \(formatted)" : "Đen lợi thế \(formatted)"
    }

    /// Fraction of the eval bar belonging to White, 0...1.
    var whiteBarFraction: Double {
        if let mateIn {
            return mateIn >= 0 ? 1.0 : 0.0
        }
        let x = Double(evaluationCP) / 400.0
        return 1.0 / (1.0 + exp(-x))
    }

    var capturedByWhite: [Piece] {
        history.compactMap { $0.captured }.filter { $0.color == .black }
            .sorted { $0.type.value > $1.type.value }
    }

    var capturedByBlack: [Piece] {
        history.compactMap { $0.captured }.filter { $0.color == .white }
            .sorted { $0.type.value > $1.type.value }
    }

    var materialDiff: Int {
        let white = capturedByWhite.reduce(0) { $0 + $1.type.value }
        let black = capturedByBlack.reduce(0) { $0 + $1.type.value }
        return (white - black) / 100
    }

    var movePairs: [MovePair] {
        var pairs: [MovePair] = []
        var index = 0
        while index < history.count {
            let white = history[index].notation
            let black = index + 1 < history.count ? history[index + 1].notation : ""
            pairs.append(MovePair(number: index / 2 + 1, white: white, black: black))
            index += 2
        }
        return pairs
    }

    // MARK: - Interaction

    func tap(square: Int) {
        guard !isThinking, pendingPromotion.isEmpty, !position.isGameOver else { return }
        if playAgainstAI, position.turn != playerColor { return }

        if let selected {
            let candidates = position.legalMoves(from: selected).filter { $0.to == square }
            if !candidates.isEmpty {
                if candidates.count > 1 {
                    pendingPromotion = candidates
                } else {
                    makeMove(candidates[0])
                }
                return
            }
        }
        if let piece = position.piece(at: square), piece.color == position.turn {
            withAnimation(.easeInOut(duration: 0.15)) {
                selected = (selected == square) ? nil : square
            }
            UISelectionFeedbackGenerator().selectionChanged()
        } else {
            withAnimation(.easeInOut(duration: 0.15)) { selected = nil }
        }
    }

    /// Select a piece (used when a drag begins).
    func select(square: Int) {
        guard !isThinking, pendingPromotion.isEmpty, !position.isGameOver else { return }
        if playAgainstAI, position.turn != playerColor { return }
        if let piece = position.piece(at: square), piece.color == position.turn {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selected = square
            }
        }
    }

    /// Attempt a drag-and-drop move. Returns true when the move was accepted
    /// (or a promotion picker was opened).
    @discardableResult
    func attemptMove(from: Int, to: Int) -> Bool {
        guard !isThinking, pendingPromotion.isEmpty, !position.isGameOver else { return false }
        if playAgainstAI, position.turn != playerColor { return false }
        if from == to {
            select(square: from)
            return true
        }
        let candidates = position.legalMoves(from: from).filter { $0.to == to }
        guard !candidates.isEmpty else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return false
        }
        if candidates.count > 1 {
            pendingPromotion = candidates
        } else {
            makeMove(candidates[0])
        }
        return true
    }

    func choosePromotion(_ type: PieceType) {
        guard let move = pendingPromotion.first(where: { $0.promotion == type }) else { return }
        pendingPromotion = []
        makeMove(move)
    }

    func cancelPromotion() {
        pendingPromotion = []
    }

    func makeMove(_ move: Move) {
        let notation = position.notation(for: move)
        let captured = position.capturedPiece(by: move)
        history.append(HistoryEntry(positionBefore: position, move: move,
                                    notation: notation, captured: captured))
        if let captured {
            capturedGhost = GhostPiece(piece: captured, square: move.to)
            let ghostID = capturedGhost?.id
            Task {
                try? await Task.sleep(nanoseconds: 850_000_000)
                if capturedGhost?.id == ghostID { capturedGhost = nil }
            }
        }
        moveCount += 1
        justMovedSquare = move.to
        let movedSquare = move.to
        Task {
            try? await Task.sleep(nanoseconds: 750_000_000)
            if justMovedSquare == movedSquare {
                withAnimation(.easeOut(duration: 0.3)) { justMovedSquare = nil }
            }
        }
        withAnimation(.spring(response: 0.6, dampingFraction: 0.78)) {
            position = position.applying(move)
            lastMove = move
            selected = nil
            hintMove = nil
            hintNotation = nil
            principalVariation = []
        }
        if move.promotion != nil {
            confettiTrigger += 1
        }
        if captured != nil {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            AudioServicesPlaySystemSound(1156)
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            AudioServicesPlaySystemSound(1104)
        }
        if position.isInCheck(position.turn), !position.isGameOver {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }

        if position.isGameOver {
            refreshAnalysis()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            if case .checkmate = position.status {
                confettiTrigger += 1
            }
            return
        }
        if playAgainstAI, position.turn != playerColor {
            scheduleAIMove()
        } else {
            refreshAnalysis()
        }
    }

    func undo() {
        guard !isThinking, !history.isEmpty else { return }
        analysisGeneration += 1
        var steps = 1
        if playAgainstAI, history.count >= 2, position.turn == playerColor {
            steps = 2
        }
        let target = history[history.count - steps].positionBefore
        history.removeLast(steps)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            position = target
            lastMove = history.last?.move
            selected = nil
            hintMove = nil
            hintNotation = nil
            principalVariation = []
            pendingPromotion = []
            capturedGhost = nil
            justMovedSquare = nil
        }
        refreshAnalysis()
    }

    func newGame() {
        analysisGeneration += 1
        isThinking = false
        withAnimation(.easeInOut(duration: 0.3)) {
            position = .initial()
            history = []
            lastMove = nil
            selected = nil
            hintMove = nil
            hintNotation = nil
            principalVariation = []
            pendingPromotion = []
            evaluationCP = 0
            mateIn = nil
            capturedGhost = nil
            justMovedSquare = nil
            moveCount = 0
        }
        refreshAnalysis()
    }

    func toggleFlip() {
        withAnimation(.easeInOut(duration: 0.35)) { flipped.toggle() }
    }

    func requestHint() {
        guard !position.isGameOver else { return }
        let snapshot = position
        analysisGeneration += 1
        let generation = analysisGeneration
        isThinking = true
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                analyze(snapshot, depth: 4)
            }.value
            guard generation == analysisGeneration else { return }
            isThinking = false
            applyAnalysis(result, showHint: true)
        }
    }

    // MARK: - Engine glue

    private func scheduleAIMove() {
        let snapshot = position
        let level = difficulty
        analysisGeneration += 1
        let generation = analysisGeneration
        isThinking = true
        Task {
            try? await Task.sleep(nanoseconds: 450_000_000)
            let move = await Task.detached(priority: .userInitiated) { () -> Move? in
                switch level {
                case 1:
                    let ranked = rankedRootMoves(snapshot, depth: 1)
                    guard !ranked.isEmpty else { return nil }
                    let pool = Array(ranked.prefix(min(5, ranked.count)))
                    return pool.randomElement()?.move
                case 3:
                    return analyze(snapshot, depth: 4).bestMove
                default:
                    return analyze(snapshot, depth: 3).bestMove
                }
            }.value
            guard generation == analysisGeneration else { return }
            isThinking = false
            if let move {
                makeMove(move)
            }
        }
    }

    private func refreshAnalysis() {
        let snapshot = position
        analysisGeneration += 1
        let generation = analysisGeneration
        Task {
            let result = await Task.detached(priority: .utility) {
                analyze(snapshot, depth: 3)
            }.value
            guard generation == analysisGeneration else { return }
            applyAnalysis(result, showHint: showSuggestion)
        }
    }

    private func applyAnalysis(_ result: SearchResult, showHint: Bool) {
        withAnimation(.easeInOut(duration: 0.4)) {
            evaluationCP = result.scoreCP
            mateIn = result.mateIn
            if showHint, let best = result.bestMove {
                hintMove = best
                hintNotation = result.principalVariationNotation.first
                principalVariation = result.principalVariationNotation
            }
        }
    }

    func suggestionToggled() {
        if showSuggestion {
            refreshAnalysis()
        } else {
            withAnimation {
                hintMove = nil
                hintNotation = nil
                principalVariation = []
            }
        }
    }
}
