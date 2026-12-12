// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

#pragma once

#include "position.h"

#include <QSettings>
#include <QTranslator>
#include <QUrl>

class Studio : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)
    Q_PROPERTY(QString cells READ cells NOTIFY boardChanged)
    Q_PROPERTY(QString fen READ fen NOTIFY boardChanged)
    Q_PROPERTY(bool whiteToMove READ whiteToMove NOTIFY boardChanged)
    Q_PROPERTY(bool playing READ playing NOTIFY boardChanged)
    Q_PROPERTY(bool editing READ editing NOTIFY boardChanged)
    Q_PROPERTY(bool humanWhite READ humanWhite NOTIFY boardChanged)
    Q_PROPERTY(bool finished READ finished NOTIFY boardChanged)
    Q_PROPERTY(QString status READ status NOTIFY boardChanged)
    Q_PROPERTY(QString selected READ selected NOTIFY boardChanged)
    Q_PROPERTY(QString lastMove READ lastMove NOTIFY boardChanged)
    Q_PROPERTY(QStringList targets READ targets NOTIFY boardChanged)
    Q_PROPERTY(QStringList history READ history NOTIFY boardChanged)
    Q_PROPERTY(int moveIndex READ moveIndex NOTIFY boardChanged)
    Q_PROPERTY(int firstPly READ firstPly NOTIFY boardChanged)
    Q_PROPERTY(bool shownWhiteToMove READ shownWhiteToMove NOTIFY boardChanged)
    Q_PROPERTY(bool reviewing READ reviewing NOTIFY boardChanged)
    Q_PROPERTY(bool scenarioOpen READ scenarioOpen NOTIFY boardChanged)
    Q_PROPERTY(bool scenarioPlaying READ scenarioPlaying NOTIFY playbackChanged)
    Q_PROPERTY(bool matchScenario READ matchScenario NOTIFY boardChanged)
    Q_PROPERTY(QString scenarioResult READ scenarioResult NOTIFY boardChanged)
    Q_PROPERTY(int scenarioWhiteElo READ scenarioWhiteElo NOTIFY engineChanged)
    Q_PROPERTY(int scenarioBlackElo READ scenarioBlackElo NOTIFY engineChanged)
    Q_PROPERTY(QStringList promotionChoices READ promotionChoices NOTIFY boardChanged)
    Q_PROPERTY(QVariantList variations READ variations NOTIFY analysisChanged)
    Q_PROPERTY(QVariantList otherVariations READ otherVariations NOTIFY analysisChanged)
    Q_PROPERTY(QString otherAnalysisNote READ otherAnalysisNote NOTIFY analysisChanged)
    Q_PROPERTY(bool analyzing READ analyzing NOTIFY engineChanged)
    Q_PROPERTY(bool liveAnalysis READ liveAnalysis WRITE setLiveAnalysis NOTIFY liveAnalysisChanged)
    Q_PROPERTY(int liveAnalysisTime READ liveAnalysisTime WRITE setLiveAnalysisTime NOTIFY liveAnalysisChanged)
    Q_PROPERTY(QVariantList engines READ engines NOTIFY engineChanged)
    Q_PROPERTY(int engineIndex READ engineIndex NOTIFY engineChanged)
    Q_PROPERTY(int eloMin READ eloMin NOTIFY engineChanged)
    Q_PROPERTY(int eloMax READ eloMax NOTIFY engineChanged)
    Q_PROPERTY(int elo READ elo WRITE setElo NOTIFY engineChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY engineChanged)
    Q_PROPERTY(QString activity READ activity NOTIFY engineChanged)
    Q_PROPERTY(QString message READ message NOTIFY messageChanged)

public:
    Studio(QSettings &settings, const QString &stockfish, QObject *parent = nullptr);

    QString cells() const { return editing() ? draft : shown().cells(); }
    QString fen() const { return position.fen(); }
    bool whiteToMove() const { return position.whiteToMove(); }
    bool playing() const { return mode == Mode::Game; }
    bool editing() const { return mode == Mode::Edit; }
    bool humanWhite() const { return playerWhite; }
    bool finished() const { return position.finished(); }
    QString status() const { return editing() ? tr("Editing position") : shown().status(); }
    QString selected() const { return selectedSquare; }
    QString lastMove() const { return editing() ? QString() : shown().lastMove(); }
    QStringList targets() const;
    QStringList history() const { return timeline().history(); }
    int moveIndex() const { return shown().moveCount(); }
    int firstPly() const { return timeline().firstPly(); }
    bool shownWhiteToMove() const { return shown().whiteToMove(); }
    bool reviewing() const { return viewed.has_value(); }
    bool scenarioOpen() const { return scenario.has_value(); }
    bool scenarioPlaying() const { return replayTimer.isActive() || job == Job::Match; }
    bool matchScenario() const { return scenarioOpen() && engineMatch; }
    QString scenarioResult() const;
    int scenarioWhiteElo() const;
    int scenarioBlackElo() const;
    QStringList promotionChoices() const { return promotionOptions; }
    QVariantList variations() const { return cards; }
    QVariantList otherVariations() const { return otherCards; }
    QString otherAnalysisNote() const { return otherNote; }
    bool analyzing() const { return job == Job::Analysis; }
    bool liveAnalysis() const { return liveEnabled; }
    int liveAnalysisTime() const { return liveTime; }
    void setLiveAnalysis(bool enabled);
    void setLiveAnalysisTime(int milliseconds);
    QVariantList engines() const { return engineList; }
    int engineIndex() const { return active; }
    int eloMin() const { return minimum; }
    int eloMax() const { return maximum; }
    int elo() const { return strength; }
    bool busy() const { return engine.busy(); }
    QString activity() const;
    QString message() const { return notice; }

    QString language() const { return currentLanguage; }
    void setLanguage(const QString &language);
    void setElo(int elo);

    Q_INVOKABLE void seekMove(int moves);
    Q_INVOKABLE void watchVariation(bool white, int index);
    Q_INVOKABLE void startMatch(bool white, int index, int whiteElo, int blackElo);
    Q_INVOKABLE void resumeScenario();
    Q_INVOKABLE void pauseScenario();
    Q_INVOKABLE void closeScenario();
    Q_INVOKABLE void newGame(bool white);
    Q_INVOKABLE void startStudy();
    Q_INVOKABLE void beginEdit();
    Q_INVOKABLE void clearDraft(bool startPosition);
    Q_INVOKABLE bool applyDraft(bool white, const QString &castling, const QString &enPassant);
    Q_INVOKABLE void cancelEdit();
    Q_INVOKABLE void clickSquare(int index, const QString &piece = {});
    Q_INVOKABLE void promote(const QString &piece);
    Q_INVOKABLE void playCandidate(const QString &uci);
    Q_INVOKABLE void requestReply();
    Q_INVOKABLE void analyze(int milliseconds);
    Q_INVOKABLE void stopAnalysis();
    Q_INVOKABLE void addEngine(const QUrl &file);
    Q_INVOKABLE void selectEngine(int index);
    Q_INVOKABLE void removeEngine();

signals:
    void languageChanged();
    void boardChanged();
    void analysisChanged();
    void liveAnalysisChanged();
    void playbackChanged();
    void engineChanged();
    void messageChanged();

private:
    enum class Mode { Game, Study, Edit };
    enum class Job { Idle, Probe, Reply, Analysis, Match };

    void setMessage(const QString &message);
    void resetInteraction();
    void playMove(const QString &move);
    void clearAnalysis();
    void cancelSearch();
    void syncLiveAnalysis();
    bool canAnalyzeLive() const;
    QString liveKey() const;
    QString enginePath(int index) const;
    void probe(const QString &path, int index);
    void saveEngines();
    void onResult(const QString &bestMove);
    void collectAnalysis();
    void publishAnalysisProgress();
    void refreshCards();
    void requestMatchMove();

    void showMove(int moves);
    const Position *analysisRoot(bool white) const;
    QVariantMap analysisCard(bool white, int index) const;
    const Position &timeline() const { return scenario ? *scenario : position; }
    const Position &shown() const { return viewed ? *viewed : timeline(); }

    QSettings &settings;
    Position position;
    std::optional<Position> viewed;
    std::optional<Position> scenario;
    QTimer replayTimer;
    QTimer liveTimer;
    QTimer progressTimer;
    bool liveEnabled = true;
    int liveTime = 1000;
    QString attemptedLiveKey;
    QString queuedLiveKey;
    bool engineMatch = false;
    Mode mode = Mode::Game;
    bool playerWhite = true;
    QString draft;
    QString selectedSquare;
    QString pendingMove;
    QStringList promotionOptions;
    QVariantList cards;
    QVariantList otherCards;
    QList<EngineLine> primaryLines;
    QList<EngineLine> alternateLines;
    QString otherNote;
    std::optional<Position> otherPosition;
    bool searchingOther = false;
    int analysisTime = 0;
    QVariantList engineList;
    int active = -1;
    int strength = 0;
    int minimum = 0;
    int maximum = 0;
    Job job = Job::Idle;
    QString probePath;
    int probeIndex = -1;
    QString notice;
    QString currentLanguage;
    QTranslator translator;
    Uci engine;
};
