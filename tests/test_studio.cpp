// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "studio.h"

#include <QFileInfo>
#include <QTemporaryDir>
#include <QtTest>

class StudioTest : public QObject {
    Q_OBJECT
public:
    QString engine;

private slots:
    void missingEngineCanBeRemoved()
    {
        QTemporaryDir directory;
        QSettings store(directory.filePath("settings.ini"), QSettings::IniFormat);
        store.setValue("engines", QVariantList{QVariantMap{
            {"name", "Moved engine"}, {"path", directory.filePath("not-found")}
        }});

        Studio studio(store, {});
        QTRY_VERIFY(!studio.busy());
        QVERIFY(!studio.message().isEmpty());
        QCOMPARE(studio.engineIndex(), 0);
        studio.removeEngine();
        QVERIFY(studio.engines().isEmpty());
    }

    void playsMatchWithEachColorsElo()
    {
        QTemporaryDir directory;
        QFile fixture(directory.filePath("uci-fixture"));
        QVERIFY(fixture.open(QIODevice::WriteOnly));
        QVERIFY(fixture.write(R"UCI(#!/bin/sh
while IFS= read -r line; do
    case "$line" in
        uci)
            printf '%s\n' 'id name Elo fixture' \
                'option name UCI_LimitStrength type check default false' \
                'option name UCI_Elo type spin default 1500 min 1320 max 3190' uciok ;;
        isready) printf 'readyok\n' ;;
        'setoption name UCI_LimitStrength value true') limited=yes ;;
        'setoption name UCI_Elo value '*) elo=$(printf '%s' "$line" | cut -d' ' -f5) ;;
        position*) position=$line ;;
        go*)
            case "$limited:$elo:$position" in
                'yes:1780:'*' moves f2f3 e7e5 g2g4') printf 'bestmove d8h4\n' ;;
                'yes:1425:'*' moves f2f3 e7e5') printf 'bestmove g2g4\n' ;;
                'yes:1780:'*' moves f2f3') printf 'bestmove e7e5\n' ;;
                'yes:1425:'*' w KQkq - 0 1') printf 'bestmove f2f3\n' ;;
                *) printf 'bestmove (none)\n' ;;
            esac ;;
    esac
done
)UCI") > 0);
        fixture.close();
        QVERIFY(fixture.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner));

        QSettings store(directory.filePath("settings.ini"), QSettings::IniFormat);
        Studio studio(store, fixture.fileName());
        QTRY_VERIFY(!studio.busy());
        QCOMPARE(studio.eloMin(), 1320);
        studio.startStudy();
        studio.startMatch(true, -1, 1425, 1780);
        QTRY_VERIFY(!studio.scenarioPlaying());
        QCOMPARE(studio.history(), QStringList({"f3", "e5", "g4", "Qh4#"}));
        QVERIFY(studio.scenarioResult().contains("Black wins"));

        studio.seekMove(0);
        QCOMPARE(studio.cells(), Position().cells());
        studio.closeScenario();
        QVERIFY(studio.history().isEmpty());
        QCOMPARE(store.value("scenario/whiteElo").toInt(), 1425);
        QCOMPARE(store.value("scenario/blackElo").toInt(), 1780);
    }

    void liveAnalysisFollowsPosition()
    {
        QTemporaryDir directory;
        QFile fixture(directory.filePath("live-uci-fixture"));
        QVERIFY(fixture.open(QIODevice::WriteOnly));
        QVERIFY(fixture.write(R"UCI(#!/bin/sh
while IFS= read -r line; do
    case "$line" in
        uci) printf '%s\n' 'id name Live fixture' uciok ;;
        isready) printf 'readyok\n' ;;
        position*) position=$line ;;
        go*)
            case "$position" in
                *' moves e2e4 e7e5') move=g1f3 ;;
                *' moves e2e4'|*' b '*) move=e7e5 ;;
                *) move=g1f3 ;;
            esac
            printf 'info depth 8 score cp 20 pv %s\nbestmove %s\n' "$move" "$move" ;;
    esac
done
)UCI") > 0);
        fixture.close();
        QVERIFY(fixture.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner));
        QSettings store(directory.filePath("settings.ini"), QSettings::IniFormat);
        Studio studio(store, fixture.fileName());
        QTRY_VERIFY(!studio.busy());
        QVERIFY(studio.liveAnalysis());
        studio.startStudy();
        QTRY_VERIFY(!studio.variations().isEmpty() && !studio.otherVariations().isEmpty() && !studio.busy());
        QCOMPARE(studio.variations().first().toMap().value("uci").toString(), QString("g1f3"));

        QSignalSpy changes(&studio, &Studio::engineChanged);
        studio.clickSquare(52);
        QTest::qWait(400);
        QCOMPARE(changes.size(), 0);
        studio.clickSquare(36);
        QVERIFY(studio.variations().isEmpty());
        QTRY_VERIFY(!studio.variations().isEmpty() && !studio.busy());
        QCOMPARE(studio.variations().first().toMap().value("uci").toString(), QString("e7e5"));

        studio.setLiveAnalysis(false);
        QVERIFY(!store.value("analysis/live").toBool());
        studio.playCandidate("e7e5");
        QTest::qWait(400);
        QVERIFY(studio.variations().isEmpty());
        QVERIFY(!studio.busy());
        studio.setLiveAnalysis(true);
        QTRY_VERIFY(!studio.variations().isEmpty() && !studio.busy());
        studio.newGame(true);
        QTest::qWait(400);
        QVERIFY(!studio.busy());
        QVERIFY(studio.variations().isEmpty());
    }

    void gameEditorAndAnalysis()
    {
        if (!QFileInfo(engine).isExecutable())
            QSKIP("Run scripts/install-stockfish.sh first.");

        QTemporaryDir directory;
        QSettings store(directory.filePath("settings.ini"), QSettings::IniFormat);
        store.setValue("analysis/live", false); // Exercise the manual analysis workflow.
        Studio studio(store, engine);
        QTRY_VERIFY(!studio.busy());
        QCOMPARE(studio.engines().size(), 1);
        QVERIFY(studio.eloMin() > 0);
        studio.setElo(studio.eloMin());
        studio.newGame(true);
        studio.clickSquare(52);
        QVERIFY(studio.targets().contains("e4"));
        studio.clickSquare(36);
        QTRY_COMPARE(studio.history().size(), 2);
        QVERIFY(studio.whiteToMove());

        studio.startStudy();
        studio.beginEdit();
        studio.clearDraft(false);
        studio.clickSquare(4, "k");
        studio.clickSquare(60, "K");
        studio.clickSquare(55, "R");
        QVERIFY(studio.applyDraft(false, "-", "-"));
        QVERIFY(!studio.whiteToMove());
        studio.analyze(700);
        QTRY_VERIFY(!studio.busy());
        QVERIFY(!studio.variations().isEmpty());
        QVERIFY(!studio.otherVariations().isEmpty());
        const auto second = studio.otherVariations().first().toMap();
        QVERIFY(second.value("winPercent").toDouble() >= 0);
        QVERIFY(QRegularExpression("^[a-h][1-8]$").match(second.value("to").toString()).hasMatch());
        QVERIFY(!studio.whiteToMove());
        const auto first = studio.variations().first().toMap();
        QVERIFY(!first.value("move").toString().isEmpty());
        QVERIFY(!first.value("plan").toString().isEmpty());

        const QString before = studio.cells();
        studio.watchVariation(true, 0);
        QVERIFY(studio.scenarioOpen());
        QVERIFY(studio.scenarioPlaying());
        QVERIFY(studio.shownWhiteToMove());
        QCOMPARE(studio.moveIndex(), 0);
        QTRY_VERIFY(studio.moveIndex() > 0);
        studio.pauseScenario();
        studio.seekMove(studio.history().size());
        QCOMPARE(studio.moveIndex(), studio.history().size());
        QVERIFY(!studio.scenarioPlaying());
        studio.seekMove(0);
        QCOMPARE(studio.cells(), before);
        studio.closeScenario();
        QVERIFY(!studio.scenarioOpen());
        QVERIFY(!studio.whiteToMove());
        QCOMPARE(studio.cells(), before);
        QVERIFY(!studio.variations().isEmpty());

        studio.playCandidate(first.value("uci").toString());
        QVERIFY(studio.cells() != before);
        QVERIFY(studio.variations().isEmpty());
        QVERIFY(studio.otherVariations().isEmpty());

        studio.beginEdit();
        studio.clearDraft(false);
        studio.clickSquare(4, "k");
        studio.clickSquare(12, "R");
        studio.clickSquare(60, "K");
        QVERIFY(studio.applyDraft(false, "-", "-"));
        studio.analyze(300);
        QTRY_VERIFY(!studio.busy());
        QVERIFY(!studio.variations().isEmpty());
        QVERIFY(studio.otherVariations().isEmpty());
        QVERIFY(studio.otherAnalysisNote().contains("in check", Qt::CaseInsensitive));

        const QString additional = directory.filePath("second-uci");
        QVERIFY(QFile::copy(engine, additional));
        studio.addEngine(QUrl::fromLocalFile(additional));
        QTRY_COMPARE(studio.engines().size(), 2);
        QCOMPARE(studio.engineIndex(), 1);
        studio.selectEngine(0);
        QTRY_VERIFY(!studio.busy());
        Studio reopened(store, engine);
        QTRY_VERIFY(!reopened.busy());
        QCOMPARE(reopened.engines().size(), 2);
        QCOMPARE(reopened.engineIndex(), 0);
    }
};

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    StudioTest test;
    test.engine = app.arguments().value(1);
    return QTest::qExec(&test, QStringList{app.applicationName()});
}

#include "test_studio.moc"
