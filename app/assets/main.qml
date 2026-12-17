import bb.cascades 1.4
import bb.system 1.2

TabbedPane {
    id: tabs
    // The tabs go in the left slide-out menu, not on the action bar.
    showTabsOnActionBar: false
    attachedObjects: [
        ComponentDefinition {
            id: learnedOptionDef
            Option {
                text: qsTr("Operator domain (sip:)")
                value: "sip-learned"
            }
        },
        SystemToast {
            id: debugToast
        }
    ]

    // Declared on the root: bindings of child objects only see functions of the component root.
    function formatName(mode) {
        if (mode === "tel")
            return qsTr("Phone number (tel:)")
        if (mode === "sip-imsi")
            return qsTr("SIM domain (sip:)")
        if (mode === "sip-learned")
            return qsTr("Operator domain (sip:)")
        return mode.length ? mode : qsTr("unknown")
    }
    // An old daemon sends no selection at all and is always manual, so anything but auto is manual.
    function isAuto() {
        return settings.selection === "auto"
    }
    // The user turned VoLTE off: the daemon keeps ims_rrm stopped until another option is applied.
    function isForcedOff() {
        return settings.selection === "off"
    }
    function headline() {
        var format = formatName(settings.mode)
        if (isForcedOff())
            return qsTr("VoLTE is off")
        if (!isAuto())
            return qsTr("Manual: %1").arg(format)
        if (settings.autoState === "confirmed")
            return qsTr("Calls work with %1").arg(format)
        if (settings.autoState === "off")
            return qsTr("VoLTE is off on this network")
        return qsTr("Automatic: using %1").arg(format)
    }
    function explanation() {
        if (isForcedOff())
            return qsTr("You turned VoLTE off, so calls go over the regular network (3G or 2G, whichever is available). Choose Automatic or a format and tap Apply to turn it back on.")
        if (!isAuto())
            return qsTr("Automatic selection is off. Choose Automatic below to let the phone pick.")
        if (settings.autoState === "confirmed")
            return qsTr("Confirmed by a connected call. Nothing to do.")
        if (settings.autoState === "off")
            return qsTr("Your network refused VoLTE calls in every format, so calls go over the regular network (3G or 2G, whichever is available) and still work. Select Automatic and tap Apply to try VoLTE again. To help fix it, open Details from the menu on the left, tap Debug report, and send the zip from Documents.")
        return qsTr("If the network refuses a call, the next format is tried by itself. VoLTE restarts for about a minute when that happens.")
    }

    /* sip-learned is only offered when the network's own domain differs from the IMSI one:
       with the same domain it dials exactly like sip-imsi, through a patched code path.
       It goes before "VoLTE off", after auto, tel and sip-imsi. */
    function learnedUseful() {
        return settings.learnedDomain.length > 0 && settings.learnedDomain !== settings.imsiDomain
    }
    function learnedIndex() {
        for (var i = 0; i < modes.count(); i++) {
            if (modes.at(i).value == "sip-learned")
                return i
        }
        return -1
    }
    function updateLearnedOption() {
        var index = learnedIndex()
        if (learnedUseful() && index < 0)
            modes.insert(3, learnedOptionDef.createObject())
        else if (!learnedUseful() && index >= 0)
            modes.remove(modes.at(index))
        index = learnedIndex()
        if (index >= 0)
            modes.at(index).description = "sip:<number>@" + settings.learnedDomain
    }
    // What the daemon is doing now, in the same terms as the options' values.
    function current() {
        if (isForcedOff())
            return "off"
        return isAuto() ? "auto" : settings.mode
    }
    function chosen() {
        var option = modes.selectedOption
        return option ? String(option.value) : ""
    }
    function syncFromControl() {
        updateLearnedOption()
        for (var i = 0; i < modes.count(); i++) {
            if (modes.at(i).value == current())
                modes.selectedIndex = i
        }
    }
    // A status value is only trusted once the daemon has answered in this session.
    function pending() {
        return settings.daemonState === "checking" ? qsTr("checking...") :
               settings.daemonState === "missing" ? qsTr("not installed") : qsTr("unknown")
    }
    function shown(v) {
        return settings.daemonState === "running" && v.length > 0 ? v : pending()
    }

    Tab {
        title: qsTr("Status")
        imageSource: "asset:///images/tab_status.png"
        Page {
            titleBar: TitleBar {
                title: qsTr("VoLTE status")
            }
            actions: [
                ActionItem {
                    title: qsTr("Refresh")
                    ActionBar.placement: ActionBarPlacement.OnBar
                    enabled: !settings.busy
                    onTriggered: settings.refresh()
                }
            ]

            Container {
                layout: StackLayout {
                }

                ScrollView {
                    horizontalAlignment: HorizontalAlignment.Fill
                    verticalAlignment: VerticalAlignment.Fill

                    Container {
                        leftPadding: 20.0
                        rightPadding: 20.0
                        topPadding: 20.0
                        bottomPadding: 20.0
                        layout: StackLayout {
                        }

                        Container {
                            bottomMargin: 20.0
                            Label {
                                text: qsTr("Mobile data")
                                textStyle.base: SystemDefaults.TextStyles.SmallText
                                textStyle.color: Color.Gray
                            }
                            Label {
                                text: settings.daemonState === "running" && settings.mobileData === "on" ? qsTr("On") :
                                      settings.daemonState === "running" && settings.mobileData === "off" ? qsTr("Off") : pending()
                                textStyle.base: SystemDefaults.TextStyles.BigText
                                textStyle.color: settings.daemonState === "running" && settings.mobileData === "on" ? Color.DarkGreen :
                                                 settings.daemonState === "running" && settings.mobileData === "off" ? Color.Red : Color.Gray
                            }
                        }
                        Container {
                            bottomMargin: 20.0
                            Label {
                                text: qsTr("IMS (VoLTE registration)")
                                textStyle.base: SystemDefaults.TextStyles.SmallText
                                textStyle.color: Color.Gray
                            }
                            Label {
                                text: settings.daemonState === "running" && settings.ims === "connected" ? qsTr("Connected") :
                                      settings.daemonState === "running" && settings.ims === "disconnected" ? qsTr("Not connected") : pending()
                                textStyle.base: SystemDefaults.TextStyles.BigText
                                textStyle.color: settings.daemonState === "running" && settings.ims === "connected" ? Color.DarkGreen :
                                                 settings.daemonState === "running" && settings.ims === "disconnected" ? Color.Red : Color.Gray
                            }
                        }

                        Header {
                            title: qsTr("Addon")
                        }
                        DetailRow {
                            key: qsTr("Addon daemon (ims_manager)")
                            value: settings.daemonState === "running" ? qsTr("running") :
                                   settings.daemonState === "silent" ? qsTr("not answering") :
                                   pending()
                        }
                        DetailRow {
                            key: qsTr("VoLTE engine (ims_rrm)")
                            value: shown(settings.imsRrm === "stopped" && (isForcedOff() || settings.autoState === "off") ?
                                         qsTr("stopped: VoLTE is off") : settings.imsRrm)
                        }
                        DetailRow {
                            key: qsTr("SIM network (MCC / MNC)")
                            value: shown(settings.mcc.length > 0 && settings.mnc.length > 0 ? settings.mcc + " / " + settings.mnc : "")
                        }
                        DetailRow {
                            key: qsTr("IMS APN")
                            value: shown(settings.imsApn)
                        }
                        DetailRow {
                            key: qsTr("Internet APN")
                            value: shown(settings.internetApn)
                        }
                        Label {
                            text: settings.daemonState === "missing" ?
                                  qsTr("The addon is not installed: open Install or clean up from the menu on the left.") :
                                  qsTr("The addon is not answering. If it is not installed yet, open Install or clean up from the menu on the left.")
                            multiline: true
                            visible: settings.daemonState === "silent" || settings.daemonState === "missing"
                        }
                        ActivityIndicator {
                            running: settings.busy
                            visible: settings.busy
                            horizontalAlignment: HorizontalAlignment.Center
                        }
                    }
                }
            }
        }
    }

    Tab {
        title: qsTr("Domain mode")
        imageSource: "asset:///images/tab_domain.png"
        Page {
            titleBar: TitleBar {
                title: qsTr("Domain mode")
            }
            actions: [
                ActionItem {
                    title: qsTr("Refresh")
                    ActionBar.placement: ActionBarPlacement.OnBar
                    enabled: !settings.busy
                    onTriggered: settings.refresh()
                }
            ]

            Container {
                layout: StackLayout {
                }

                ScrollView {
                    horizontalAlignment: HorizontalAlignment.Fill
                    verticalAlignment: VerticalAlignment.Fill

                    Container {
                        leftPadding: 20.0
                        rightPadding: 20.0
                        topPadding: 20.0
                        bottomPadding: 20.0
                        layout: StackLayout {
                        }

                        Header {
                            title: qsTr("Current format")
                        }
                        Label {
                            text: headline()
                            multiline: true
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                        }
                        Label {
                            text: explanation()
                            multiline: true
                        }
                        Label {
                            text: qsTr("Last change: %1").arg(settings.autoNote)
                            multiline: true
                            visible: settings.autoNote.length > 0
                            textStyle.base: SystemDefaults.TextStyles.SmallText
                            textStyle.color: Color.Gray
                        }
                        ActivityIndicator {
                            running: settings.busy
                            visible: settings.busy
                            horizontalAlignment: HorizontalAlignment.Center
                        }
                        Label {
                            text: settings.message
                            multiline: true
                            visible: settings.message.length > 0
                        }
                        Label {
                            text: qsTr("The carrier list is missing, so this SIM has no VoLTE profile yet. Turn on Wi-Fi or Mobile Data, then tap Download carrier list below.")
                            multiline: true
                            visible: settings.carrierList === "missing"
                            textStyle.color: Color.Red
                        }

                        Header {
                            title: qsTr("Outgoing calls")
                        }
                        RadioGroup {
                            id: modes
                            Option {
                                text: qsTr("Automatic (recommended)")
                                description: qsTr("Uses the format your network accepts")
                                value: "auto"
                            }
                            Option {
                                text: qsTr("Phone number (tel:)")
                                description: "tel:+<number>"
                                value: "tel"
                            }
                            Option {
                                text: qsTr("SIM domain (sip:)")
                                description: "sip:<number>@" + (settings.imsiDomain.length ? settings.imsiDomain : "<SIM domain>")
                                value: "sip-imsi"
                            }
                            Option {
                                text: qsTr("VoLTE off")
                                description: qsTr("Calls use the regular network (3G or 2G)")
                                value: "off"
                            }
                        }
                        Button {
                            text: qsTr("Apply")
                            horizontalAlignment: HorizontalAlignment.Fill
                            // While VoLTE is off, Apply on Automatic is how the user retries it.
                            enabled: !settings.busy && chosen() !== "" &&
                                     (chosen() !== current() || (isAuto() && settings.autoState === "off"))
                            onClicked: {
                                settings.apply(chosen())
                            }
                        }
                        Label {
                            text: qsTr("Choosing a format by hand restarts VoLTE for about a minute. Not during a call.")
                            multiline: true
                            textStyle.base: SystemDefaults.TextStyles.SmallText
                        }

                        Header {
                            title: qsTr("Troubleshooting")
                        }
                        Button {
                            text: qsTr("Restart IMS")
                            horizontalAlignment: HorizontalAlignment.Fill
                            enabled: !settings.busy
                            onClicked: {
                                settings.restartIms()
                            }
                        }
                        Button {
                            text: qsTr("Download carrier list")
                            horizontalAlignment: HorizontalAlignment.Fill
                            enabled: !settings.busy
                            onClicked: {
                                settings.fetchCarrierList()
                            }
                        }
                        Label {
                            text: qsTr("Both take about a minute, and not during a call. Restart IMS downloads the carrier list first if it is missing. Downloading needs Wi-Fi or Mobile Data.")
                            multiline: true
                            textStyle.base: SystemDefaults.TextStyles.SmallText
                        }
                    }
                }
            }
        }
    }

    Tab {
        title: qsTr("Install or clean up")
        imageSource: "asset:///images/tab_install.png"
        Setup {
        }
    }

    Tab {
        title: qsTr("Details")
        imageSource: "asset:///images/tab_details.png"
        Page {
            titleBar: TitleBar {
                title: qsTr("Details")
            }
            actions: [
                ActionItem {
                    title: qsTr("Refresh")
                    ActionBar.placement: ActionBarPlacement.OnBar
                    enabled: !settings.busy
                    onTriggered: settings.refresh()
                },
                ActionItem {
                    title: qsTr("Debug report")
                    imageSource: "asset:///images/debug_action.png"
                    ActionBar.placement: ActionBarPlacement.OnBar
                    enabled: !settings.busy && !setup.busy
                    onTriggered: settings.debugLog()
                }
            ]

            Container {
                layout: StackLayout {
                }

                ScrollView {
                    horizontalAlignment: HorizontalAlignment.Fill
                    verticalAlignment: VerticalAlignment.Fill

                    Container {
                        leftPadding: 20.0
                        rightPadding: 20.0
                        topPadding: 20.0
                        bottomPadding: 20.0
                        layout: StackLayout {
                        }

                        Header {
                            title: qsTr("Details")
                        }
                        DetailRow {
                            key: qsTr("Carrier list")
                            value: settings.carrierList === "ok" ? qsTr("downloaded") :
                                   settings.carrierList === "missing" ? qsTr("missing") : qsTr("unknown")
                        }
                        DetailRow {
                            key: qsTr("Carrier ID")
                            value: settings.carrier.length ? settings.carrier : qsTr("unknown")
                        }
                        DetailRow {
                            key: qsTr("Format in use")
                            value: settings.mode.length ? settings.mode : qsTr("unknown")
                        }
                        DetailRow {
                            key: qsTr("Selection")
                            value: settings.selection.length ? settings.selection + (isAuto() ? " (" + settings.autoState + ")" : "") : qsTr("unknown")
                        }
                        DetailRow {
                            key: qsTr("SIM (IMSI) domain")
                            value: settings.imsiDomain.length ? settings.imsiDomain : qsTr("not seen yet")
                        }
                        DetailRow {
                            key: qsTr("Network identity domain")
                            value: settings.learnedDomain.length ? settings.learnedDomain : qsTr("not seen yet")
                        }
                        DetailRow {
                            key: qsTr("Last outgoing call")
                            value: settings.lastResult.length ? settings.lastResult : qsTr("no call seen")
                        }
                        DetailRow {
                            key: qsTr("Last call address")
                            value: settings.lastUriDomain.length ? settings.lastUriDomain : qsTr("unknown")
                        }
                    }
                }
            }
        }
    }

    Tab {
        title: qsTr("Advanced")
        imageSource: "asset:///images/tab_advanced.png"
        Advanced {
        }
    }

    onCreationCompleted: {
        settings.open()
        syncFromControl()
        /* Show the daemon's choice again once a request ends, so a rejected Apply does not
           leave the user's unapplied choice selected. */
        settings.changed.connect(function () {
            if (!settings.busy)
                syncFromControl()
        })
        settings.debugFinished.connect(function (ok, file) {
            // The daemon did not answer or did not finish: the app collects the same files itself, as root.
            if (!ok && setup.rootAvailable) {
                debugToast.body = qsTr("The VoLTE service did not deliver the report. Collecting it directly: this takes up to 4 minutes.")
                debugToast.show()
                setup.report()
                return
            }
            debugToast.body = ok ? qsTr("Debug report saved in Documents: %1").arg(file.split("/").pop())
                                 : qsTr("Debug report failed")
            debugToast.show()
        })
        setup.reportFinished.connect(function (ok, file) {
            debugToast.body = file.length ? qsTr("Debug report saved in Documents: %1").arg(file)
                                          : qsTr("Debug report failed: see the Install or clean up tab")
            debugToast.show()
        })
    }
}
