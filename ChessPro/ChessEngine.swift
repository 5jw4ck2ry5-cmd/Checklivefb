import Foundation

// MARK: - Core types

enum ChessColor: Sendable {
    case white, black
    var opposite: ChessColor { self == .white ? .black : .white }
    var sign: Int { self == .white ? 1 : -1 }
    var name: String { self == .white ? "Trắng" : "Đen" }
}

enum PieceType: Sendable, CaseIterable {
    case pawn, knight, bishop, rook, queen, king

    var value: Int {
        switch self {
        case .pawn: return 100
        case .knight: return 320
        case .bishop: return 330
        case .rook: return 500
        case .queen: return 900
        case .king: return 20_000
        }
    }

    var glyph: String {
        switch self {
        case .pawn: return "♟"
        case .knight: return "♞"
        case .bishop: return "♝"
        case .rook: return "♜"
        case .queen: return "♛"
        case .king: return "♚"
        }
    }

    var letter: String {
        switch self {
        case .pawn: return ""
        case .knight: return "N"
        case .bishop: return "B"
        case .rook: return "R"
        case .queen: return "Q"
        case .king: return "K"
        }
    }

    var vietnameseName: String {
        switch self {
        case .pawn: return "Tốt"
        case .knight: return "Mã"
        case .bishop: return "Tượng"
        case .rook: return "Xe"
        case .queen: return "Hậu"
        case .king: return "Vua"
        }
    }
}

struct Piece: Equatable, Identifiable, Sendable {
    let id: Int
    var type: PieceType
    var color: ChessColor
}

struct Move: Equatable, Sendable {
    let from: Int
    let to: Int
    var promotion: PieceType? = nil
}

func fileOf(_ square: Int) -> Int { square % 8 }
func rankOf(_ square: Int) -> Int { square / 8 }
func squareAt(file: Int, rank: Int) -> Int { rank * 8 + file }
func onBoard(file: Int, rank: Int) -> Bool { (0..<8).contains(file) && (0..<8).contains(rank) }
func squareName(_ square: Int) -> String {
    let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
    return "\(files[fileOf(square)])\(rankOf(square) + 1)"
}

// MARK: - Position

struct Position: Equatable, Sendable {
    var board: [Piece?]
    var turn: ChessColor = .white
    var whiteKingSide = true
    var whiteQueenSide = true
    var blackKingSide = true
    var blackQueenSide = true
    var enPassant: Int? = nil
    var halfmoveClock = 0

    static func initial() -> Position {
        var board = [Piece?](repeating: nil, count: 64)
        var nextID = 0
        let backRank: [PieceType] = [.rook, .knight, .bishop, .queen, .king, .bishop, .knight, .rook]
        for file in 0..<8 {
            board[squareAt(file: file, rank: 0)] = Piece(id: nextID, type: backRank[file], color: .white); nextID += 1
            board[squareAt(file: file, rank: 1)] = Piece(id: nextID, type: .pawn, color: .white); nextID += 1
            board[squareAt(file: file, rank: 6)] = Piece(id: nextID, type: .pawn, color: .black); nextID += 1
            board[squareAt(file: file, rank: 7)] = Piece(id: nextID, type: backRank[file], color: .black); nextID += 1
        }
        return Position(board: board)
    }

    func piece(at square: Int) -> Piece? { board[square] }

    func kingSquare(of color: ChessColor) -> Int? {
        board.firstIndex { $0?.type == .king && $0?.color == color }
    }

    func isInCheck(_ color: ChessColor) -> Bool {
        guard let king = kingSquare(of: color) else { return false }
        return isAttacked(king, by: color.opposite)
    }

    func isAttacked(_ square: Int, by attacker: ChessColor) -> Bool {
        let f = fileOf(square), r = rankOf(square)

        // Pawns
        let pawnRank = attacker == .white ? r - 1 : r + 1
        for df in [-1, 1] {
            let pf = f + df
            if onBoard(file: pf, rank: pawnRank),
               let p = board[squareAt(file: pf, rank: pawnRank)],
               p.color == attacker, p.type == .pawn {
                return true
            }
        }
        // Knights
        for (df, dr) in [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)] {
            let nf = f + df, nr = r + dr
            if onBoard(file: nf, rank: nr),
               let p = board[squareAt(file: nf, rank: nr)],
               p.color == attacker, p.type == .knight {
                return true
            }
        }
        // King
        for df in -1...1 {
            for dr in -1...1 where !(df == 0 && dr == 0) {
                let nf = f + df, nr = r + dr
                if onBoard(file: nf, rank: nr),
                   let p = board[squareAt(file: nf, rank: nr)],
                   p.color == attacker, p.type == .king {
                    return true
                }
            }
        }
        // Sliding pieces
        let rookDirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        let bishopDirs = [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        for (df, dr) in rookDirs {
            var nf = f + df, nr = r + dr
            while onBoard(file: nf, rank: nr) {
                if let p = board[squareAt(file: nf, rank: nr)] {
                    if p.color == attacker && (p.type == .rook || p.type == .queen) { return true }
                    break
                }
                nf += df; nr += dr
            }
        }
        for (df, dr) in bishopDirs {
            var nf = f + df, nr = r + dr
            while onBoard(file: nf, rank: nr) {
                if let p = board[squareAt(file: nf, rank: nr)] {
                    if p.color == attacker && (p.type == .bishop || p.type == .queen) { return true }
                    break
                }
                nf += df; nr += dr
            }
        }
        return false
    }

    // MARK: Move generation

    func pseudoLegalMoves() -> [Move] {
        var moves: [Move] = []
        for square in 0..<64 {
            guard let piece = board[square], piece.color == turn else { continue }
            let f = fileOf(square), r = rankOf(square)
            switch piece.type {
            case .pawn:
                let dir = turn == .white ? 1 : -1
                let startRank = turn == .white ? 1 : 6
                let promoRank = turn == .white ? 7 : 0
                // Forward
                let oneRank = r + dir
                if onBoard(file: f, rank: oneRank), board[squareAt(file: f, rank: oneRank)] == nil {
                    appendPawnMove(&moves, from: square, to: squareAt(file: f, rank: oneRank), promoRank: promoRank)
                    let twoRank = r + 2 * dir
                    if r == startRank, board[squareAt(file: f, rank: twoRank)] == nil {
                        moves.append(Move(from: square, to: squareAt(file: f, rank: twoRank)))
                    }
                }
                // Captures (including en passant)
                for df in [-1, 1] {
                    let nf = f + df, nr = r + dir
                    guard onBoard(file: nf, rank: nr) else { continue }
                    let target = squareAt(file: nf, rank: nr)
                    if let victim = board[target], victim.color != turn {
                        appendPawnMove(&moves, from: square, to: target, promoRank: promoRank)
                    } else if board[target] == nil, enPassant == target {
                        moves.append(Move(from: square, to: target))
                    }
                }
            case .knight, .king:
                let offsets: [(Int, Int)] = piece.type == .knight
                    ? [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)]
                    : [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]
                for (df, dr) in offsets {
                    let nf = f + df, nr = r + dr
                    guard onBoard(file: nf, rank: nr) else { continue }
                    let target = squareAt(file: nf, rank: nr)
                    if board[target]?.color != turn {
                        moves.append(Move(from: square, to: target))
                    }
                }
                if piece.type == .king {
                    moves.append(contentsOf: castlingMoves(kingSquare: square))
                }
            case .bishop, .rook, .queen:
                var dirs: [(Int, Int)] = []
                if piece.type != .rook { dirs += [(1, 1), (1, -1), (-1, 1), (-1, -1)] }
                if piece.type != .bishop { dirs += [(1, 0), (-1, 0), (0, 1), (0, -1)] }
                for (df, dr) in dirs {
                    var nf = f + df, nr = r + dr
                    while onBoard(file: nf, rank: nr) {
                        let target = squareAt(file: nf, rank: nr)
                        if let occupant = board[target] {
                            if occupant.color != turn {
                                moves.append(Move(from: square, to: target))
                            }
                            break
                        }
                        moves.append(Move(from: square, to: target))
                        nf += df; nr += dr
                    }
                }
            }
        }
        return moves
    }

    private func appendPawnMove(_ moves: inout [Move], from: Int, to: Int, promoRank: Int) {
        if rankOf(to) == promoRank {
            for promo in [PieceType.queen, .rook, .bishop, .knight] {
                moves.append(Move(from: from, to: to, promotion: promo))
            }
        } else {
            moves.append(Move(from: from, to: to))
        }
    }

    private func castlingMoves(kingSquare square: Int) -> [Move] {
        var result: [Move] = []
        let homeRank = turn == .white ? 0 : 7
        guard square == squareAt(file: 4, rank: homeRank), !isInCheck(turn) else { return result }
        let enemy = turn.opposite
        let kingSide = turn == .white ? whiteKingSide : blackKingSide
        let queenSide = turn == .white ? whiteQueenSide : blackQueenSide

        if kingSide,
           board[squareAt(file: 5, rank: homeRank)] == nil,
           board[squareAt(file: 6, rank: homeRank)] == nil,
           board[squareAt(file: 7, rank: homeRank)]?.type == .rook,
           board[squareAt(file: 7, rank: homeRank)]?.color == turn,
           !isAttacked(squareAt(file: 5, rank: homeRank), by: enemy),
           !isAttacked(squareAt(file: 6, rank: homeRank), by: enemy) {
            result.append(Move(from: square, to: squareAt(file: 6, rank: homeRank)))
        }
        if queenSide,
           board[squareAt(file: 3, rank: homeRank)] == nil,
           board[squareAt(file: 2, rank: homeRank)] == nil,
           board[squareAt(file: 1, rank: homeRank)] == nil,
           board[squareAt(file: 0, rank: homeRank)]?.type == .rook,
           board[squareAt(file: 0, rank: homeRank)]?.color == turn,
           !isAttacked(squareAt(file: 3, rank: homeRank), by: enemy),
           !isAttacked(squareAt(file: 2, rank: homeRank), by: enemy) {
            result.append(Move(from: square, to: squareAt(file: 2, rank: homeRank)))
        }
        return result
    }

    func legalMoves() -> [Move] {
        pseudoLegalMoves().filter { move in
            let next = applying(move)
            return !next.isInCheck(turn)
        }
    }

    func legalMoves(from square: Int) -> [Move] {
        legalMoves().filter { $0.from == square }
    }

    // MARK: Applying moves

    func applying(_ move: Move) -> Position {
        var next = self
        guard var piece = next.board[move.from] else { return next }
        let captured = next.board[move.to]
        let isEnPassantCapture = piece.type == .pawn
            && enPassant == move.to
            && captured == nil
            && fileOf(move.from) != fileOf(move.to)

        next.board[move.from] = nil
        if isEnPassantCapture {
            next.board[squareAt(file: fileOf(move.to), rank: rankOf(move.from))] = nil
        }
        if let promotion = move.promotion {
            piece.type = promotion
        }
        next.board[move.to] = piece

        // Castling rook movement
        if piece.type == .king, abs(fileOf(move.to) - fileOf(move.from)) == 2 {
            let rank = rankOf(move.from)
            if fileOf(move.to) == 6 {
                next.board[squareAt(file: 5, rank: rank)] = next.board[squareAt(file: 7, rank: rank)]
                next.board[squareAt(file: 7, rank: rank)] = nil
            } else if fileOf(move.to) == 2 {
                next.board[squareAt(file: 3, rank: rank)] = next.board[squareAt(file: 0, rank: rank)]
                next.board[squareAt(file: 0, rank: rank)] = nil
            }
        }

        // Castling rights
        if piece.type == .king {
            if piece.color == .white { next.whiteKingSide = false; next.whiteQueenSide = false }
            else { next.blackKingSide = false; next.blackQueenSide = false }
        }
        func clearRight(forRookAt square: Int) {
            switch square {
            case squareAt(file: 0, rank: 0): next.whiteQueenSide = false
            case squareAt(file: 7, rank: 0): next.whiteKingSide = false
            case squareAt(file: 0, rank: 7): next.blackQueenSide = false
            case squareAt(file: 7, rank: 7): next.blackKingSide = false
            default: break
            }
        }
        if piece.type == .rook { clearRight(forRookAt: move.from) }
        if captured?.type == .rook { clearRight(forRookAt: move.to) }

        // En passant target
        next.enPassant = nil
        if piece.type == .pawn, abs(rankOf(move.to) - rankOf(move.from)) == 2 {
            next.enPassant = squareAt(file: fileOf(move.from), rank: (rankOf(move.from) + rankOf(move.to)) / 2)
        }

        next.halfmoveClock = (piece.type == .pawn || captured != nil || isEnPassantCapture)
            ? 0 : halfmoveClock + 1
        next.turn = turn.opposite
        return next
    }

    func capturedPiece(by move: Move) -> Piece? {
        if let victim = board[move.to] { return victim }
        if let piece = board[move.from], piece.type == .pawn,
           enPassant == move.to, fileOf(move.from) != fileOf(move.to) {
            return board[squareAt(file: fileOf(move.to), rank: rankOf(move.from))]
        }
        return nil
    }

    // MARK: Game status

    enum Status: Equatable, Sendable {
        case playing, check, checkmate(winner: ChessColor), stalemate, draw
    }

    var status: Status {
        let moves = legalMoves()
        if moves.isEmpty {
            return isInCheck(turn) ? .checkmate(winner: turn.opposite) : .stalemate
        }
        if halfmoveClock >= 100 { return .draw }
        let pieces = board.compactMap { $0 }
        let nonKings = pieces.filter { $0.type != .king }
        if nonKings.isEmpty { return .draw }
        if nonKings.count == 1, nonKings[0].type == .bishop || nonKings[0].type == .knight {
            return .draw
        }
        return isInCheck(turn) ? .check : .playing
    }

    var isGameOver: Bool {
        switch status {
        case .checkmate, .stalemate, .draw: return true
        case .playing, .check: return false
        }
    }

    // MARK: Notation (SAN-like)

    func notation(for move: Move) -> String {
        guard let piece = board[move.from] else { return "" }
        var text: String
        if piece.type == .king, abs(fileOf(move.to) - fileOf(move.from)) == 2 {
            text = fileOf(move.to) == 6 ? "O-O" : "O-O-O"
        } else if piece.type == .pawn {
            let isCapture = capturedPiece(by: move) != nil
            text = isCapture
                ? "\(squareName(move.from).prefix(1))x\(squareName(move.to))"
                : squareName(move.to)
            if let promotion = move.promotion {
                text += "=\(promotion.letter)"
            }
        } else {
            // Disambiguation
            let rivals = legalMoves().filter {
                $0.to == move.to && $0.from != move.from && board[$0.from]?.type == piece.type
            }
            var disambiguation = ""
            if !rivals.isEmpty {
                if rivals.allSatisfy({ fileOf($0.from) != fileOf(move.from) }) {
                    disambiguation = String(squareName(move.from).prefix(1))
                } else if rivals.allSatisfy({ rankOf($0.from) != rankOf(move.from) }) {
                    disambiguation = String(rankOf(move.from) + 1)
                } else {
                    disambiguation = squareName(move.from)
                }
            }
            let captureMark = capturedPiece(by: move) != nil ? "x" : ""
            text = "\(piece.type.letter)\(disambiguation)\(captureMark)\(squareName(move.to))"
        }
        let next = applying(move)
        if next.isInCheck(next.turn) {
            text += next.legalMoves().isEmpty ? "#" : "+"
        }
        return text
    }
}

// MARK: - Evaluation

private let pawnTable: [Int] = [
     0,  0,  0,  0,  0,  0,  0,  0,
    50, 50, 50, 50, 50, 50, 50, 50,
    10, 10, 20, 30, 30, 20, 10, 10,
     5,  5, 10, 25, 25, 10,  5,  5,
     0,  0,  0, 20, 20,  0,  0,  0,
     5, -5,-10,  0,  0,-10, -5,  5,
     5, 10, 10,-20,-20, 10, 10,  5,
     0,  0,  0,  0,  0,  0,  0,  0
]
private let knightTable: [Int] = [
    -50,-40,-30,-30,-30,-30,-40,-50,
    -40,-20,  0,  0,  0,  0,-20,-40,
    -30,  0, 10, 15, 15, 10,  0,-30,
    -30,  5, 15, 20, 20, 15,  5,-30,
    -30,  0, 15, 20, 20, 15,  0,-30,
    -30,  5, 10, 15, 15, 10,  5,-30,
    -40,-20,  0,  5,  5,  0,-20,-40,
    -50,-40,-30,-30,-30,-30,-40,-50
]
private let bishopTable: [Int] = [
    -20,-10,-10,-10,-10,-10,-10,-20,
    -10,  0,  0,  0,  0,  0,  0,-10,
    -10,  0,  5, 10, 10,  5,  0,-10,
    -10,  5,  5, 10, 10,  5,  5,-10,
    -10,  0, 10, 10, 10, 10,  0,-10,
    -10, 10, 10, 10, 10, 10, 10,-10,
    -10,  5,  0,  0,  0,  0,  5,-10,
    -20,-10,-10,-10,-10,-10,-10,-20
]
private let rookTable: [Int] = [
     0,  0,  0,  0,  0,  0,  0,  0,
     5, 10, 10, 10, 10, 10, 10,  5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
     0,  0,  0,  5,  5,  0,  0,  0
]
private let queenTable: [Int] = [
    -20,-10,-10, -5, -5,-10,-10,-20,
    -10,  0,  0,  0,  0,  0,  0,-10,
    -10,  0,  5,  5,  5,  5,  0,-10,
     -5,  0,  5,  5,  5,  5,  0, -5,
      0,  0,  5,  5,  5,  5,  0, -5,
    -10,  5,  5,  5,  5,  5,  0,-10,
    -10,  0,  5,  0,  0,  0,  0,-10,
    -20,-10,-10, -5, -5,-10,-10,-20
]
private let kingMiddleTable: [Int] = [
    -30,-40,-40,-50,-50,-40,-40,-30,
    -30,-40,-40,-50,-50,-40,-40,-30,
    -30,-40,-40,-50,-50,-40,-40,-30,
    -30,-40,-40,-50,-50,-40,-40,-30,
    -20,-30,-30,-40,-40,-30,-30,-20,
    -10,-20,-20,-20,-20,-20,-20,-10,
     20, 20,  0,  0,  0,  0, 20, 20,
     20, 30, 10,  0,  0, 10, 30, 20
]
private let kingEndTable: [Int] = [
    -50,-40,-30,-20,-20,-30,-40,-50,
    -30,-20,-10,  0,  0,-10,-20,-30,
    -30,-10, 20, 30, 30, 20,-10,-30,
    -30,-10, 30, 40, 40, 30,-10,-30,
    -30,-10, 30, 40, 40, 30,-10,-30,
    -30,-10, 20, 30, 30, 20,-10,-30,
    -30,-30,  0,  0,  0,  0,-30,-30,
    -50,-30,-30,-30,-30,-30,-30,-50
]

extension Position {
    /// Centipawns from White's perspective.
    func evaluate() -> Int {
        var score = 0
        var queens = 0
        var minorAndRookMaterial = 0
        for square in 0..<64 {
            guard let piece = board[square] else { continue }
            if piece.type == .queen { queens += 1 }
            if piece.type == .rook || piece.type == .bishop || piece.type == .knight {
                minorAndRookMaterial += piece.type.value
            }
        }
        let endgame = queens == 0 || minorAndRookMaterial <= 2600

        for square in 0..<64 {
            guard let piece = board[square] else { continue }
            let table: [Int]
            switch piece.type {
            case .pawn: table = pawnTable
            case .knight: table = knightTable
            case .bishop: table = bishopTable
            case .rook: table = rookTable
            case .queen: table = queenTable
            case .king: table = endgame ? kingEndTable : kingMiddleTable
            }
            let f = fileOf(square), r = rankOf(square)
            let index = piece.color == .white ? (7 - r) * 8 + f : r * 8 + f
            score += piece.color.sign * (piece.type.value + table[index])
        }
        return score
    }
}

// MARK: - Search (negamax + alpha-beta + quiescence)

struct SearchResult: Sendable {
    var bestMove: Move?
    /// Centipawns from White's perspective.
    var scoreCP: Int
    var principalVariation: [Move]
    var principalVariationNotation: [String]
    /// Positive: White mates in N. Negative: Black mates in N.
    var mateIn: Int?
}

private let mateScore = 100_000

private func orderedMoves(_ position: Position, _ moves: [Move]) -> [Move] {
    moves.sorted { a, b in
        moveOrderScore(position, a) > moveOrderScore(position, b)
    }
}

private func moveOrderScore(_ position: Position, _ move: Move) -> Int {
    var score = 0
    if let victim = position.capturedPiece(by: move) {
        let attackerValue = position.board[move.from]?.type.value ?? 100
        score += 10_000 + victim.type.value * 10 - attackerValue / 10
    }
    if let promotion = move.promotion {
        score += 9_000 + promotion.value
    }
    return score
}

private func quiescence(_ position: Position, alpha: Int, beta: Int, ply: Int) -> Int {
    let legal = position.legalMoves()
    if legal.isEmpty {
        return position.isInCheck(position.turn) ? -mateScore + ply : 0
    }
    let inCheck = position.isInCheck(position.turn)
    let standPat = position.turn.sign * position.evaluate()
    if ply >= 8 { return standPat }
    var alpha = alpha
    if !inCheck {
        if standPat >= beta { return beta }
        if standPat > alpha { alpha = standPat }
    }

    let captures = orderedMoves(position, inCheck ? legal : legal.filter {
        position.capturedPiece(by: $0) != nil || $0.promotion != nil
    })
    for move in captures {
        let score = -quiescence(position.applying(move), alpha: -beta, beta: -alpha, ply: ply + 1)
        if score >= beta { return beta }
        if score > alpha { alpha = score }
    }
    return alpha
}

private func negamax(_ position: Position, depth: Int, alpha: Int, beta: Int, ply: Int)
    -> (score: Int, pv: [Move]) {
    if position.halfmoveClock >= 100 { return (0, []) }
    let moves = orderedMoves(position, position.legalMoves())
    if moves.isEmpty {
        if position.isInCheck(position.turn) {
            return (-mateScore + ply, [])
        }
        return (0, [])
    }
    if depth == 0 {
        return (quiescence(position, alpha: alpha, beta: beta, ply: 0), [])
    }
    var alpha = alpha
    var bestPV: [Move] = []
    for move in moves {
        let child = negamax(position.applying(move), depth: depth - 1,
                            alpha: -beta, beta: -alpha, ply: ply + 1)
        let score = -child.score
        if score >= beta {
            return (beta, [move])
        }
        if score > alpha {
            alpha = score
            bestPV = [move] + child.pv
        }
    }
    return (alpha, bestPV)
}

/// Analyze a position at the given depth and return the best move,
/// evaluation (White's perspective) and the principal variation.
func analyze(_ position: Position, depth: Int) -> SearchResult {
    let moves = orderedMoves(position, position.legalMoves())
    guard !moves.isEmpty else {
        let score: Int
        var mateIn: Int? = nil
        if position.isInCheck(position.turn) {
            score = position.turn == .white ? -mateScore : mateScore
            mateIn = 0
        } else {
            score = 0
        }
        return SearchResult(bestMove: nil, scoreCP: score,
                            principalVariation: [], principalVariationNotation: [],
                            mateIn: mateIn)
    }

    var alpha = -mateScore - 1000
    let beta = mateScore + 1000
    var bestMove = moves[0]
    var bestPV: [Move] = [moves[0]]

    for move in moves {
        let child = negamax(position.applying(move), depth: max(depth - 1, 0),
                            alpha: -beta, beta: -alpha, ply: 1)
        let score = -child.score
        if score > alpha {
            alpha = score
            bestMove = move
            bestPV = [move] + child.pv
        }
    }

    let scoreWhite = position.turn.sign * alpha
    var mateIn: Int? = nil
    if abs(alpha) > mateScore - 1000 {
        let plies = mateScore - abs(alpha)
        let movesToMate = (plies + 1) / 2
        mateIn = scoreWhite > 0 ? movesToMate : -movesToMate
    }

    var notation: [String] = []
    var cursor = position
    for move in bestPV {
        notation.append(cursor.notation(for: move))
        cursor = cursor.applying(move)
    }

    return SearchResult(bestMove: bestMove, scoreCP: scoreWhite,
                        principalVariation: bestPV,
                        principalVariationNotation: notation,
                        mateIn: mateIn)
}

/// Root moves ranked best-first for the side to move (used for easier AI levels).
func rankedRootMoves(_ position: Position, depth: Int) -> [(move: Move, scoreCP: Int)] {
    let moves = orderedMoves(position, position.legalMoves())
    var results: [(Move, Int)] = []
    for move in moves {
        let child = negamax(position.applying(move), depth: max(depth - 1, 0),
                            alpha: -mateScore - 1000, beta: mateScore + 1000, ply: 1)
        results.append((move, position.turn.sign * -child.score))
    }
    return results.sorted {
        position.turn == .white ? $0.1 > $1.1 : $0.1 < $1.1
    }.map { (move: $0.0, scoreCP: $0.1) }
}
