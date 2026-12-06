// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "studio.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QStandardPaths>
#include <QTimer>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("PawnAtlas");
    QCoreApplication::setApplicationName("PawnAtlas");
    app.setApplicationDisplayName("PawnAtlas");
    QQuickStyle::setStyle("Material");

    QString stockfish;
    const QStringList candidates = {
        QDir(QCoreApplication::applicationDirPath()).filePath("engines/stockfish"),
        QStringLiteral(PAWNATLAS_SOURCE_DIR "/engines/stockfish"),
        QStandardPaths::findExecutable("stockfish"),
        QStringLiteral("/usr/games/stockfish")
    };
    for (const auto &candidate : candidates) {
        if (QFileInfo(candidate).isExecutable()) {
            stockfish = candidate;
            break;
        }
    }

    QSettings settings;
    if (settings.allKeys().isEmpty()) {
        const QSettings previous("PiyonAtlas", "PiyonAtlas");
        for (const auto &key : previous.allKeys())
            settings.setValue(key, previous.value(key));
    }
    Studio studio(settings, stockfish);
    QQmlApplicationEngine engine;
    engine.setInitialProperties({{"studio", QVariant::fromValue(&studio)}});
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    QObject::connect(&studio, &Studio::languageChanged, &engine, &QQmlApplicationEngine::retranslate);
    engine.load(QUrl("qrc:/qt/qml/PawnAtlas/qml/Main.qml"));
    if (app.arguments().contains("--smoke-test") && !engine.rootObjects().isEmpty())
        QTimer::singleShot(0, &app, &QCoreApplication::quit);
    return app.exec();
}
