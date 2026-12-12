// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "studio.h"

#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickItem>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTemporaryDir>
#include <QtTest>

class UiTest : public QObject {
    Q_OBJECT
public:
    QString source;
    QString build;

private:
    static QQuickItem *findItem(QQuickItem *root, const QString &name)
    {
        if (root->objectName() == name)
            return root;
        for (auto *child : root->childItems()) {
            if (auto *result = findItem(child, name))
                return result;
        }
        return nullptr;
    }

    static void click(QQuickWindow *window, const QString &name)
    {
        QTest::qWait(20); // Let any pending layout update settle before reading the click point.
        auto *item = findItem(window->contentItem(), name);
        QVERIFY2(item && item->isVisible() && item->isEnabled(), qPrintable(name));
        const auto point = item->mapToScene(QPointF(item->width() / 2, item->height() / 2)).toPoint();
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, point);
    }

private slots:
    void loadsWithoutAnEngine()
    {
        QTest::failOnWarning(QRegularExpression("Binding loop|TypeError|ReferenceError|Invalid property assignment"));
        QTemporaryDir directory;
        QVERIFY(directory.isValid());
        QSettings settings(directory.filePath("settings.ini"), QSettings::IniFormat);
        Studio studio(settings, {});
        QQmlApplicationEngine qml;
        qml.setInitialProperties({{"studio", QVariant::fromValue(&studio)}});
        qml.load(QUrl::fromLocalFile(QDir(source).filePath("qml/Main.qml")));
        QCOMPARE(qml.rootObjects().size(), 1);
        auto *window = qobject_cast<QQuickWindow *>(qml.rootObjects().first());
        QVERIFY(window);
        QVERIFY(findItem(window->contentItem(), "square_e2"));
    }

    void playAndAnalyzeAnEditedBoard()
    {
        QTest::failOnWarning(QRegularExpression("Binding loop|TypeError|ReferenceError"));
        const auto enginePath = QDir(source).filePath("engines/stockfish");
        if (!QFileInfo(enginePath).isExecutable())
            QSKIP("Run scripts/install-stockfish.sh first.");

        QTemporaryDir directory;
        QSettings settings(directory.filePath("settings.ini"), QSettings::IniFormat);
        Studio studio(settings, enginePath);
        QQmlApplicationEngine qml;
        connect(&studio, &Studio::languageChanged, &qml, &QQmlApplicationEngine::retranslate);
        qml.setInitialProperties({{"studio", QVariant::fromValue(&studio)}});
        qml.load(QUrl::fromLocalFile(QDir(source).filePath("qml/Main.qml")));
        QCOMPARE(qml.rootObjects().size(), 1);
        auto *window = qobject_cast<QQuickWindow *>(qml.rootObjects().first());
        QVERIFY(window);
        QVERIFY(QTest::qWaitForWindowExposed(window));
        QTRY_VERIFY(!studio.busy());
        auto *gameTab = findItem(window->contentItem(), "gameTab");
        QVERIFY(gameTab);
        QCOMPARE(gameTab->property("text").toString(), QString("Play"));
        studio.setLanguage("tr");
        QCOMPARE(studio.status(), QString("Beyazın sırası"));
        QTRY_COMPARE(gameTab->property("text").toString(), QString("Oyun"));
        studio.setLanguage("en");
        QTRY_COMPARE(gameTab->property("text").toString(), QString("Play"));
        auto *fullStrength = findItem(window->contentItem(), "fullStrength");
        QVERIFY(fullStrength);
        QVERIFY(!fullStrength->property("checked").toBool());
        click(window, "fullStrength");
        QTRY_COMPARE(studio.elo(), 0);
        click(window, "fullStrength");
        QTRY_VERIFY(studio.elo() >= studio.eloMin());
        QTest::qWait(250); // Let the Material check animation settle for the preview.
        QVERIFY(window->grabWindow().save(QDir(build).filePath("game-preview.png")));

        click(window, "square_e2");
        QCOMPARE(studio.selected(), QString("e2"));
        click(window, "square_e4");
        QTRY_COMPARE(studio.history().size(), 2);
        const QString liveBoard = studio.cells();
        click(window, "previousMove");
        QTRY_COMPARE(studio.moveIndex(), 1);
        QVERIFY(studio.cells() != liveBoard);
        QVERIFY(!studio.shownWhiteToMove());
        click(window, "previousMove");
        QTRY_COMPARE(studio.moveIndex(), 0);
        QCOMPARE(studio.cells(), Position().cells());
        click(window, "nextMove");
        click(window, "nextMove");
        QTRY_COMPARE(studio.cells(), liveBoard);
        click(window, "studyTab");
        QTRY_VERIFY(!studio.playing());
        click(window, "editPosition");
        QTRY_VERIFY(studio.editing());
        click(window, "clearBoard");
        QCOMPARE(studio.cells(), QString(64, '-'));
        click(window, "piece_k");
        click(window, "square_e8");
        click(window, "piece_K");
        click(window, "square_e1");
        click(window, "piece_R");
        click(window, "square_h2");
        QVERIFY(window->grabWindow().save(QDir(build).filePath("editor-preview.png")));
        click(window, "applyPosition");
        QTRY_VERIFY_WITH_TIMEOUT(!studio.editing(), 1000);
        QTRY_VERIFY_WITH_TIMEOUT(!studio.variations().isEmpty() && !studio.otherVariations().isEmpty() && !studio.busy(), 9000);
        // Keep the remaining scenario and manual controls deterministic.
        click(window, "liveAnalysis");
        QVERIFY(!studio.liveAnalysis());
        QVERIFY(!studio.variations().isEmpty());
        QVERIFY(!studio.otherVariations().isEmpty());
        const auto white = studio.variations().first().toMap();
        const auto black = studio.otherVariations().first().toMap();
        const auto root = window->contentItem();
        const QString whiteSource = "suggestion_from_" + white.value("from").toString() + "_0";
        const QString blackSource = "suggestion_from_" + black.value("from").toString() + "_0";
        const QString blackEstimate = "suggestion_win_" + black.value("to").toString() + "_0";

        QTRY_VERIFY(findItem(root, whiteSource));
        QTRY_VERIFY(!findItem(root, blackSource));
        QTRY_VERIFY(findItem(root, "whiteCandidate_0"));
        QTRY_VERIFY(!findItem(root, "blackCandidate_0"));
        click(window, "blackAnalysis");
        QTRY_VERIFY(!findItem(root, whiteSource));
        QTRY_VERIFY(findItem(root, blackSource));
        QTRY_VERIFY(!findItem(root, "whiteCandidate_0"));
        QTRY_VERIFY(findItem(root, "blackCandidate_0"));
        auto *estimate = findItem(root, blackEstimate);
        QVERIFY(estimate && estimate->isVisible());
        QCOMPARE(estimate->property("text").toString(), black.value("estimateLabel").toString());
        QVERIFY(studio.whiteToMove());
        click(window, "autoAnalysis");
        QTRY_VERIFY(findItem(root, whiteSource));
        QTRY_VERIFY(!findItem(root, blackSource));
        QVERIFY(window->grabWindow().save(QDir(build).filePath("analysis-preview.png")));
        click(window, "watchVariation");
        QTRY_VERIFY(studio.scenarioOpen());
        QTRY_VERIFY(studio.moveIndex() > 0);
        click(window, "toggleScenario");
        QVERIFY(!studio.scenarioPlaying());
        click(window, "previousMove");
        QTRY_COMPARE(studio.moveIndex(), 0);
        click(window, "nextMove");
        QTRY_COMPARE(studio.moveIndex(), 1);
        QVERIFY(window->grabWindow().save(QDir(build).filePath("scenario-preview.png")));
        click(window, "closeScenario");
        QTRY_VERIFY(!studio.scenarioOpen());

        click(window, "matchSettings");
        auto *whiteSpin = findItem(root, "whiteScenarioElo");
        auto *blackSpin = findItem(root, "blackScenarioElo");
        QVERIFY(whiteSpin && whiteSpin->isVisible());
        QVERIFY(blackSpin && blackSpin->isVisible());
        const auto typeElo = [window](QQuickItem *spin, const QString &digits) {
            auto *editor = qvariant_cast<QQuickItem *>(spin->property("contentItem"));
            QVERIFY(editor);
            editor->forceActiveFocus();
            QTest::keyClick(window, Qt::Key_A, Qt::ControlModifier);
            for (const auto digit : digits)
                QTest::keyClick(window, static_cast<Qt::Key>(digit.unicode()));
            QTest::keyClick(window, Qt::Key_Return);
        };
        typeElo(whiteSpin, "1430");
        typeElo(blackSpin, "1830");
        QCOMPARE(whiteSpin->property("value").toInt(), 1430);
        QCOMPARE(blackSpin->property("value").toInt(), 1830);
        click(window, "startMatch");
        QTRY_VERIFY(studio.matchScenario());
        QCOMPARE(studio.scenarioWhiteElo(), 1430);
        QCOMPARE(studio.scenarioBlackElo(), 1830);
        QTRY_VERIFY(studio.history().size() >= 2);
        QCOMPARE(studio.history().first(), white.value("move").toString());
        click(window, "toggleScenario");
        QTRY_VERIFY(!studio.scenarioPlaying());
        QVERIFY(window->grabWindow().save(QDir(build).filePath("match-preview.png")));
        click(window, "closeScenario");
        QTRY_VERIFY(!studio.scenarioOpen());

        click(window, "editPosition");
        click(window, "piece_P");
        click(window, "square_a7");
        click(window, "applyPosition");
        QTRY_VERIFY(!studio.editing());
        click(window, "square_a7");
        click(window, "square_a8");
        QTRY_COMPARE(studio.promotionChoices().size(), 4);
        click(window, "promote_q");
        QTRY_COMPARE(studio.cells().at(0), QChar('Q'));
    }
};

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QQuickStyle::setStyle("Material");
    UiTest test;
    test.source = app.arguments().value(1);
    test.build = app.arguments().value(2);
    return QTest::qExec(&test, QStringList{app.applicationName()});
}

#include "test_ui.moc"
