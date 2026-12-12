// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "position.h"

#include <cmath>

#include <QCoreApplication>
#include <QLocale>
#include <QRegularExpression>
#include <utility>

using namespace chess;

namespace {
const QString pieceCodes = "PNBRQKpnbrqk-";

QString coordinate(const Move &move)
{
    return QString::fromStdString(uci::moveToUci(move));
}

Move legalMove(const Board &board, const QString &notation)
{
    static const QRegularExpression movePattern("^[a-h][1-8][a-h][1-8][qrbn]?$");
    if (!movePattern.match(notation).hasMatch())
        return Move::NO_MOVE;

    const auto bytes = notation.toLatin1();
    const auto move = uci::uciToMove(board, std::string_view(bytes.constData(), bytes.size()));
    if (move == Move::NO_MOVE)
        return move;

    Movelist moves;
    movegen::legalmoves(moves, board);
    return std::find(moves.begin(), moves.end(), move) == moves.end() ? Move::NO_MOVE : move;
}

QString namedPiece(PieceType type)
{
    switch (static_cast<int>(type)) {
    case static_cast<int>(PieceType::PAWN): return QCoreApplication::translate("Position", "pawn");
    case static_cast<int>(PieceType::KNIGHT): return QCoreApplication::translate("Position", "knight");
    case static_cast<int>(PieceType::BISHOP): return QCoreApplication::translate("Position", "bishop");
    case static_cast<int>(PieceType::ROOK): return QCoreApplication::translate("Position", "rook");
    case static_cast<int>(PieceType::QUEEN): return QCoreApplication::translate("Position", "queen");
    case static_cast<int>(PieceType::KING): return QCoreApplication::translate("Position", "king");
    default: return {};
    }
}

enum Motif {
    Mate, Safety, PassedPawn, OpenFile, KingActivity, Center, Development,
    PawnStructure, Capture, Quiet
};

struct Hint {
    Motif motif;
    QString text;
};

Hint planFor(const Board &before, const Move &move, const QString &san)
{
    const auto piece = before.at(move.from()).type();
    const auto side = before.sideToMove();
    const QString target = coordinate(move).mid(2, 2);
    if (san.endsWith('#'))
        return {Mate, QCoreApplication::translate("Position", "%1 delivers checkmate.").arg(san)};
    if (move.typeOf() == Move::CASTLING)
        return {Safety, QCoreApplication::translate("Position", "%1 protects the king and brings the rook into play.").arg(san)};
    if (move.typeOf() == Move::PROMOTION)
        return {PassedPawn, QCoreApplication::translate("Position", "%1 promotes the passed pawn.").arg(san)};
    if (before.at(move.to()) != Piece::NONE || move.typeOf() == Move::ENPASSANT)
        return {Capture, QCoreApplication::translate("Position", "%1 captures the piece on %2.").arg(san, target)};

    Board after = before;
    after.makeMove(move);
    const int file = target.at(0).unicode() - 'a';
    if (piece == PieceType::PAWN) {
        const int step = side == Color::WHITE ? 1 : -1;
        const int rank = target.at(1).digitValue() - 1;
        bool passed = true;
        for (int r = rank + step; r >= 0 && r < 8; r += step) {
            for (int f = qMax(0, file - 1); f <= qMin(file + 1, 7); ++f) {
                if (after.at(Square(r * 8 + f)) == Piece(PieceType::PAWN, ~side))
                    passed = false;
            }
        }
        if (passed)
            return {PassedPawn, QCoreApplication::translate("Position", "%1 advances the passed pawn toward promotion.").arg(san)};
        if (file >= 2 && file <= 5)
            return {Center, QCoreApplication::translate("Position", "%1 changes the balance of central pawns.").arg(san)};
        return {PawnStructure, QCoreApplication::translate("Position", "%1 changes the pawn structure on the %2-file.").arg(san, target.left(1))};
    }
    if (piece == PieceType::ROOK) {
        if (before.occ().count() == 3)
            return {Mate, QCoreApplication::translate("Position", "%1 uses the rook to restrict the opposing king.").arg(san)};
        const auto pawns = after.pieces(PieceType::PAWN, Color::WHITE) |
                           after.pieces(PieceType::PAWN, Color::BLACK);
        if (!(pawns & Bitboard(0x0101010101010101ULL << file)))
            return {OpenFile, QCoreApplication::translate("Position", "%1 places the rook on the open %2-file.").arg(san, target.left(1))};
    }
    if (piece == PieceType::KING && before.occ().count() <= 8) {
        if (before.occ().count() == 3 && before.us(side).count() == 1)
            return {Safety, QCoreApplication::translate("Position", "%1 keeps the king mobile against the mating net.").arg(san)};
        if (Square::distance(move.to(), before.kingSq(~side)) <
            Square::distance(move.from(), before.kingSq(~side)))
            return {KingActivity, QCoreApplication::translate("Position", "%1 brings the king closer in the endgame.").arg(san)};
    }
    if ((piece == PieceType::KNIGHT || piece == PieceType::BISHOP) &&
        Square::back_rank(move.from(), side))
        return {Development, QCoreApplication::translate("Position", "%1 develops the %2 to %3.").arg(san, namedPiece(piece), target)};
    return {Quiet, QCoreApplication::translate("Position", "%1 repositions the %2 on %3.").arg(san, namedPiece(piece), target)};
}

QString summarize(const QMap<Motif, QString> &hints)
{
    QStringList result;
    for (auto it = hints.cbegin(); it != hints.cend() && result.size() < 3; ++it) {
        if (it.key() != Quiet || result.isEmpty())
            result << it.value();
    }
    return result.join(' ');
}
}

Position::Position() : initialFen(QString::fromStdString(Board().getFen())) {}

QString Position::cells() const
{
    QString result;
    for (int rank = 7; rank >= 0; --rank) {
        for (int file = 0; file < 8; ++file)
            result += pieceCodes.at(static_cast<int>(board.at(Square(rank * 8 + file))));
    }
    return result;
}

QString Position::fen() const
{
    return QString::fromStdString(board.getFen());
}

std::optional<Position> Position::withOtherTurn() const
{
    // Flipping the turn in check would let the new side capture the checked king.
    if (board.inCheck())
        return std::nullopt;

    auto fields = fen().split(' ');
    fields[1] = whiteToMove() ? "b" : "w";
    fields[3] = "-";
    Position result;
    result.initialFen = fields.join(' ');
    if (!result.board.setFen(result.initialFen.toStdString()))
        return std::nullopt;
    return result;
}

bool Position::whiteToMove() const
{
    return board.sideToMove() == Color::WHITE;
}

bool Position::setup(const QString &cells, bool white, const QString &castling,
                     const QString &enPassant, QString &error)
{
    static const QRegularExpression boardPattern("^[PNBRQKpnbrqk-]{64}$");
    static const QRegularExpression rightsPattern("^(?:-|K?Q?k?q?)$");
    auto reject = [&error](const QString &message) {
        error = message;
        return false;
    };
    if (!boardPattern.match(cells).hasMatch() || cells.count('K') != 1 || cells.count('k') != 1)
        return reject(QCoreApplication::translate("Position", "The board must have exactly one king of each color."));
    for (const auto pawn : {QChar('P'), QChar('p')}) {
        if (cells.left(8).contains(pawn) || cells.right(8).contains(pawn))
            return reject(QCoreApplication::translate("Position", "Pawns cannot be placed on the first or eighth rank."));
        if (cells.count(pawn) > 8)
            return reject(QCoreApplication::translate("Position", "A side can have at most eight pawns."));
        const auto count = std::count_if(cells.begin(), cells.end(), [pawn](QChar cell) {
            return cell.isLetter() && cell.isUpper() == pawn.isUpper();
        });
        if (count > 16)
            return reject(QCoreApplication::translate("Position", "A side can have at most 16 pieces."));
        const QString pieces = pawn.isUpper() ? "NBRQ" : "nbrq";
        int promoted = 0;
        for (const QChar piece : pieces) {
            const qsizetype startingCount = piece.toLower() == 'q' ? 1 : 2;
            promoted += qMax<qsizetype>(0, cells.count(piece) - startingCount);
        }
        if (promoted > 8 - cells.count(pawn))
            return reject(QCoreApplication::translate("Position", "There are too few missing pawns to account for the extra pieces."));
    }

    if (!rightsPattern.match(castling).hasMatch())
        return reject(QCoreApplication::translate("Position", "Invalid castling rights."));
    const QString rights = "KQkq";
    const int rooks[] = {63, 56, 7, 0};
    for (int i = 0; i < 4; ++i) {
        const bool upper = i < 2;
        if (castling.contains(rights.at(i)) &&
            (cells.at(upper ? 60 : 4) != (upper ? 'K' : 'k') ||
             cells.at(rooks[i]) != (upper ? 'R' : 'r')))
            return reject(QCoreApplication::translate("Position", "Castling rights require the king and its rook on their starting squares."));
    }

    const QString ep = enPassant.trimmed().isEmpty() ? "-" : enPassant.trimmed();
    if (ep != "-") {
        const QRegularExpression target(white ? "^[a-h]6$" : "^[a-h]3$");
        if (!target.match(ep).hasMatch())
            return reject(QCoreApplication::translate("Position", "The en passant square is invalid for this side to move."));
        const int file = ep.at(0).unicode() - 'a';
        const int targetIndex = (white ? 16 : 40) + file;
        const int pawnIndex = targetIndex + (white ? 8 : -8);
        const int sourceIndex = targetIndex + (white ? -8 : 8);
        if (cells.at(targetIndex) != '-' || cells.at(sourceIndex) != '-' ||
            cells.at(pawnIndex) != (white ? 'p' : 'P'))
            return reject(QCoreApplication::translate("Position", "The pawn placement does not match the en passant square."));
    }

    QString layout;
    for (int rank = 0; rank < 8; ++rank) {
        if (rank > 0)
            layout += '/';
        int empty = 0;
        for (const auto cell : cells.mid(rank * 8, 8) + '#') {
            if (cell == '-') {
                ++empty;
                continue;
            }
            if (empty)
                layout += QString::number(std::exchange(empty, 0));
            if (cell != '#')
                layout += cell;
        }
    }
    const QString fen = QString("%1 %2 %3 %4 0 1")
        .arg(layout, white ? "w" : "b", castling.isEmpty() ? "-" : castling, ep);
    Board candidate;
    if (!candidate.setFen(fen.toStdString()))
        return reject(QCoreApplication::translate("Position", "Could not read the position."));
    if (candidate.isAttacked(candidate.kingSq(~candidate.sideToMove()), candidate.sideToMove()))
        return reject(QCoreApplication::translate("Position", "The king of the side waiting to move cannot be in check."));
    board = std::move(candidate);
    initialFen = this->fen();
    sanHistory.clear();
    uciHistory.clear();
    error.clear();
    return true;
}

bool Position::play(const QString &notation)
{
    if (finished())
        return false;
    const auto move = legalMove(board, notation);
    if (move == Move::NO_MOVE)
        return false;
    sanHistory << QString::fromStdString(uci::moveToSan(board, move));
    uciHistory << coordinate(move);
    board.makeMove(move);
    return true;
}

Position Position::through(int moves) const
{
    Position result;
    result.initialFen = initialFen;
    result.board.setFen(initialFen.toStdString());
    for (const auto &move : uciHistory.mid(0, qBound(0, moves, moveCount())))
        result.play(move);
    return result;
}

Position Position::snapshot() const
{
    Position result;
    result.initialFen = fen();
    result.board.setFen(result.initialFen.toStdString());
    return result;
}

int Position::firstPly() const
{
    const int fullMove = initialFen.section(' ', 5, 5).toInt();
    return 2 * (fullMove - 1) + (initialFen.section(' ', 1, 1) == "b" ? 1 : 0);
}

QString Position::command() const
{
    const QString base = "position fen " + initialFen;
    return uciHistory.isEmpty() ? base : base + " moves " + uciHistory.join(' ');
}

QStringList Position::targets(const QString &from) const
{
    QStringList result;
    Movelist moves;
    movegen::legalmoves(moves, board);
    for (const auto &move : moves) {
        const auto notation = coordinate(move);
        if (notation.startsWith(from))
            result << notation.mid(2, 2);
    }
    result.removeDuplicates();
    return result;
}

QStringList Position::promotions(const QString &from, const QString &to) const
{
    QStringList result;
    for (const auto suffix : {"q", "r", "b", "n"}) {
        if (legalMove(board, from + to + suffix) != Move::NO_MOVE)
            result << suffix;
    }
    return result;
}

QString Position::status() const
{
    switch (board.isGameOver().first) {
    case GameResultReason::CHECKMATE:
        return whiteToMove() ? QCoreApplication::translate("Position", "Checkmate · Black wins") : QCoreApplication::translate("Position", "Checkmate · White wins");
    case GameResultReason::STALEMATE: return QCoreApplication::translate("Position", "Stalemate · Draw");
    case GameResultReason::INSUFFICIENT_MATERIAL: return QCoreApplication::translate("Position", "Insufficient material · Draw");
    case GameResultReason::FIFTY_MOVE_RULE: return QCoreApplication::translate("Position", "Fifty-move rule · Draw");
    case GameResultReason::THREEFOLD_REPETITION: return QCoreApplication::translate("Position", "Threefold repetition · Draw");
    default:
        return (whiteToMove() ? QCoreApplication::translate("Position", "White to move") : QCoreApplication::translate("Position", "Black to move"))
            + (board.inCheck() ? QCoreApplication::translate("Position", " · Check") : "");
    }
}

QVariantMap Position::describe(const EngineLine &line) const
{
    Board replay = board;
    QStringList san;
    QStringList continuation;
    QMap<Motif, QString> plans[2];
    for (const auto &notation : line.moves) {
        const auto move = legalMove(replay, notation);
        if (move == Move::NO_MOVE)
            break;
        if (san.size() < 16) {
            const auto name = QString::fromStdString(uci::moveToSan(replay, move));
            auto &sidePlans = plans[san.size() % 2];
            const auto hint = planFor(replay, move, name);
            if (!sidePlans.contains(hint.motif))
                sidePlans.insert(hint.motif, hint.text);
            san << name;
        }
        continuation << notation;
        replay.makeMove(move);
    }
    const int whiteScore = whiteToMove() ? line.score : -line.score;
    const QString sign = whiteScore > 0 ? "+" : whiteScore < 0 ? "−" : "";
    const QString score = sign + (line.mate
        ? QString("M%1").arg(qAbs(whiteScore))
        : QLocale().toString(qAbs(whiteScore) / 100.0, 'f', 2));
    const auto firstMove = line.moves.value(0);
    // Same bounded logistic score mapping as the reference helper, not WDL.
    const int cp = line.mate ? (line.score > 0 ? 1000 : -1000) : qBound(-1000, line.score, 1000);
    const int estimate = qRound(100.0 / (1.0 + std::exp(-0.00368208 * cp)));
    const QString estimateLabel = QCoreApplication::translate("Position", "%1%").arg(estimate);
    const double winPercent = line.winPermille < 0 ? -1.0 : line.winPermille / 10.0;
    const QString winLabel = line.winPermille < 0 ? QString()
        : QCoreApplication::translate("Position", "%1%").arg(
              QLocale().toString(winPercent, 'f', line.winPermille % 10 ? 1 : 0));
    return {{"from", firstMove.left(2)}, {"to", firstMove.mid(2, 2)},
            {"winPercent", winPercent}, {"winLabel", winLabel},
            {"estimatePercent", estimate}, {"estimateLabel", estimateLabel},
            {"move", san.value(0)}, {"reply", san.value(1)}, {"line", san.join("  ")},
            {"depth", line.depth}, {"score", score}, {"uci", firstMove}, {"moves", continuation},
            {"plan", summarize(plans[0])}, {"replyPlan", summarize(plans[1])}};
}
