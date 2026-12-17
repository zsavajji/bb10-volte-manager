#ifndef VOLTESETTINGS_H
#define VOLTESETTINGS_H

#include <QObject>
#include <QString>
#include <QTimer>

/* The UI side of the domain switch. All the privileged work (writing /var/dca, restarting
 * ims_rrm) is done by the root daemon; this app only swaps two small files with it: the
 * request in the app's own sandbox (QDir::homePath(), private to this app) and the status in the
 * shared documents folder:
 *
 *   volte-domain.request  written by the app: "mode=<mode>", "refresh=1", "knob=<name>:<0|1>" or
 *                         "action=restart|fetch",
 *                         plus a request=<stamp> so the daemon can tell a new request from an old
 *                         one; mode is auto (daemon picks the format) or a manual format; a knob
 *                         is an on/off flag file in the daemon's data folder (Advanced page)
 *   volte-domain.status   written by the daemon: carrier, mode, both domains, last call result,
 *                         how the format is selected (auto/manual, auto state and note), and
 *                         knobs=<name>:<0|1>,... for the knobs that can be flipped now
 *                         and mobile_data, ims, ims_rrm, mcc, mnc, ims_apn, internet_apn
 *
 * The status file is read when the app opens and while a request is pending; the daemon scans
 * the sip log only when it sees a new request.
 */
class VolteSettings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString mode READ mode NOTIFY changed)
    Q_PROPERTY(QString carrier READ carrier NOTIFY changed)
    Q_PROPERTY(QString imsiDomain READ imsiDomain NOTIFY changed)
    Q_PROPERTY(QString learnedDomain READ learnedDomain NOTIFY changed)
    Q_PROPERTY(QString lastResult READ lastResult NOTIFY changed)
    Q_PROPERTY(QString lastUriDomain READ lastUriDomain NOTIFY changed)
    Q_PROPERTY(QString selection READ selection NOTIFY changed)
    Q_PROPERTY(QString autoState READ autoState NOTIFY changed)
    Q_PROPERTY(QString autoNote READ autoNote NOTIFY changed)
    Q_PROPERTY(QString state READ state NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QString debugState READ debugState NOTIFY changed)
    Q_PROPERTY(QString debugFile READ debugFile NOTIFY changed)
    Q_PROPERTY(QString knobs READ knobs NOTIFY changed)
    Q_PROPERTY(QString dns READ dns NOTIFY changed)
    Q_PROPERTY(QString dnsServers READ dnsServers NOTIFY changed)
    Q_PROPERTY(QString dnsActive READ dnsActive NOTIFY changed)
    Q_PROPERTY(QString carrierList READ carrierList NOTIFY changed)
    Q_PROPERTY(QString mobileData READ mobileData NOTIFY changed)
    Q_PROPERTY(QString ims READ ims NOTIFY changed)
    Q_PROPERTY(QString imsRrm READ imsRrm NOTIFY changed)
    Q_PROPERTY(QString mcc READ mcc NOTIFY changed)
    Q_PROPERTY(QString mnc READ mnc NOTIFY changed)
    Q_PROPERTY(QString imsApn READ imsApn NOTIFY changed)
    Q_PROPERTY(QString internetApn READ internetApn NOTIFY changed)
    Q_PROPERTY(QString daemonState READ daemonState NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)

public:
    explicit VolteSettings(QObject *parent = 0);

    QString mode() const { return m_mode; }
    QString carrier() const { return m_carrier; }
    QString imsiDomain() const { return m_imsiDomain; }
    QString learnedDomain() const { return m_learnedDomain; }
    QString lastResult() const { return m_lastResult; }
    QString lastUriDomain() const { return m_lastUriDomain; }
    QString selection() const { return m_selection; }
    QString autoState() const { return m_autoState; }
    QString autoNote() const { return m_autoNote; }
    QString state() const { return m_state; }
    QString message() const { return m_message; }
    QString debugState() const { return m_debugState; }
    QString debugFile() const { return m_debugFile; }
    QString knobs() const { return m_knobs; }
    /* "ok" or "missing": whether the daemon has downloaded the carrier list; "" from an old daemon. */
    /* carrier|google|cloudflare|manual; the wanted servers "a,b"; what the mobile interface uses now. */
    QString dns() const { return m_dns; }
    QString dnsServers() const { return m_dnsServers; }
    QString dnsActive() const { return m_dnsActive; }
    QString carrierList() const { return m_carrierList; }
    QString mobileData() const { return m_mobileData; }
    QString ims() const { return m_ims; }
    QString imsRrm() const { return m_imsRrm; }
    QString mcc() const { return m_mcc; }
    QString mnc() const { return m_mnc; }
    QString imsApn() const { return m_imsApn; }
    QString internetApn() const { return m_internetApn; }
    /* "missing" when the addon is not installed, else "" before any request, "checking" while one
       is unanswered, "running" once the daemon has echoed the last request, "silent" when it timed
       out without that echo. */
    QString daemonState() const;
    bool busy() const { return m_busy; }

public slots:
    /* Called when the page opens: read the last status and ask the daemon to look at the
     * sip log once. */
    void open();
    /* Ask the daemon to apply a mode: auto (no restart) or a manual format (tel, sip-imsi,
     * sip-learned), which restarts ims_rrm. */
    void apply(const QString &mode);
    /* Ask the daemon to rescan the sip log and refresh the status, without changing anything. */
    void refresh();
    /* Ask the daemon to run volte-debug.sh and save the scrubbed bundle as a zip in Documents. */
    void debugLog();
    /* Ask the daemon to turn an Advanced setting on or off. Some restart VoLTE. */
    void setKnob(const QString &name, bool on);
    /* Like setKnob, for a knob with a text value (knob=<name>:<value>), e.g. dns. */
    void setKnobValue(const QString &name, const QString &value);
    /* Ask the daemon to restart IMS (it downloads the carrier list first when it has none). */
    void restartIms();
    /* Ask the daemon to download the carrier list again; it restarts VoLTE when that worked. */
    void fetchCarrierList();

signals:
    void changed();
    /* A debug request ended: ok if the daemon saved the zip (file), false on failure or timeout. */
    void debugFinished(bool ok, const QString &file);

private slots:
    void poll();

private:
    void readStatus();
    void writeRequest(const QString &mode, bool refreshOnly, const QString &extraLine = QString());
    void setBusy(bool busy);

    QString m_mode;
    QString m_carrier;
    QString m_imsiDomain;
    QString m_learnedDomain;
    QString m_lastResult;
    QString m_lastUriDomain;
    QString m_selection;
    QString m_autoState;
    QString m_autoNote;
    QString m_state;
    QString m_message;
    QString m_debugState;
    QString m_debugFile;
    QString m_knobs;
    QString m_dns;
    QString m_dnsServers;
    QString m_dnsActive;
    QString m_carrierList;
    QString m_mobileData;
    QString m_ims;
    QString m_imsRrm;
    QString m_mcc;
    QString m_mnc;
    QString m_imsApn;
    QString m_internetApn;
    QString m_daemonState;
    QString m_statusRequest;
    QString m_sentRequest;
    bool m_busy;
    bool m_polling;
    bool m_debugPending;
    int m_pollsLeft;
    QTimer m_timer;
};

#endif /* VOLTESETTINGS_H */
