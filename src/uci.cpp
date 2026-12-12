// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "uci.h"

#include <QFileInfo>
#include <utility>
#include <algorithm>

Uci::~Uci()
{
    cancel();
}

void Uci::start(const QString &path, const QString &position, int elo,
                int variations, int milliseconds)
{
    cancel();
    engineName.clear();
    minimum = maximum = 0;
    multiPvMax = 1;
    supportsEloLimit = supportsWdl = searching = false;
    results.clear();
    positionCommand = position;
    searchMilliseconds = qMax(1, milliseconds);
    stopRequested = false;
    goCommand = QString("go movetime %1").arg(searchMilliseconds);
    requestedElo = elo;
    requestedVariations = variations;

    auto *job = new QProcess(this);
    process = job;
    job->setProgram(path);
    job->setWorkingDirectory(QFileInfo(path).absolutePath());
    job->setStandardErrorFile(QProcess::nullDevice());
    connect(job, &QProcess::started, this, [this] { send("uci"); });
    connect(job, &QProcess::readyReadStandardOutput, this, [this, job] {
        while (process == job && job->canReadLine())
            readLine(QString::fromUtf8(job->readLine()).simplified());
    });
    connect(job, &QProcess::errorOccurred, this, [this, job](QProcess::ProcessError) {
        fail(tr("Engine error · ") + job->errorString());
    });
    connect(job, &QProcess::finished, this, [this](int, QProcess::ExitStatus) {
        fail(tr("The engine closed without responding."));
    });
    deadline.setSingleShot(true);
    connect(&deadline, &QTimer::timeout, this, [this] {
        if (searching && !stopRequested) {
            stopRequested = true;
            send("stop");
            deadline.start(2000);
            return;
        }
        // Analysis can retain coherent PV data if the engine ignores stop.
        if (searching && requestedVariations > 1 && !lines().isEmpty()) {
            cancel();
            emit completed({});
            return;
        }
        fail(tr("The engine response timed out."));
    });
    deadline.start(5000);
    job->start();
}

void Uci::cancel()
{
    deadline.stop();
    disconnect(&deadline, nullptr, this, nullptr);
    if (auto *job = std::exchange(process, nullptr)) {
        job->disconnect(this);
        job->kill();
        job->waitForFinished(250);
        job->deleteLater();
    }
}

void Uci::fail(const QString &message)
{
    cancel();
    emit failed(message);
}

void Uci::send(const QString &command)
{
    process->write(command.toUtf8() + '\n');
}

void Uci::readLine(const QString &line)
{
    const auto tokens = line.split(' ');
    if (line.startsWith("id name ")) {
        engineName = line.mid(8);
    } else if (line.startsWith("option name UCI_LimitStrength type check")) {
        supportsEloLimit = true;
    } else if (line.startsWith("option name UCI_Elo type spin")) {
        minimum = tokens.value(tokens.indexOf("min") + 1).toInt();
        maximum = tokens.value(tokens.indexOf("max") + 1).toInt();
    } else if (line.startsWith("option name UCI_ShowWDL type check")) {
        supportsWdl = true;
    } else if (line.startsWith("option name MultiPV type spin")) {
        multiPvMax = qMax(1, tokens.value(tokens.indexOf("max") + 1).toInt());
    } else if (line == "uciok") {
        const bool limit = requestedElo > 0 && eloMin() > 0;
        if (supportsEloLimit)
            send(QString("setoption name UCI_LimitStrength value %1").arg(limit ? "true" : "false"));
        if (limit)
            send(QString("setoption name UCI_Elo value %1").arg(qBound(minimum, requestedElo, maximum)));
        if (multiPvMax > 1)
            send(QString("setoption name MultiPV value %1").arg(qMin(requestedVariations, multiPvMax)));
        if (supportsWdl && requestedVariations > 1)
            send("setoption name UCI_ShowWDL value true");
        send("isready");
    } else if (line == "readyok" && !searching) {
        if (positionCommand.isEmpty()) {
            cancel();
            emit completed({});
        } else {
            searching = true;
            send(positionCommand);
            send(goCommand);
            deadline.start(searchMilliseconds + 350);
        }
    } else if (searching && tokens.first() == "info" && tokens.value(1) != "string") {
        recordLine(tokens);
    } else if (searching && tokens.first() == "bestmove") {
        const QString move = tokens.value(1);
        cancel();
        emit completed(move);
    }
}

void Uci::recordLine(const QStringList &tokens)
{
    const int pv = tokens.indexOf("pv");
    const int score = tokens.indexOf("score");
    const int depth = tokens.indexOf("depth");
    const int rank = tokens.indexOf("multipv");
    if (pv < 0 || score < 0 || depth < 0 || pv + 1 >= tokens.size())
        return;
    const QString kind = tokens.value(score + 1);
    if ((kind != "cp" && kind != "mate") || tokens.contains("upperbound") || tokens.contains("lowerbound"))
        return;
    const int ply = tokens.value(depth + 1).toInt();
    int win = -1;
    const int wdl = tokens.indexOf("wdl");
    if (wdl >= 0 && wdl + 3 < pv) {
        bool winOk, drawOk, lossOk;
        const int w = tokens.at(wdl + 1).toInt(&winOk);
        const int d = tokens.at(wdl + 2).toInt(&drawOk);
        const int l = tokens.at(wdl + 3).toInt(&lossOk);
        if (winOk && drawOk && lossOk && w >= 0 && d >= 0 && l >= 0 &&
            w <= 1000 && d <= 1000 && l <= 1000 && w + d + l == 1000)
            win = w;
    }
    results[ply][rank < 0 ? 1 : tokens.value(rank + 1).toInt()] = {
        ply, tokens.value(score + 2).toInt(), kind == "mate", tokens.mid(pv + 1), win
    };
}

QList<EngineLine> Uci::lines() const
{
    // Keep alternatives from a single completed depth if the clock interrupted a search.
    qsizetype count = 0;
    QList<EngineLine> best;
    for (const auto &depth : results) {
        if (depth.contains(1) && depth.size() >= count) {
            count = depth.size();
            best = depth.values();
        }
    }
    // Rank from the analyzed side's perspective; faster wins and slower losses first.
    const auto value = [](const EngineLine &line) -> qint64 {
        const qint64 score = line.score;
        if (!line.mate)
            return std::clamp(score, qint64{-900000}, qint64{900000});
        return score > 0 ? qint64{1000000} - std::min(qint64{99999}, score)
                         : qint64{-1000000} + std::min(qint64{99999}, -score);
    };
    std::stable_sort(best.begin(), best.end(), [&](const EngineLine &a, const EngineLine &b) {
        return value(a) > value(b);
    });
    return best;
}
