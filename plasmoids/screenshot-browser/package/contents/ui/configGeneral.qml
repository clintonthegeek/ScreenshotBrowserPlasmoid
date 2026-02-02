import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Qt.labs.platform as Platform

Kirigami.FormLayout {
    id: configRoot

    implicitWidth: Kirigami.Units.gridUnit * 30
    implicitHeight: Kirigami.Units.gridUnit * 24

    property var cfg_folderPaths: []
    property var cfg_folderLabels: []
    property alias cfg_maxItems: maxItemsSpinBox.value
    property alias cfg_jpegQualityHigh: jpegQualityHighSpinBox.value
    property alias cfg_jpegQualityLow: jpegQualityLowSpinBox.value

    // Internal model built from the two parallel lists
    ListModel { id: foldersModel }

    Component.onCompleted: syncFromConfig()

    function syncFromConfig() {
        foldersModel.clear()
        var paths = cfg_folderPaths
        var labels = cfg_folderLabels
        for (var i = 0; i < paths.length; i++) {
            foldersModel.append({
                folderPath: paths[i],
                folderLabel: i < labels.length ? labels[i] : paths[i].split("/").pop()
            })
        }
    }

    function syncToConfig() {
        var paths = []
        var labels = []
        for (var i = 0; i < foldersModel.count; i++) {
            var item = foldersModel.get(i)
            paths.push(item.folderPath)
            labels.push(item.folderLabel)
        }
        cfg_folderPaths = paths
        cfg_folderLabels = labels
    }

    QQC2.SpinBox {
        id: maxItemsSpinBox
        Kirigami.FormData.label: i18n("Thumbnails per tab:")
        from: 1
        to: 25
    }

    QQC2.SpinBox {
        id: jpegQualityHighSpinBox
        Kirigami.FormData.label: i18n("JPEG high quality:")
        from: 1
        to: 100
    }

    QQC2.SpinBox {
        id: jpegQualityLowSpinBox
        Kirigami.FormData.label: i18n("JPEG low quality:")
        from: 1
        to: 100
    }

    Kirigami.Separator {
        Kirigami.FormData.isSection: true
        Kirigami.FormData.label: i18n("Watched Folders")
    }

    QQC2.Label {
        Kirigami.FormData.label: i18n("Folders:")
        visible: foldersModel.count === 0
        text: i18n("None — default ~/Pictures/Screenshots will be used")
        opacity: 0.7
        font.italic: true
    }

    Repeater {
        model: foldersModel

        RowLayout {
            Kirigami.FormData.label: index === 0 && foldersModel.count > 0 ? i18n("Folders:") : ""
            spacing: Kirigami.Units.smallSpacing

            required property int index
            required property string folderLabel
            required property string folderPath

            QQC2.TextField {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 7
                text: folderLabel
                onTextEdited: {
                    foldersModel.setProperty(index, "folderLabel", text)
                    configRoot.syncToConfig()
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                text: folderPath
                elide: Text.ElideMiddle
                opacity: 0.7
            }

            QQC2.ToolButton {
                icon.name: "go-up"
                enabled: index > 0
                onClicked: {
                    foldersModel.move(index, index - 1, 1)
                    configRoot.syncToConfig()
                }
                QQC2.ToolTip.text: i18n("Move up")
                QQC2.ToolTip.visible: hovered
            }

            QQC2.ToolButton {
                icon.name: "go-down"
                enabled: index < foldersModel.count - 1
                onClicked: {
                    foldersModel.move(index, index + 1, 1)
                    configRoot.syncToConfig()
                }
                QQC2.ToolTip.text: i18n("Move down")
                QQC2.ToolTip.visible: hovered
            }

            QQC2.ToolButton {
                icon.name: "list-remove"
                onClicked: {
                    foldersModel.remove(index)
                    configRoot.syncToConfig()
                }
                QQC2.ToolTip.text: i18n("Remove folder")
                QQC2.ToolTip.visible: hovered
            }
        }
    }

    RowLayout {
        spacing: Kirigami.Units.smallSpacing

        QQC2.Button {
            icon.name: "list-add"
            text: i18n("Add Folder...")
            onClicked: folderDialog.open()
        }

        QQC2.TextField {
            id: pendingLabelField
            Layout.fillWidth: true
            placeholderText: i18n("Label for new folder")
            visible: false

            onAccepted: commitPendingFolder()

            function commitPendingFolder() {
                if (text.trim() !== "" && configRoot._pendingPath !== "") {
                    foldersModel.append({
                        folderPath: configRoot._pendingPath,
                        folderLabel: text.trim()
                    })
                    configRoot.syncToConfig()
                    text = ""
                    visible = false
                    configRoot._pendingPath = ""
                }
            }
        }

        QQC2.Button {
            text: i18n("OK")
            visible: pendingLabelField.visible
            onClicked: pendingLabelField.commitPendingFolder()
        }
    }

    property string _pendingPath: ""

    Platform.FolderDialog {
        id: folderDialog
        title: i18n("Select screenshot folder")
        onAccepted: {
            var path = folder.toString().replace("file://", "")
            configRoot._pendingPath = path
            var name = path.split("/").pop()
            pendingLabelField.text = name
            pendingLabelField.visible = true
            pendingLabelField.forceActiveFocus()
        }
    }
}
