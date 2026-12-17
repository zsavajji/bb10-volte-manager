#include "VolteSettings.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QStringList>
#include <QTextStream>

/* The request goes in the app's own sandbox (QDir::homePath() is its data folder): only this app
   and root can write there, so no other app can send the root daemon a request. The status stays
   in the shared folder, where the daemon writes it as root. */
static QString requestPath()
{
    return QDir::homePath() + "/volte-domain.request";
}
static const char *kStatusPath = "/accounts/1000/shared/documents/volte-domain.status";
/* World-readable, so the app can see it; the installer leaves it in every install. */
static const char *kAddonStart = "/var/addons/volte/init/start.sh";
/* 0.7 s each: 4 minutes for a debug bundle, but 42 s without the daemon taking the request means it is not running. */
static const int kDebugPolls = 340;
static const int kUnansweredPolls = 60;

QString VolteSettings::daemonState() const
{
    return QFile::exists(kAddonStart) ? m_daemonState : QString("missing");
}

VolteSettings::VolteSettings(QObject *parent)
    : QObject(parent), m_busy(false), m_polling(false), m_debugPending(false), m_pollsLeft(0)
{
    m_timer.setInterval(700);
    connect(&m_timer, SIGNAL(timeout()), this, SLOT(poll()));
}

void VolteSettings::open()
{
    readStatus();
    /* The daemon reads the sip buffer only when asked: one scan per app open. */
    writeRequest(QString(), true);
}

void VolteSettings::refresh()
{
    writeRequest(QString(), true);
}

void VolteSettings::debugLog()
{
    QString stamp = QString::number(QDateTime::currentMSecsSinceEpoch());

    QFile file(requestPath());
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        m_message = tr("Cannot write %1").arg(requestPath());
        emit changed();
        return;
    }

    QTextStream out(&file);
    out << "debug=1\n";
    out << "request=" << stamp << "\n";
    out.flush();
    file.close();

    m_sentRequest = stamp;
    m_daemonState = "checking";
    m_debugPending = true;
    setBusy(true);
    /* A -debug package's bundle can take over two minutes (it waits up to 90 s for the modem log). */
    m_pollsLeft = kDebugPolls;
    m_polling = true;
    m_timer.start();
}

void VolteSettings::apply(const QString &mode)
{
    if (mode != "auto" && mode != "tel" && mode != "sip-imsi" && mode != "sip-learned" &&
        mode != "off")
        return;
    writeRequest(mode, false);
}

void VolteSettings::setKnob(const QString &name, bool on)
{
    if (name.isEmpty() || name.contains(':') || name.contains('\n'))
        return;
    writeRequest(QString(), false, "knob=" + name + ":" + (on ? "1" : "0"));
}

void VolteSettings::setKnobValue(const QString &name, const QString &value)
{
    if (name.isEmpty() || name.contains(':') || name.contains('\n') || value.contains('\n'))
        return;
    writeRequest(QString(), false, "knob=" + name + ":" + value);
}

void VolteSettings::restartIms()
{
    writeRequest(QString(), false, "action=restart");
}

void VolteSettings::fetchCarrierList()
{
    writeRequest(QString(), false, "action=fetch");
}

void VolteSettings::writeRequest(const QString &mode, bool refreshOnly, const QString &extraLine)
{
    QString stamp = QString::number(QDateTime::currentMSecsSinceEpoch());

    QFile file(requestPath());
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        m_message = tr("Cannot write %1").arg(requestPath());
        emit changed();
        return;
    }

    QTextStream out(&file);
    if (!mode.isEmpty())
        out << "mode=" << mode << "\n";
    if (refreshOnly)
        out << "refresh=1\n";
    if (!extraLine.isEmpty())
        out << extraLine << "\n";
    out << "request=" << stamp << "\n";
    out.flush();
    file.close();

    m_sentRequest = stamp;
    /* Nothing would answer: no spinner, and daemonState() says "missing". */
    if (!QFile::exists(kAddonStart)) {
        emit changed();
        return;
    }
    m_daemonState = "checking";
    setBusy(true);
    /* A refresh is answered within seconds, even from the daemon's busy waits, so 42 s without an
       answer means the daemon is not running. Other requests may run recovery attempts and a
       radio cycle. */
    m_pollsLeft = refreshOnly ? 60 : 600;
    m_polling = true;
    m_timer.start();
}

void VolteSettings::poll()
{
    readStatus();

    /* Stop once the daemon has echoed this request and is no longer applying, or on timeout. */
    /* The daemon writes the request id as soon as it takes the request, "applying" while the bundle is made. */
    bool taken = m_statusRequest == m_sentRequest;
    bool timedOut = --m_pollsLeft <= 0 ||
                    (m_debugPending && !taken && kDebugPolls - m_pollsLeft >= kUnansweredPolls);
    bool echoed = taken && m_state != "applying";
    if (!timedOut && !echoed)
        return;

    m_timer.stop();
    m_polling = false;
    if (timedOut && m_daemonState != "running")
        m_daemonState = "silent";
    setBusy(false);
    if (m_debugPending) {
        m_debugPending = false;
        emit debugFinished(echoed && m_debugState == "done", m_debugFile);
    }
}

void VolteSettings::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit changed();
}

void VolteSettings::readStatus()
{
    QFile file(kStatusPath);
    if (!file.open(QIODevice::ReadOnly))
        return;

    QTextStream in(&file);
    QString line;
    while (!(line = in.readLine()).isNull()) {
        int eq = line.indexOf('=');
        if (eq <= 0)
            continue;
        const QString key = line.left(eq);
        const QString value = line.mid(eq + 1);

        if (key == "request")
            m_statusRequest = value;
        else if (key == "mode")
            m_mode = value;
        else if (key == "carrier")
            m_carrier = value;
        else if (key == "imsi_domain")
            m_imsiDomain = value;
        else if (key == "learned_domain")
            m_learnedDomain = value;
        else if (key == "last_result")
            m_lastResult = value;
        else if (key == "last_uri_domain")
            m_lastUriDomain = value;
        else if (key == "selection")
            m_selection = value;
        else if (key == "auto_state")
            m_autoState = value;
        else if (key == "auto_note")
            m_autoNote = value;
        else if (key == "state")
            m_state = value;
        else if (key == "debug_state")
            m_debugState = value;
        else if (key == "debug_file")
            m_debugFile = value;
        else if (key == "message")
            m_message = value;
        else if (key == "knobs")
            m_knobs = value;
        else if (key == "dns")
            m_dns = value;
        else if (key == "dns_servers")
            m_dnsServers = value;
        else if (key == "dns_active")
            m_dnsActive = value;
        else if (key == "carrier_list")
            m_carrierList = value;
        else if (key == "mobile_data")
            m_mobileData = value;
        else if (key == "ims")
            m_ims = value;
        else if (key == "ims_rrm")
            m_imsRrm = value;
        else if (key == "mcc")
            m_mcc = value;
        else if (key == "mnc")
            m_mnc = value;
        else if (key == "ims_apn")
            m_imsApn = value;
        else if (key == "internet_apn")
            m_internetApn = value;
    }
    file.close();
    /* Any echo of the request just sent proves the daemon runs, whatever its state. */
    if (!m_sentRequest.isEmpty() && m_statusRequest == m_sentRequest)
        m_daemonState = "running";
    emit changed();
}
