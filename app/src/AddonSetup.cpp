#include "AddonSetup.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcessEnvironment>
#include <QStringList>

#include <fcntl.h>
#include <unistd.h>

static const char *kDocuments = "/accounts/1000/shared/documents/";
static const int kOutputLines = 150;

AddonSetup::AddonSetup(QObject *parent)
    : QObject(parent), m_busy(false), m_report(false)
{
    /* AutoRoot v4 ships __root (setuid and setgid root); older setups have only u_root. */
    if (QFile::exists("/base/bin/__root"))
        m_helper = "/base/bin/__root";
    else if (QFile::exists("/base/bin/u_root"))
        m_helper = "/base/bin/u_root";

    m_process.setProcessChannelMode(QProcess::MergedChannels);
    connect(&m_process, SIGNAL(finished(int,QProcess::ExitStatus)),
            this, SLOT(processFinished(int,QProcess::ExitStatus)));
    connect(&m_process, SIGNAL(error(QProcess::ProcessError)),
            this, SLOT(processError(QProcess::ProcessError)));
}

/* The zip and script paths reach the root shell only in environment variables, never inside its
 * command text, so nothing the user picks can turn into a command and no quoting is needed. */
void AddonSetup::install(const QString &zip)
{
    QString path = zip;
    if (path.startsWith("file://"))
        path = path.mid(7);

    if (!QFileInfo(path).isFile() || !path.endsWith(".zip", Qt::CaseInsensitive)) {
        m_headline = tr("Not an addon zip: %1").arg(path);
        emit changed();
        return;
    }

    run("VOLTE_ZIP", path,
        "cd /\n"
        "/var/rootdata/installer \"$VOLTE_ZIP\" < /dev/null 2>&1\n",
        "Installation completed successfully.", "volte-install-result.txt",
        tr("Installed. VoLTE starts by itself in a minute or two: go back and tap Refresh. "
           "If it has not connected after a few minutes, restart the phone."),
        tr("The install failed: see the output below."));
}

void AddonSetup::cleanup(bool apply)
{
    const QString script = QDir::currentPath() + "/app/native/assets/volte-cleanup.sh";
    if (!QFile::exists(script)) {
        m_headline = tr("The cleanup script is missing from this app.");
        emit changed();
        return;
    }

    /* The shell refuses script files on untrusted paths, so the script is fed to sh on stdin. */
    run("VOLTE_SCRIPT", script,
        QString("cd /\n"
                "cat \"$VOLTE_SCRIPT\" | sh -s %1 2>&1\n").arg(apply ? "apply" : "check"),
        apply ? "Done. Copies are in" : "Nothing was changed.", "volte-cleanup-result.txt",
        apply ? tr("Cleaned up. Restart the phone to finish going back to stock; to use VoLTE again, then install the addon zip here.")
              : tr("Check finished: nothing was changed. The list below shows what Clean up would remove."),
        tr("The cleanup did not finish: see the output below."));
}

void AddonSetup::report()
{
    const QString script = QDir::currentPath() + "/app/native/assets/volte-debug.sh";
    if (m_busy || !QFile::exists(script)) {
        if (!m_busy)
            m_headline = tr("The debug script is missing from this app.");
        emit changed();
        emit reportFinished(false, QString());
        return;
    }

    /* The files are scrubbed by the script itself. A script that hangs is stopped after 4 minutes: the
       files it wrote by then show where it stopped, and the process list shows a daemon stuck in its own run. */
    m_report = true;
    run("VOLTE_SCRIPT", script,
        "D=/var/tmp/volte-debug-app\n"
        "rm -rf $D; mkdir -p $D\n"
        "cat \"$VOLTE_SCRIPT\" | sh -s $D > $D/script-output.txt 2>&1 &\n"
        "p=$!; n=0\n"
        "while kill -0 $p 2>/dev/null && [ $n -lt 240 ]; do sleep 1; n=$((n + 1)); done\n"
        "kill -0 $p 2>/dev/null && { echo \"volte-debug.sh still running after $n s: stopped\"; kill $p; sleep 1; }\n"
        "echo \"===== processes\"\n"
        "pidin arg 2>&1 | grep -e ims_manager -e volte -e qxdm -e tcpdump -e slog2info -e modem\n"
        "for f in $D/*; do echo \"===== ${f##*/}\"; cat \"$f\"; done\n"
        "rm -rf $D\n"
        "echo VOLTE_REPORT_END\n",
        "VOLTE_REPORT_END",
        QString("volte-debug-app-%1.txt").arg(QDateTime::currentDateTime().toString("yyyyMMdd-HHmm")),
        tr("Debug report saved in Documents."), tr("The debug report did not finish: see the output below."));
    /* run() gave up before starting (no root helper): it sent nothing. */
    if (!m_busy && m_report)
        done(false);
}

void AddonSetup::run(const QString &envName, const QString &envValue, const QString &commands,
                     const QString &marker, const QString &resultFile, const QString &okHeadline,
                     const QString &failHeadline)
{
    if (m_busy)
        return;
    if (m_helper.isEmpty()) {
        m_headline = tr("Root is not available: this needs AutoRoot v4 with root enabled (/var/rootdata/use.root).");
        emit changed();
        return;
    }
    const QString newapp = QDir::currentPath() + "/app/native/volte-newapp";
    if (!QFile::exists(newapp)) {
        m_headline = tr("The helper volte-newapp is missing from this app.");
        emit changed();
        return;
    }

    /* Only what the commands need. The app's own environment (a relative LD_LIBRARY_PATH, the
     * sandbox HOME and TMPDIR) must not leak into a root shell, nor into the daemon the
     * installer starts from it. */
    QProcessEnvironment env;
    env.insert("PATH", "/proc/boot:/bin:/usr/bin:/sbin:/usr/sbin:/base/bin");
    env.insert("HOME", "/root");
    env.insert(envName, envValue);
    /* The app must never be part of the daemon's life, and the installer starts the daemon. On
     * BB10 the system ends every process carrying an app's id when the app exits, and children
     * inherit it, so the commands are started through volte-newapp, which gives them a new id and
     * session. Their output goes to a file, not the pipe to this app, which the daemon would
     * otherwise keep writing to after the app has gone. The root shell only waits for the .done
     * file and prints it; if the app closes midway, the commands still finish. A daemon from an
     * older zip keeps writing to the removed file until reboot, harmlessly. */
    env.insert("VOLTE_CMD", commands);
    env.insert("VOLTE_NEWAPP", newapp);
    m_process.setProcessEnvironment(env);

    m_marker = marker;
    m_pendingFile = resultFile;
    m_okHeadline = okHeadline;
    m_failHeadline = failHeadline;
    m_output.clear();
    m_headline.clear();
    m_resultFile.clear();
    /* Busy before start(): a start that fails at once reports through processError() inside
     * start() itself, which must find the run in progress to end it. */
    m_busy = true;
    emit changed();

    /* Cascades leaves the app's navigator, GPU, screen, input and PPS connections open across
     * exec. Without this the root shell inherits them, and through the installer so do the
     * daemon and its ims_rrm; when the app exits, the system ends every process holding them.
     * QProcess makes its own pipes after this, so they are not affected. */
    for (long fd = 3, max = sysconf(_SC_OPEN_MAX); fd < max; ++fd)
        fcntl((int)fd, F_SETFD, FD_CLOEXEC);

    m_process.start(m_helper, QStringList());
    if (!m_busy)
        return;
    /* QProcess keeps what is written until the helper is running; closing the channel gives the
     * root shell its EOF once the commands are through, so it exits after them. */
    m_process.write(
        "cd /\n"
        "export VOLTE_OUT=/var/tmp/volte-setup.$$\n"
        /* The reason for a failed start is kept and shown. BB10 runs a copied file only once
         * pathtrust has trusted it, and a file it refused stays refused, as does a new file that
         * gets its inode: a refused copy is left in place, emptied, and the next try copies to
         * a new file. The helper returns non-zero only when nothing was started. */
        "E=/var/tmp/volte-newapp-err.$$\n"
        "started=0\n"
        "for n in 1 2 3; do\n"
        "H=/var/tmp/volte-newapp.$$.$n\n"
        "{ cp \"$VOLTE_NEWAPP\" \"$H\" && chmod 755 \"$H\" && /proc/boot/pathtrust \"!$H\"; } >>\"$E\" 2>&1\n"
        "if { \"$H\" sh -c 'sh -c \"$VOLTE_CMD\" </dev/null >\"$VOLTE_OUT\" 2>&1; "
        "mv \"$VOLTE_OUT\" \"$VOLTE_OUT.done\"' </dev/null; } >>\"$E\" 2>&1; then\n"
        "started=1\n"
        "rm -f \"$H\"\n"
        "break\n"
        "fi\n"
        ": >\"$H\"\n"
        "done\n"
        "if [ $started = 0 ]; then\n"
        "echo \"Could not start the commands as a new application (volte-newapp):\"\n"
        "cat \"$E\"\n"
        "rm -f \"$E\"\n"
        "exit\n"
        "fi\n"
        "rm -f \"$E\"\n"
        "while [ ! -f \"$VOLTE_OUT.done\" ]; do sleep 1; done\n"
        "cat \"$VOLTE_OUT.done\"\n"
        "rm -f \"$VOLTE_OUT.done\"\n");
    m_process.closeWriteChannel();
}

void AddonSetup::processFinished(int exitCode, QProcess::ExitStatus status)
{
    Q_UNUSED(exitCode);
    Q_UNUSED(status);
    if (!m_busy)
        return;

    /* The helper always exits 0, so only the output tells success from failure. */
    const QByteArray data = m_process.readAll();
    const QString text = QString::fromUtf8(data);
    const bool ok = text.contains(m_marker);

    QFile file(QString(kDocuments) + m_pendingFile);
    if (file.open(QIODevice::WriteOnly | QIODevice::Truncate) && file.write(data) == data.size())
        m_resultFile = m_pendingFile;
    file.close();

    const QStringList lines = text.split('\n');
    m_output = lines.size() > kOutputLines
                   ? QStringList(lines.mid(lines.size() - kOutputLines)).join("\n")
                   : text;

    if (text.trimmed().isEmpty())
        m_headline = tr("The root helper gave no output. Is root enabled in AutoRoot (/var/rootdata/use.root)?");
    else
        m_headline = ok ? m_okHeadline : m_failHeadline;

    m_busy = false;
    emit changed();
    done(ok);
}

/* Only a failed start needs handling here: after any other error finished() still follows. */
void AddonSetup::processError(QProcess::ProcessError error)
{
    if (error != QProcess::FailedToStart || !m_busy)
        return;
    m_headline = tr("Could not start the root helper %1: %2").arg(m_helper, m_process.errorString());
    m_busy = false;
    emit changed();
    done(false);
}

void AddonSetup::done(bool ok)
{
    if (m_report) {
        m_report = false;
        emit reportFinished(ok, m_resultFile);
    } else {
        emit finished(ok);
    }
}
