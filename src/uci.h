// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#pragma once

#include <QMap>
#include <QProcess>
#include <QStringList>
#include <QTimer>

struct EngineLine {
    int depth;
    int score;
    bool mate;
    QStringList moves;
    int winPermille = -1;
};

class Uci : public QObject {
    Q_OBJECT
public:
    ~Uci() override;
    void start(const QString &path, const QString &position = {}, int elo = 0,
               int variations = 1, int milliseconds = 350);
    void cancel();

    bool busy() const { return process != nullptr; }
    QString name() const { return engineName; }
    int eloMin() const { return supportsEloLimit && minimum <= maximum ? minimum : 0; }
    int eloMax() const { return eloMin() > 0 ? maximum : 0; }
    QList<EngineLine> lines() const;

signals:
    void completed(const QString &bestmove);
    void failed(const QString &message);

private:
    void readLine(const QString &line);
    void recordLine(const QStringList &tokens);
    void fail(const QString &message);
    void send(const QString &command);

    QProcess *process = nullptr;
    QTimer deadline;
    QString engineName;
    QString positionCommand;
    QString goCommand;
    int requestedElo = 0;
    int requestedVariations = 1;
    int minimum = 0;
    int maximum = 0;
    int multiPvMax = 1;
    bool supportsEloLimit = false;
    bool supportsWdl = false;
    bool searching = false;
    bool stopRequested = false;
    int searchMilliseconds = 350;
    QMap<int, QMap<int, EngineLine>> results;
};
