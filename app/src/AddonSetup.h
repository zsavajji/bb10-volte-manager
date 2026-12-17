#ifndef ADDONSETUP_H
#define ADDONSETUP_H

#include <QObject>
#include <QProcess>
#include <QString>

/* Installs the addon zip and runs volte-cleanup.sh, as root. This cannot go through the daemon:
 * a first install has no daemon yet, and the cleanup removes it. So the app runs the commands
 * itself through AutoRoot v4's helper (/base/bin/__root, or the older /base/bin/u_root). The
 * helper takes no arguments: it becomes root and starts /bin/ksh, which reads its commands from
 * the helper's stdin until EOF. It always exits 0, so a run is judged by a marker line in its
 * output.
 */
class AddonSetup : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(bool rootAvailable READ rootAvailable CONSTANT)
    Q_PROPERTY(QString headline READ headline NOTIFY changed)
    Q_PROPERTY(QString output READ output NOTIFY changed)
    Q_PROPERTY(QString resultFile READ resultFile NOTIFY changed)

public:
    explicit AddonSetup(QObject *parent = 0);

    bool busy() const { return m_busy; }
    /* AutoRoot creates the helper only while its use.root flag is on. */
    bool rootAvailable() const { return !m_helper.isEmpty(); }
    QString headline() const { return m_headline; }
    /* The last 150 lines of the output; the saved file in Documents has all of it. */
    QString output() const { return m_output; }
    /* The name of the result file saved in Documents, empty until a run finished and was saved. */
    QString resultFile() const { return m_resultFile; }

public slots:
    /* Install or update the addon from a zip with AutoRoot's installer. */
    void install(const QString &zip);
    /* Run volte-cleanup.sh: apply removes, otherwise it only reports what it would remove. */
    void cleanup(bool apply);
    /* Run the bundled volte-debug.sh as root and save its files as one text in Documents: for when the
       daemon does not answer, or never finishes its own report. */
    void report();

signals:
    void changed();
    /* A run ended: ok if its output had the success marker; false also when the helper failed to start. */
    void finished(bool ok);
    /* The same for report(), which sends only this: file is the name in Documents, empty if not saved. */
    void reportFinished(bool ok, const QString &file);

private slots:
    void processFinished(int exitCode, QProcess::ExitStatus status);
    void processError(QProcess::ProcessError error);

private:
    /* Sends finished() or, for report(), reportFinished(). */
    void done(bool ok);
    void run(const QString &envName, const QString &envValue, const QString &commands,
             const QString &marker, const QString &resultFile, const QString &okHeadline,
             const QString &failHeadline);

    QString m_helper;
    QString m_headline;
    QString m_output;
    QString m_resultFile;
    QString m_marker;
    QString m_pendingFile;
    QString m_okHeadline;
    QString m_failHeadline;
    bool m_busy;
    bool m_report;
    QProcess m_process;
};

#endif /* ADDONSETUP_H */
