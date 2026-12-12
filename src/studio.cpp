// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#include "studio.h"

#include <QCoreApplication>
#include <QFileInfo>
#include <QLocale>
#include <utility>

namespace {
QString coordinate(int index)
{
    return QString("%1%2").arg(QChar('a' + index % 8)).arg(8 - index / 8);
}
}

Studio::Studio(QSettings &settings, const QString &stockfish, QObject *parent)
    : QObject(parent), settings(settings)
{
    liveEnabled = settings.value("analysis/live", true).toBool();
    const int savedTime = settings.value("analysis/time", 1000).toInt();
    liveTime = savedTime == 3000 || savedTime == 8000 ? savedTime : 1000;
    liveTimer.setSingleShot(true);
    liveTimer.setInterval(250);
    connect(&liveTimer, &QTimer::timeout, this, [this] {
        if (canAnalyzeLive() && !busy() && liveKey() != attemptedLiveKey)
            analyze(liveTime);
    });
    connect(this, &Studio::boardChanged, this, &Studio::syncLiveAnalysis);
    connect(this, &Studio::engineChanged, this, &Studio::syncLiveAnalysis);
    progressTimer.setInterval(180);
    connect(&progressTimer, &QTimer::timeout, this, &Studio::publishAnalysisProgress);
    connect(this, &Studio::engineChanged, this, [this] {
        if (analyzing()) {
            if (!progressTimer.isActive())
                progressTimer.start();
        } else {
            progressTimer.stop();
        }
    });
    setLanguage(settings.value("language", "en").toString());
    connect(&engine, &Uci::completed, this, &Studio::onResult);
    connect(&engine, &Uci::failed, this, [this](const QString &message) {
        if (job == Job::Probe && probeIndex >= 0) {
            active = probeIndex;
            strength = minimum = maximum = 0;
            saveEngines();
            clearAnalysis();
        }
        if (analyzing() && searchingOther) {
            otherNote = message;
            emit analysisChanged();
        } else {
            setMessage(message);
        }
        const bool wasMatch = job == Job::Match;
        job = Job::Idle;
        emit engineChanged();
        if (wasMatch)
            emit playbackChanged();
    });

    replayTimer.setInterval(600);
    connect(&replayTimer, &QTimer::timeout, this, [this] {
        showMove(moveIndex() + 1);
        if (moveIndex() == timeline().moveCount())
            pauseScenario();
    });

    const QString stockfishPath = QFileInfo(stockfish).canonicalFilePath();
    engineList = settings.value("engines").toList();
    bool found = false;
    for (int i = 0; i < engineList.size(); ++i)
        found |= enginePath(i) == stockfishPath;
    if (!stockfishPath.isEmpty() && !found && !settings.contains("engines"))
        engineList.append(QVariantMap{{"name", "Stockfish"}, {"path", stockfishPath}});

    const QString preferred = settings.value("activeEngine").toString();
    for (int i = 0; i < engineList.size(); ++i) {
        if (enginePath(i) == preferred) {
            selectEngine(i);
            return;
        }
    }
    if (!engineList.isEmpty())
        selectEngine(0);
}

QStringList Studio::targets() const
{
    return selectedSquare.isEmpty() ? QStringList() : position.targets(selectedSquare);
}

QString Studio::activity() const
{
    switch (job) {
    case Job::Probe: return tr("Connecting to engine");
    case Job::Reply: return tr("Engine is thinking");
    case Job::Match: return scenario->whiteToMove() ? tr("White is thinking") : tr("Black is thinking");
    case Job::Analysis:
        return position.whiteToMove() != searchingOther ? tr("Analyzing White") : tr("Analyzing Black");
    default: return {};
    }
}

void Studio::setLanguage(const QString &language)
{
    const QString next = language == "tr" ? "tr" : "en";
    if (next == currentLanguage)
        return;
    QCoreApplication::removeTranslator(&translator);
    currentLanguage = next;
    if (next == "tr" && translator.load(":/i18n/pawnatlas_tr.qm"))
        QCoreApplication::installTranslator(&translator);
    QLocale::setDefault(next == "tr" ? QLocale(QLocale::Turkish) : QLocale(QLocale::English, QLocale::UnitedStates));
    settings.setValue("language", next);

    if (!otherNote.isEmpty()) {
        if (!otherPosition)
            otherNote = tr("The king is in check. The other side cannot move first in this position.");
        else if (otherPosition->finished())
            otherNote = otherPosition->status();
    }
    refreshCards();
    emit languageChanged();
    emit boardChanged();
    emit analysisChanged();
    emit engineChanged();
}

void Studio::setElo(int elo)
{
    if (active < 0 || minimum == 0)
        return;
    strength = elo == 0 ? 0 : qBound(minimum, elo, maximum);
    auto item = engineList.at(active).toMap();
    item["elo"] = strength;
    engineList[active] = item;
    saveEngines();
    emit engineChanged();
}

void Studio::setMessage(const QString &message)
{
    notice = message;
    emit messageChanged();
}

void Studio::resetInteraction()
{
    selectedSquare.clear();
    pendingMove.clear();
    promotionOptions.clear();
    setMessage({});
}

void Studio::clearAnalysis()
{
    primaryLines.clear();
    alternateLines.clear();
    cards.clear();
    otherCards.clear();
    otherNote.clear();
    otherPosition.reset();
    searchingOther = false;
    emit analysisChanged();
}

void Studio::cancelSearch()
{
    if (job != Job::Reply && job != Job::Analysis && job != Job::Match)
        return;
    const bool wasMatch = job == Job::Match;
    if (job == Job::Analysis)
        attemptedLiveKey.clear();
    engine.cancel();
    job = Job::Idle;
    emit engineChanged();
    if (wasMatch)
        emit playbackChanged();
}

void Studio::seekMove(int moves)
{
    if (editing() || !pendingMove.isEmpty())
        return;
    pauseScenario();
    showMove(moves);
}

void Studio::showMove(int moves)
{
    const int index = qBound(0, moves, timeline().moveCount());
    if (index == moveIndex())
        return;

    if (index == timeline().moveCount())
        viewed.reset();
    else
        viewed = timeline().through(index);
    selectedSquare.clear();
    emit boardChanged();
}

const Position *Studio::analysisRoot(bool white) const
{
    if (white == position.whiteToMove())
        return &position;
    return otherPosition ? &*otherPosition : nullptr;
}

QVariantMap Studio::analysisCard(bool white, int index) const
{
    const auto &results = white == position.whiteToMove() ? cards : otherCards;
    return results.value(index).toMap();
}

void Studio::watchVariation(bool white, int index)
{
    if (mode != Mode::Study || reviewing() || scenarioOpen() || busy())
        return;
    const auto *root = analysisRoot(white);
    const auto moves = analysisCard(white, index).value("moves").toStringList();
    if (!root || moves.isEmpty())
        return;

    auto line = root->snapshot();
    for (const auto &move : moves) {
        if (!line.play(move))
            break;
    }
    if (line.moveCount() == 0)
        return;
    resetInteraction();
    viewed = line.through(0);
    scenario = std::move(line);
    emit boardChanged();
    resumeScenario();
}

QString Studio::scenarioResult() const
{
    return matchScenario() && scenario->finished() ? scenario->status() : QString();
}

int Studio::scenarioWhiteElo() const
{
    return qBound(minimum, settings.value("scenario/whiteElo", 1500).toInt(), maximum);
}

int Studio::scenarioBlackElo() const
{
    return qBound(minimum, settings.value("scenario/blackElo", 1900).toInt(), maximum);
}

void Studio::startMatch(bool white, int index, int whiteElo, int blackElo)
{
    if (mode != Mode::Study || reviewing() || scenarioOpen() || busy() ||
        finished() || active < 0 || minimum == 0)
        return;

    const auto *root = index < 0 ? &position : analysisRoot(white);
    if (!root)
        return;
    auto match = root->snapshot();
    if (index >= 0 && !match.play(analysisCard(white, index).value("uci").toString()))
        return;

    settings.setValue("scenario/whiteElo", qBound(minimum, whiteElo, maximum));
    settings.setValue("scenario/blackElo", qBound(minimum, blackElo, maximum));
    resetInteraction();
    engineMatch = true;
    scenario = std::move(match);
    emit boardChanged();
    emit engineChanged();
    resumeScenario();
}

void Studio::requestMatchMove()
{
    if (!matchScenario() || scenario->finished() || busy())
        return;
    job = Job::Match;
    const int elo = scenario->whiteToMove() ? scenarioWhiteElo() : scenarioBlackElo();
    engine.start(enginePath(active), scenario->command(), elo);
    emit engineChanged();
    emit playbackChanged();
}

void Studio::resumeScenario()
{
    if (!scenario || scenarioPlaying())
        return;
    if (matchScenario() && !scenario->finished()) {
        setMessage({});
        showMove(scenario->moveCount());
        requestMatchMove();
        return;
    }
    if (scenario->moveCount() == 0)
        return;
    if (moveIndex() == scenario->moveCount())
        showMove(0);
    replayTimer.start();
    emit playbackChanged();
}

void Studio::pauseScenario()
{
    if (job == Job::Match)
        cancelSearch();
    if (replayTimer.isActive()) {
        replayTimer.stop();
        emit playbackChanged();
    }
}

void Studio::closeScenario()
{
    if (!scenario)
        return;
    pauseScenario();
    scenario.reset();
    viewed.reset();
    engineMatch = false;
    setMessage({});
    emit boardChanged();
}

void Studio::newGame(bool white)
{
    closeScenario();
    cancelSearch();
    position = Position();
    viewed.reset();
    mode = Mode::Game;
    playerWhite = white;
    resetInteraction();
    clearAnalysis();
    emit boardChanged();
    if (!white && job != Job::Probe)
        requestReply();
}

void Studio::startStudy()
{
    if (mode == Mode::Study)
        return;
    cancelSearch();
    mode = Mode::Study;
    viewed.reset();
    resetInteraction();
    clearAnalysis();
    emit boardChanged();
}

void Studio::beginEdit()
{
    if (editing() || reviewing() || scenarioOpen())
        return;
    cancelSearch();
    clearAnalysis();
    draft = position.cells();
    mode = Mode::Edit;
    resetInteraction();
    emit boardChanged();
}

void Studio::clearDraft(bool startPosition)
{
    if (!editing())
        return;
    draft = startPosition ? Position().cells() : QString(64, '-');
    setMessage({});
    emit boardChanged();
}

bool Studio::applyDraft(bool white, const QString &castling, const QString &enPassant)
{
    if (!editing())
        return false;
    QString error;
    if (!position.setup(draft, white, castling, enPassant, error)) {
        setMessage(error);
        return false;
    }
    startStudy();
    return true;
}

void Studio::cancelEdit()
{
    if (editing())
        startStudy();
}

void Studio::clickSquare(int index, const QString &piece)
{
    if (index < 0 || index >= 64)
        return;
    if (editing()) {
        if (piece.size() == 1 && QString("PNBRQKpnbrqk-").contains(piece)) {
            draft[index] = piece.at(0);
            setMessage({});
            emit boardChanged();
        }
        return;
    }
    if (reviewing() || scenarioOpen() || finished() || !pendingMove.isEmpty() || (playing() && whiteToMove() != playerWhite))
        return;

    const auto square = coordinate(index);
    if (targets().contains(square)) {
        const auto options = position.promotions(selectedSquare, square);
        if (options.isEmpty()) {
            playMove(selectedSquare + square);
        } else {
            pendingMove = selectedSquare + square;
            promotionOptions = options;
            emit boardChanged();
        }
        return;
    }

    const auto cell = position.cells().at(index);
    const bool ownPiece = cell.isLetter() && (cell.isUpper() == whiteToMove());
    selectedSquare = ownPiece && selectedSquare != square ? square : QString();
    emit boardChanged();
}

void Studio::promote(const QString &piece)
{
    if (promotionOptions.contains(piece))
        playMove(pendingMove + piece);
}

void Studio::playCandidate(const QString &move)
{
    if (mode == Mode::Study && !reviewing() && !scenarioOpen())
        playMove(move);
}

void Studio::playMove(const QString &move)
{
    if (!position.play(move))
        return;
    cancelSearch();
    resetInteraction();
    clearAnalysis();
    emit boardChanged();
    if (playing() && whiteToMove() != playerWhite && !finished() && job != Job::Probe)
        requestReply();
}

void Studio::requestReply()
{
    if (!playing() || whiteToMove() == playerWhite || finished() || busy())
        return;
    if (active < 0) {
        setMessage(tr("Select a UCI engine."));
        return;
    }
    setMessage({});
    job = Job::Reply;
    engine.start(enginePath(active), position.command(), strength);
    emit engineChanged();
}

bool Studio::canAnalyzeLive() const
{
    return liveEnabled && mode == Mode::Study && !reviewing() &&
           !scenarioOpen() && !finished() && pendingMove.isEmpty() && active >= 0;
}

QString Studio::liveKey() const
{
    return enginePath(active) + QChar('\n') + position.command() + QChar('\n') + QString::number(liveTime);
}

void Studio::syncLiveAnalysis()
{
    if (!canAnalyzeLive()) {
        liveTimer.stop();
        queuedLiveKey.clear();
        if (mode != Mode::Study || active < 0)
            attemptedLiveKey.clear();
        if (liveEnabled && analyzing())
            cancelSearch();
        return;
    }
    const QString key = liveKey();
    if (busy() || key == attemptedLiveKey) {
        liveTimer.stop();
        queuedLiveKey.clear();
        return;
    }
    if (!liveTimer.isActive() || queuedLiveKey != key) {
        queuedLiveKey = key;
        liveTimer.start();
    }
}

void Studio::setLiveAnalysis(bool enabled)
{
    if (liveEnabled == enabled)
        return;
    liveEnabled = enabled;
    settings.setValue("analysis/live", enabled);
    attemptedLiveKey.clear();
    if (!enabled && analyzing())
        cancelSearch();
    emit liveAnalysisChanged();
    syncLiveAnalysis();
}

void Studio::setLiveAnalysisTime(int milliseconds)
{
    if (milliseconds != 1000 && milliseconds != 3000 && milliseconds != 8000)
        return;
    if (liveTime == milliseconds)
        return;
    liveTime = milliseconds;
    settings.setValue("analysis/time", liveTime);
    attemptedLiveKey.clear();
    if (liveEnabled && analyzing())
        cancelSearch();
    emit liveAnalysisChanged();
    syncLiveAnalysis();
}

void Studio::analyze(int milliseconds)
{
    if (mode != Mode::Study || reviewing() || scenarioOpen() || finished() || busy() || !pendingMove.isEmpty())
        return;
    if (active < 0) {
        setMessage(tr("Select a UCI engine."));
        return;
    }
    liveTimer.stop();
    queuedLiveKey.clear();
    attemptedLiveKey = liveKey();
    setMessage({});
    clearAnalysis();
    otherPosition = position.withOtherTurn();
    if (!otherPosition)
        otherNote = tr("The king is in check. The other side cannot move first in this position.");
    else if (otherPosition->finished())
        otherNote = otherPosition->status();
    analysisTime = qBound(300, milliseconds, 15000);
    job = Job::Analysis;
    engine.start(enginePath(active), position.command(), 0, 3, analysisTime);
    emit analysisChanged();
    emit engineChanged();
}

void Studio::stopAnalysis()
{
    if (liveEnabled)
        setLiveAnalysis(false);
    else if (job == Job::Analysis)
        cancelSearch();
}

QString Studio::enginePath(int index) const
{
    return engineList.value(index).toMap().value("path").toString();
}

void Studio::addEngine(const QUrl &file)
{
    if (busy() || scenarioOpen())
        return;
    const QFileInfo info(file.toLocalFile());
    if (!info.isFile() || !info.isExecutable()) {
        setMessage(tr("Select an executable UCI engine file."));
        return;
    }
    const QString path = info.canonicalFilePath();
    for (int i = 0; i < engineList.size(); ++i) {
        if (enginePath(i) == path) {
            selectEngine(i);
            return;
        }
    }
    probe(path, -1);
}

void Studio::selectEngine(int index)
{
    if (busy() || scenarioOpen() || index < 0 || index >= engineList.size())
        return;
    probe(enginePath(index), index);
}

void Studio::probe(const QString &path, int index)
{
    setMessage({});
    job = Job::Probe;
    attemptedLiveKey.clear();
    probePath = path;
    probeIndex = index;
    engine.start(path);
    emit engineChanged();
}

void Studio::removeEngine()
{
    if (busy() || scenarioOpen() || active < 0)
        return;
    const int next = qMin(active, static_cast<int>(engineList.size()) - 2);
    engineList.removeAt(active);
    active = -1;
    minimum = maximum = strength = 0;
    saveEngines();
    clearAnalysis();
    emit engineChanged();
    if (next >= 0)
        selectEngine(next);
}

void Studio::saveEngines()
{
    settings.setValue("engines", engineList);
    settings.setValue("activeEngine", enginePath(active));
}

void Studio::onResult(const QString &bestMove)
{
    const Job completed = std::exchange(job, Job::Idle);
    if (completed == Job::Probe) {
        auto item = engineList.value(probeIndex).toMap();
        item["path"] = probePath;
        item["name"] = engine.name().isEmpty() ? QFileInfo(probePath).fileName() : engine.name();
        if (probeIndex < 0) {
            active = static_cast<int>(engineList.size());
            engineList.append(item);
        } else {
            active = probeIndex;
            engineList[active] = item;
        }
        minimum = engine.eloMin();
        maximum = engine.eloMax();
        const int saved = item.value("elo", 1500).toInt();
        strength = minimum > 0 && saved > 0 ? qBound(minimum, saved, maximum) : 0;
        saveEngines();
        clearAnalysis();
        requestReply();
    } else if (completed == Job::Reply) {
        const auto oldHistorySize = position.history().size();
        playMove(bestMove);
        if (position.history().size() == oldHistorySize)
            setMessage(tr("The engine did not send a legal move."));
    } else if (completed == Job::Analysis) {
        collectAnalysis();
    } else if (completed == Job::Match) {
        if (scenario->play(bestMove)) {
            emit boardChanged();
            requestMatchMove();
        } else {
            setMessage(tr("The engine did not send a legal move for the match."));
        }
        emit playbackChanged();
    }
    emit engineChanged();
}

void Studio::refreshCards()
{
    const auto describe = [](const Position &root, const QList<EngineLine> &lines) {
        QVariantList result;
        for (const auto &line : lines) {
            const auto card = root.describe(line);
            if (!card.value("move").toString().isEmpty())
                result << card;
        }
        return result;
    };
    cards = describe(position, primaryLines);
    otherCards = otherPosition ? describe(*otherPosition, alternateLines) : QVariantList();
}

void Studio::publishAnalysisProgress()
{
    if (!analyzing() || !engine.busy())
        return;
    const auto next = engine.lines();
    if (next.isEmpty())
        return;
    auto &current = searchingOther ? alternateLines : primaryLines;
    const auto same = [](const EngineLine &a, const EngineLine &b) {
        return a.depth == b.depth && a.score == b.score && a.mate == b.mate &&
               a.moves == b.moves && a.winPermille == b.winPermille;
    };
    if (current.size() == next.size()) {
        bool unchanged = true;
        for (qsizetype i = 0; i < current.size(); ++i)
            unchanged &= same(current.at(i), next.at(i));
        if (unchanged)
            return;
    }
    current = next;
    refreshCards();
    emit analysisChanged();
}

void Studio::collectAnalysis()
{
    auto &lines = searchingOther ? alternateLines : primaryLines;
    lines = engine.lines();
    refreshCards();
    if ((searchingOther ? otherCards : cards).isEmpty()) {
        const QString message = tr("The engine did not return a variation for this side.");
        if (searchingOther)
            otherNote = message;
        else
            setMessage(message);
    }

    if (!searchingOther && otherPosition && otherNote.isEmpty()) {
        searchingOther = true;
        job = Job::Analysis;
        engine.start(enginePath(active), otherPosition->command(), 0, 3, analysisTime);
    }
    emit analysisChanged();
}
