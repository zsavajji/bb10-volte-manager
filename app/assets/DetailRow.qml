import bb.cascades 1.4

// One line of the Details list: the key small and grey, the value below it, so long domains wrap.
Container {
    id: row
    property string key
    property string value
    bottomMargin: 10.0

    Label {
        text: row.key
        textStyle.base: SystemDefaults.TextStyles.SmallText
        textStyle.color: Color.Gray
    }
    Label {
        text: row.value
        multiline: true
    }
}
