#include "position.h"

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
    case static_cast<int>(PieceType::PAWN): return "Piyon";
    case static_cast<int>(PieceType::KNIGHT): return "At";
    case static_cast<int>(PieceType::BISHOP): return "Fil";
    case static_cast<int>(PieceType::ROOK): return "Kale";
    case static_cast<int>(PieceType::QUEEN): return "Vezir";
    case static_cast<int>(PieceType::KING): return "Şah";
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
        return {Mate, san + " ile matı tamamlamak."};
    if (move.typeOf() == Move::CASTLING)
        return {Safety, san + " ile şahı güvene alıp kaleyi oyuna katmak."};
    if (move.typeOf() == Move::PROMOTION)
        return {PassedPawn, san + " ile geçer piyonu terfi ettirmek."};
    if (before.at(move.to()) != Piece::NONE || move.typeOf() == Move::ENPASSANT)
        return {Capture, san + " ile " + target + " karesindeki taşı almak."};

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
            return {PassedPawn, san + " ile geçer piyonu terfi karesine yaklaştırmak."};
        if (file >= 2 && file <= 5)
            return {Center, san + " ile merkezdeki piyon dengesini değiştirmek."};
        return {PawnStructure, san + " ile " + target.left(1) + " hattındaki piyon yapısını değiştirmek."};
    }
    if (piece == PieceType::ROOK) {
        if (before.occ().count() == 3)
            return {Mate, san + " ile rakip şahın alanını kale ile daraltmak."};
        const auto pawns = after.pieces(PieceType::PAWN, Color::WHITE) |
                           after.pieces(PieceType::PAWN, Color::BLACK);
        if (!(pawns & Bitboard(0x0101010101010101ULL << file)))
            return {OpenFile, san + " ile kaleyi açık " + target.left(1) + " hattına yerleştirmek."};
    }
    if (piece == PieceType::KING && before.occ().count() <= 8) {
        if (before.occ().count() == 3 && before.us(side).count() == 1)
            return {Safety, san + " ile şahı rakibin mat ağına karşı hareketli tutmak."};
        if (Square::distance(move.to(), before.kingSq(~side)) <
            Square::distance(move.from(), before.kingSq(~side)))
            return {KingActivity, san + " ile oyun sonunda şahı rakibe yaklaştırmak."};
    }
    if ((piece == PieceType::KNIGHT || piece == PieceType::BISHOP) &&
        Square::back_rank(move.from(), side))
        return {Development, san + " ile " + (piece == PieceType::KNIGHT ? "atı" : "fili") + " geliştirip " + target + " karesinde etkinleştirmek."};
    return {Quiet, san + " ile " + namedPiece(piece).toLower() + " için " + target + " karesini kullanmak."};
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
        return reject("Tahtada iki renkten de tam bir şah bulunmalı.");
    for (const auto pawn : {QChar('P'), QChar('p')}) {
        if (cells.left(8).contains(pawn) || cells.right(8).contains(pawn))
            return reject("Piyonlar birinci veya sekizinci yataya yerleştirilemez.");
        if (cells.count(pawn) > 8)
            return reject("Bir renkte en fazla sekiz piyon olabilir.");
        const auto count = std::count_if(cells.begin(), cells.end(), [pawn](QChar cell) {
            return cell.isLetter() && cell.isUpper() == pawn.isUpper();
        });
        if (count > 16)
            return reject("Bir renkte en fazla 16 taş olabilir.");
        const QString pieces = pawn.isUpper() ? "NBRQ" : "nbrq";
        int promoted = 0;
        for (const QChar piece : pieces) {
            const qsizetype startingCount = piece.toLower() == 'q' ? 1 : 2;
            promoted += qMax<qsizetype>(0, cells.count(piece) - startingCount);
        }
        if (promoted > 8 - cells.count(pawn))
            return reject("Fazladan taşlar için yeterli piyon terfisi mümkün değil.");
    }

    if (!rightsPattern.match(castling).hasMatch())
        return reject("Rok hakları geçersiz.");
    const QString rights = "KQkq";
    const int rooks[] = {63, 56, 7, 0};
    for (int i = 0; i < 4; ++i) {
        const bool upper = i < 2;
        if (castling.contains(rights.at(i)) &&
            (cells.at(upper ? 60 : 4) != (upper ? 'K' : 'k') ||
             cells.at(rooks[i]) != (upper ? 'R' : 'r')))
            return reject("Rok hakkı için şah ve ilgili kale başlangıç karelerinde olmalı.");
    }

    const QString ep = enPassant.trimmed().isEmpty() ? "-" : enPassant.trimmed();
    if (ep != "-") {
        const QRegularExpression target(white ? "^[a-h]6$" : "^[a-h]3$");
        if (!target.match(ep).hasMatch())
            return reject("Geçerken alma karesi bu hamle sırası için geçersiz.");
        const int file = ep.at(0).unicode() - 'a';
        const int targetIndex = (white ? 16 : 40) + file;
        const int pawnIndex = targetIndex + (white ? 8 : -8);
        const int sourceIndex = targetIndex + (white ? -8 : 8);
        if (cells.at(targetIndex) != '-' || cells.at(sourceIndex) != '-' ||
            cells.at(pawnIndex) != (white ? 'p' : 'P'))
            return reject("Geçerken alma karesi ile piyon dizilimi uyuşmuyor.");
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
        return reject("Konum okunamadı.");
    if (candidate.isAttacked(candidate.kingSq(~candidate.sideToMove()), candidate.sideToMove()))
        return reject("Hamle sırası rakipteyken diğer şah tehdit altında olamaz.");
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
        return whiteToMove() ? "Şah mat · Siyah kazandı" : "Şah mat · Beyaz kazandı";
    case GameResultReason::STALEMATE: return "Pat · Berabere";
    case GameResultReason::INSUFFICIENT_MATERIAL: return "Yetersiz taş · Berabere";
    case GameResultReason::FIFTY_MOVE_RULE: return "50 hamle kuralı · Berabere";
    case GameResultReason::THREEFOLD_REPETITION: return "Üç konum tekrarı · Berabere";
    default:
        return (whiteToMove() ? QString("Beyazın sırası") : QString("Siyahın sırası"))
            + (board.inCheck() ? " · Şah" : "");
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
        : QLocale(QLocale::Turkish).toString(qAbs(whiteScore) / 100.0, 'f', 2));
    const auto firstMove = line.moves.value(0);
    const double winPercent = line.winPermille < 0 ? -1.0 : line.winPermille / 10.0;
    const QString winLabel = line.winPermille < 0 ? QString()
        : "%" + QLocale(QLocale::Turkish).toString(winPercent, 'f', line.winPermille % 10 ? 1 : 0);
    return {{"from", firstMove.left(2)}, {"to", firstMove.mid(2, 2)},
            {"winPercent", winPercent}, {"winLabel", winLabel},
            {"move", san.value(0)}, {"reply", san.value(1)}, {"line", san.join("  ")},
            {"depth", line.depth}, {"score", score}, {"uci", firstMove}, {"moves", continuation},
            {"plan", summarize(plans[0])}, {"replyPlan", summarize(plans[1])}};
}
