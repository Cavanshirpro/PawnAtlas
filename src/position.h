// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#pragma once

#include "uci.h"

#include <QVariantMap>
#include <chess.hpp>
#include <optional>

class Position {
public:
    Position();
    bool setup(const QString &cells, bool white, const QString &castling,
               const QString &enPassant, QString &error);
    bool play(const QString &uci);
    QString cells() const;
    QString fen() const;
    std::optional<Position> withOtherTurn() const;
    bool whiteToMove() const;
    QString command() const;
    QString status() const;
    bool finished() const { return board.isGameOver().first != chess::GameResultReason::NONE; }
    QStringList targets(const QString &from) const;
    QStringList promotions(const QString &from, const QString &to) const;
    Position through(int moves) const;
    Position snapshot() const;
    int firstPly() const;
    int moveCount() const { return static_cast<int>(uciHistory.size()); }
    QStringList history() const { return sanHistory; }
    QString lastMove() const { return uciHistory.value(uciHistory.size() - 1); }
    QVariantMap describe(const EngineLine &line) const;

private:
    QString initialFen;
    chess::Board board;
    QStringList uciHistory;
    QStringList sanHistory;
};
