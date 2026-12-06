#include "studio.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QStandardPaths>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("PiyonAtlas");
    QCoreApplication::setApplicationName("PiyonAtlas");
    app.setApplicationDisplayName("Piyon Atlası");
    QQuickStyle::setStyle("Material");

    QString stockfish;
    const QStringList candidates = {
        QDir(QCoreApplication::applicationDirPath()).filePath("engines/stockfish"),
        QStringLiteral(PIYON_ATLAS_SOURCE_DIR "/engines/stockfish"),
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
    Studio studio(settings, stockfish);
    QQmlApplicationEngine engine;
    engine.setInitialProperties({{"studio", QVariant::fromValue(&studio)}});
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("PiyonAtlas", "Main");
    return app.exec();
}
