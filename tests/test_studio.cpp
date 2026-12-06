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

    void gameEditorAndAnalysis()
    {
        if (!QFileInfo(engine).isExecutable())
            QSKIP("Run scripts/install-stockfish.sh first.");

        QTemporaryDir directory;
        QSettings store(directory.filePath("settings.ini"), QSettings::IniFormat);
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
        QVERIFY(studio.otherAnalysisNote().contains("şah", Qt::CaseInsensitive));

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
