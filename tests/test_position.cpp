// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "position.h"

#include <QtTest>

class PositionTest : public QObject {
    Q_OBJECT
private slots:
    void acceptsOnlyLegalMoves()
    {
        Position position;
        QCOMPARE(position.targets("e2"), QStringList({"e3", "e4"}));
        QVERIFY(!position.play("e2e5"));
        QVERIFY(position.play("e2e4"));
        QVERIFY(!position.whiteToMove());
        QCOMPARE(position.history(), QStringList({"e4"}));
        QVERIFY(position.command().endsWith(" moves e2e4"));
    }

    void validatesEditedPositions()
    {
        Position position;
        QString error;
        QVERIFY(!position.setup(QString(64, '-'), true, "-", "-", error));

        QString board(64, '-');
        board[4] = 'k';
        board[52] = 'Q';
        board[60] = 'K';
        QVERIFY(!position.setup(board, true, "-", "-", error));
        QVERIFY(position.setup(board, false, "-", "-", error));
        QVERIFY(position.command().contains(" b "));
        QVERIFY(!position.setup(board, false, "K", "-", error));
    }

    void rejectsUnreachableMaterial()
    {
        Position position;
        QString error;
        QString board = position.cells();
        board[43] = 'Q';
        board[57] = '-';
        QVERIFY(!position.setup(board, true, "KQkq", "-", error));
        board[51] = '-';
        QVERIFY(position.setup(board, true, "KQkq", "-", error));
    }

    void enPassantAndGameResult()
    {
        Position position;
        QString error;
        QString board(64, '-');
        board[4] = 'k';
        board[60] = 'K';
        board[27] = 'p';
        board[28] = 'P';
        QVERIFY(position.setup(board, true, "-", "d6", error));
        QVERIFY(position.play("e5d6"));
        QCOMPARE(position.cells().at(27), QChar('-'));

        position = Position();
        for (const auto move : {"f2f3", "e7e5", "g2g4", "d8h4"})
            QVERIFY(position.play(move));
        QVERIFY(position.finished());
        QVERIFY(position.status().contains("Black wins"));
    }

    void promotionAndCastling()
    {
        Position position;
        QString error;
        QString board(64, '-');
        board[4] = 'k';
        board[8] = 'P';
        board[60] = 'K';
        board[63] = 'R';
        QVERIFY(position.setup(board, true, "K", "-", error));
        QCOMPARE(position.promotions("a7", "a8").size(), 4);
        QVERIFY(position.targets("e1").contains("g1"));
        QVERIFY(position.play("e1g1"));
        QCOMPARE(position.history().last(), QString("O-O"));
    }

    void analysisFindsLaterPlans()
    {
        Position position;
        const auto card = position.describe({15, 21, false,
            {"g1f3", "g8f6", "g2g3", "g7g6", "f1g2", "f8g7", "e1g1", "e8g8"}});
        QVERIFY(card.value("plan").toString().contains("O-O"));
        QVERIFY(card.value("replyPlan").toString().contains("O-O"));
    }

    void referenceScoreEstimateIsSeparateFromWdl()
    {
        Position position;
        const auto neutral = position.describe({12, 0, false, {"e2e4"}, 150});
        QCOMPARE(neutral.value("estimatePercent").toInt(), 50);
        QCOMPARE(neutral.value("winPercent").toDouble(), 15.0);
        QCOMPARE(position.describe({12, 100, false, {"e2e4"}}).value("estimatePercent").toInt(), 59);
        QCOMPARE(position.describe({12, -100, false, {"e2e4"}}).value("estimatePercent").toInt(), 41);
        QCOMPARE(position.describe({12, 4, true, {"e2e4"}}).value("estimatePercent").toInt(), 98);
        QCOMPARE(position.describe({12, -4, true, {"e2e4"}}).value("estimatePercent").toInt(), 2);
    }

    void analysisExplainsLine()
    {
        Position position;
        const auto card = position.describe({12, 30, false, {"e2e4", "e7e5", "g1f3", "b8c6"}});
        QCOMPARE(card.value("move").toString(), QString("e4"));
        QCOMPARE(card.value("reply").toString(), QString("e5"));
        QVERIFY(card.value("line").toString().contains("Nf3"));
        QVERIFY(card.value("plan").toString().contains("central"));
    }
};

QTEST_GUILESS_MAIN(PositionTest)
#include "test_position.moc"
