import bb.cascades 1.4

// On/off settings kept as flag files by the daemon. The daemon lists the ones that can be flipped
// now in the status "knobs" line ("name:1,name:0"); a row shows only when its name is listed.
Page {
    id: advancedPage
    titleBar: TitleBar {
        title: qsTr("Advanced")
    }

    function knobListed(name) {
        var items = settings.knobs.split(",")
        for (var i = 0; i < items.length; i++) {
            if (items[i] === name + ":1" || items[i] === name + ":0")
                return true
        }
        return false
    }
    function knobOn(name) {
        var items = settings.knobs.split(",")
        for (var i = 0; i < items.length; i++) {
            if (items[i] === name + ":1")
                return true
        }
        return false
    }
    property variant dnsModes: ["carrier", "google", "cloudflare", "manual"]
    function validIp(t) {
        var m = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(t)
        if (!m)
            return false
        for (var i = 1; i <= 4; i++) {
            if (parseInt(m[i], 10) > 255)
                return false
        }
        return true
    }
    function manualValid() {
        var a = dnsPrimary.text, b = dnsSecondary.text
        return validIp(a) && (b.length === 0 || validIp(b))
    }
    function syncDns() {
        var i = dnsModes.indexOf(settings.dns)
        if (i < 0)
            i = 0
        dnsDrop.selectedIndex = i
        if (settings.dns === "manual") {
            var ips = settings.dnsServers.split(",")
            dnsPrimary.text = ips[0]
            dnsSecondary.text = ips.length > 1 ? ips[1] : ""
        }
    }
    // The daemon's state is the truth: a refused request puts the toggle back.
    function syncToggles() {
        forceVoiceToggle.checked = knobOn("force-ims-voice")
        rtcpBwToggle.checked = knobOn("rtcp-bw")
        noCsToggle.checked = knobOn("no-cs")
        reattachToggle.checked = knobOn("data-reattach")
        noDataToggle.checked = knobOn("ims-without-data")
        smsImsToggle.checked = knobOn("sms-over-ims")
        wifiCallingToggle.checked = knobOn("wifi-calling")
        signallingToggle.checked = knobOn("ims-signalling")
        syncDns()
    }
    function resyncWhenIdle() {
        if (!settings.busy)
            syncToggles()
    }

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
                    title: qsTr("Settings")
                }
                Label {
                    text: qsTr("No settings available until the carrier is known.")
                    multiline: true
                    visible: !knobListed("force-ims-voice") && !knobListed("rtcp-bw") && !knobListed("no-cs") && !knobListed("data-reattach") && !knobListed("ims-without-data") && !knobListed("sms-over-ims") && !knobListed("wifi-calling") && !knobListed("ims-signalling")
                }

                Container {
                    visible: knobListed("force-ims-voice")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("Force VoLTE voice flag")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: forceVoiceToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("force-ims-voice"))
                                    settings.setKnob("force-ims-voice", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("Tells the phone that VoLTE calls are possible while IMS is registered, for networks that don't say so. Off: the phone follows the network.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: knobListed("rtcp-bw")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("RTCP bandwidth in calls (this network)")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: rtcpBwToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("rtcp-bw"))
                                    settings.setKnob("rtcp-bw", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("Offers b=RS/b=RR above zero in the call setup, as most networks do. Test for networks that refuse calls with 503. Changing it restarts VoLTE for about a minute.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: knobListed("no-cs")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("No 2G or 3G fallback (this network)")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: noCsToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("no-cs"))
                                    settings.setKnob("no-cs", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("For networks with no 2G or 3G. On: a VoLTE call that fails or gets no answer is not retried over 2G or 3G, which there only takes the phone off LTE. The setting belongs to the network of the SIM in the phone. Changing it restarts VoLTE for about a minute.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: knobListed("data-reattach")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("Reconnect mobile data automatically")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: reattachToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("data-reattach"))
                                    settings.setKnob("data-reattach", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("When the network drops the phone's data connection and the phone does not re-attach, the radio is turned off and on again. It never acts while a call is active, with mobile data switched off, or in airplane mode.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: knobListed("ims-without-data")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("VoLTE with mobile data off")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: noDataToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("ims-without-data"))
                                    settings.setKnob("ims-without-data", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("On: VoLTE stays registered when Mobile Data is switched off, so calls keep working on networks with no 2G or 3G. Off: VoLTE stops with Mobile Data, and calls use 2G or 3G. Changing it restarts VoLTE for about a minute.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: knobListed("sms-over-ims")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("Send SMS over VoLTE")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: smsImsToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("sms-over-ims"))
                                    settings.setKnob("sms-over-ims", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("On: text messages you send go over VoLTE (IMS), for networks with no 2G or 3G. Off: they go over the 2G/3G network, as before. Experimental: if sending stops working, turn it off. Changing it restarts VoLTE for about a minute.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: knobListed("wifi-calling")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("Wi-Fi calling (experimental)")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: wifiCallingToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("wifi-calling"))
                                    settings.setKnob("wifi-calling", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("Makes and receives calls over Wi-Fi through your carrier's gateway. VoLTE restarts when you change this.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: knobListed("ims-signalling")
                    bottomMargin: 20.0
                    Container {
                        layout: StackLayout {
                            orientation: LayoutOrientation.LeftToRight
                        }
                        Label {
                            text: qsTr("IMS signalling flag (this network, experimental)")
                            multiline: true
                            verticalAlignment: VerticalAlignment.Center
                            textStyle.base: SystemDefaults.TextStyles.TitleText
                            layoutProperties: StackLayoutProperties {
                                spaceQuota: 1.0
                            }
                        }
                        ToggleButton {
                            id: signallingToggle
                            horizontalAlignment: HorizontalAlignment.Right
                            verticalAlignment: VerticalAlignment.Center
                            enabled: !settings.busy
                            onCheckedChanged: {
                                if (checked !== knobOn("ims-signalling"))
                                    settings.setKnob("ims-signalling", checked)
                            }
                        }
                    }
                    Label {
                        text: qsTr("For networks where VoLTE registers but calls are refused. On: tells the network that the IMS connection is for call signalling. If VoLTE or LTE stops working, turn it off. The setting belongs to the network of the SIM in the phone. Changing it turns the radio off for a few seconds and restarts VoLTE.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
                }

                Container {
                    visible: settings.dns.length > 0
                    bottomMargin: 20.0
                    Label {
                        text: qsTr("Mobile DNS")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.TitleText
                    }
                    DropDown {
                        id: dnsDrop
                        enabled: !settings.busy
                        title: qsTr("DNS servers")
                        Option {
                            text: qsTr("Carrier default")
                        }
                        Option {
                            text: qsTr("Google (8.8.8.8, 8.8.4.4)")
                        }
                        Option {
                            text: qsTr("Cloudflare (1.1.1.1, 1.0.0.1)")
                        }
                        Option {
                            text: qsTr("Manual")
                        }
                        onSelectedIndexChanged: {
                            if (selectedIndex >= 0 && selectedIndex < 3 && dnsModes[selectedIndex] !== settings.dns)
                                settings.setKnobValue("dns", dnsModes[selectedIndex])
                        }
                    }
                    Container {
                        visible: dnsDrop.selectedIndex === 3
                        TextField {
                            id: dnsPrimary
                            hintText: qsTr("Primary DNS, e.g. 9.9.9.9")
                            inputMode: TextFieldInputMode.Text
                            enabled: !settings.busy
                        }
                        TextField {
                            id: dnsSecondary
                            hintText: qsTr("Secondary DNS (optional)")
                            inputMode: TextFieldInputMode.Text
                            enabled: !settings.busy
                        }
                        Button {
                            text: qsTr("Apply")
                            horizontalAlignment: HorizontalAlignment.Fill
                            enabled: !settings.busy && manualValid()
                            onClicked: {
                                var v = "manual," + dnsPrimary.text
                                if (dnsSecondary.text.length > 0)
                                    v += "," + dnsSecondary.text
                                settings.setKnobValue("dns", v)
                            }
                        }
                    }
                    Label {
                        text: settings.dnsActive.length > 0 ? qsTr("In use now: ") + settings.dnsActive.split(",").join(", ") : qsTr("In use now: ") + qsTr("Carrier default")
                        multiline: true
                    }
                    Label {
                        text: qsTr("Applies to the mobile network only; Wi-Fi keeps its own DNS servers.")
                        multiline: true
                        textStyle.base: SystemDefaults.TextStyles.SmallText
                        textStyle.color: Color.Gray
                    }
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
            }
        }
    }

    onCreationCompleted: {
        syncToggles()
        settings.changed.connect(resyncWhenIdle)
    }
}
