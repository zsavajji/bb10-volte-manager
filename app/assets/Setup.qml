import bb.cascades 1.4
import bb.cascades.pickers 1.0
import bb.system 1.2

// Install and cleanup run as root through AutoRoot's helper (AddonSetup), not through the daemon:
// a first install has no daemon yet, and the cleanup removes it.
Page {
    id: setupPage
    titleBar: TitleBar {
        title: qsTr("Install or clean up")
    }

    attachedObjects: [
        FilePicker {
            id: zipPicker
            title: qsTr("Choose the addon zip")
            // A zip is none of picture, document, music or video; the filter narrows it to zips.
            type: FileType.Other
            mode: FilePickerMode.Picker
            filter: ["*.zip"]
            directories: ["/accounts/1000/shared/downloads"]
            onFileSelected: setup.install(selectedFiles[0])
        },
        SystemDialog {
            id: cleanupConfirm
            title: qsTr("Clean up?")
            body: qsTr("This removes the VoLTE addon and other VoLTE patches from the phone. VoLTE stops working until you install the addon again.")
            confirmButton.label: qsTr("Clean up")
            cancelButton.label: qsTr("Cancel")
            onFinished: {
                if (value == SystemUiResult.ConfirmButtonSelection)
                    setup.cleanup(true)
            }
        },
        SystemToast {
            id: resultToast
        }
    ]

    onCreationCompleted: {
        setup.finished.connect(function (ok) {
            resultToast.body = ok ? qsTr("Done, check the log below") : qsTr("Error, check the reason below")
            resultToast.show()
        })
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

                Label {
                    text: qsTr("Root is not available. This page needs AutoRoot v4 with root enabled (/var/rootdata/use.root).")
                    multiline: true
                    visible: !setup.rootAvailable
                    textStyle.color: Color.Red
                }

                Header {
                    title: qsTr("Install")
                }
                Label {
                    text: qsTr("Installs or updates the VoLTE addon from its zip, with AutoRoot's installer. Copy the zip to the phone first, for example to Downloads. An update keeps your settings and needs no restart. Before a first install, connect Wi-Fi or turn Mobile Data on: the first start downloads the carrier list.")
                    multiline: true
                    textStyle.base: SystemDefaults.TextStyles.SmallText
                    textStyle.color: Color.Gray
                }
                Button {
                    text: qsTr("Choose zip and install")
                    horizontalAlignment: HorizontalAlignment.Fill
                    enabled: setup.rootAvailable && !setup.busy
                    onClicked: zipPicker.open()
                }

                Header {
                    title: qsTr("Clean up")
                }
                Label {
                    text: qsTr("Removes this addon, other VoLTE patches that get in its way (bb10-volte-vn) and what they leave behind, and puts the stock IMS settings back. Use it to go back to stock, or before installing a new version cleanly. Copies of what is removed go to Documents; they can hold APN logins and SIM identities, so do not send them to anyone. Restart the phone afterwards. VoLTE stops working until you install again.")
                    multiline: true
                    textStyle.base: SystemDefaults.TextStyles.SmallText
                    textStyle.color: Color.Gray
                }
                Button {
                    text: qsTr("Check (changes nothing)")
                    horizontalAlignment: HorizontalAlignment.Fill
                    enabled: setup.rootAvailable && !setup.busy
                    onClicked: setup.cleanup(false)
                }
                Button {
                    text: qsTr("Clean up")
                    horizontalAlignment: HorizontalAlignment.Fill
                    enabled: setup.rootAvailable && !setup.busy
                    onClicked: cleanupConfirm.show()
                }

                Header {
                    title: qsTr("Result")
                }
                ActivityIndicator {
                    running: setup.busy
                    visible: setup.busy
                    horizontalAlignment: HorizontalAlignment.Center
                }
                // The root shell writes its output to this app: closing the app can end the run midway.
                Label {
                    text: qsTr("Working, this can take a minute. Keep the app open until it finishes.")
                    multiline: true
                    visible: setup.busy
                }
                Label {
                    text: setup.headline
                    multiline: true
                    visible: setup.headline.length > 0
                }
                Label {
                    text: qsTr("Saved in Documents: %1").arg(setup.resultFile)
                    multiline: true
                    visible: setup.resultFile.length > 0
                    textStyle.base: SystemDefaults.TextStyles.SmallText
                    textStyle.color: Color.Gray
                }
                Label {
                    text: setup.output
                    multiline: true
                    visible: setup.output.length > 0
                    textStyle.base: SystemDefaults.TextStyles.SmallText
                }
            }
        }
    }
}
