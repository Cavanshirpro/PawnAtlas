// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "uci.h"

#include <QCoreApplication>
#include <QFileInfo>
#include <QSignalSpy>
#include <QtTest>

class UciTest : public QObject {
    Q_OBJECT
public:
    QString engine;

private slots:
    void handshakeAndSearch()
    {
        if (!QFileInfo(engine).isExecutable())
            QSKIP("Run scripts/install-stockfish.sh first.");

        Uci uci;
        QSignalSpy complete(&uci, &Uci::completed);
        QSignalSpy errors(&uci, &Uci::failed);
        uci.start(engine);
        QTRY_COMPARE(complete.size(), 1);
        QVERIFY(uci.name().contains("Stockfish"));
        QVERIFY(uci.eloMin() < uci.eloMax());

        const QString position = "position startpos moves e2e4";
        uci.start(engine, position, uci.eloMin());
        QTRY_COMPARE(complete.size(), 2);
        QVERIFY(QRegularExpression("^[a-h][1-8][a-h][1-8][qrbn]?$")
                    .match(complete.last().first().toString()).hasMatch());

        uci.start(engine, position, 0, 3, 500);
        QTRY_COMPARE(complete.size(), 3);
        QCOMPARE(uci.lines().size(), 3);
        QVERIFY(uci.lines().first().moves.size() > 1);
        QVERIFY(uci.lines().first().depth > 1);
        QVERIFY(uci.lines().first().winPermille >= 0);
        QVERIFY(errors.isEmpty());
    }

    void failureReleasesProcess()
    {
        Uci uci;
        QSignalSpy errors(&uci, &Uci::failed);
        uci.start("/no-such-piyon-atlas-engine");
        QTRY_COMPARE(errors.size(), 1);
        QVERIFY(!uci.busy());
    }
};

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    UciTest test;
    test.engine = app.arguments().value(1);
    return QTest::qExec(&test, QStringList{app.applicationName()});
}

#include "test_uci.moc"
