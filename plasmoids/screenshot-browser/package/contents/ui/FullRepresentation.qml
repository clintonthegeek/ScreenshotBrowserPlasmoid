import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import Qt.labs.platform as Platform

ColumnLayout {
    id: fullRoot

    // Read configuration
    readonly property var configPaths: plasmoid.configuration.folderPaths
    readonly property var configLabels: plasmoid.configuration.folderLabels
    readonly property int maxItems: plasmoid.configuration.maxItems || 9
    readonly property int jpegQualityHigh: plasmoid.configuration.jpegQualityHigh || 85
    readonly property int jpegQualityLow: plasmoid.configuration.jpegQualityLow || 30

    // Effective folder list — fall back to ~/Pictures/Screenshots when config is empty
    readonly property var defaultPath: Platform.StandardPaths.writableLocation(Platform.StandardPaths.PicturesLocation) + "/Screenshots"
    readonly property var folderPaths: configPaths && configPaths.length > 0 ? configPaths : [defaultPath]
    readonly property var folderLabels: configLabels && configLabels.length > 0 ? configLabels : [i18n("Screenshots")]

    readonly property int columns: Math.ceil(Math.sqrt(maxItems))
    readonly property int thumbSize: Kirigami.Units.gridUnit * 6

    Layout.preferredWidth: columns * (thumbSize + Kirigami.Units.smallSpacing * 2) + Kirigami.Units.largeSpacing * 2
    Layout.preferredHeight: Kirigami.Units.gridUnit * 22
    Layout.minimumWidth: Layout.preferredWidth
    Layout.minimumHeight: Kirigami.Units.gridUnit * 10

    PlasmaExtras.PlasmoidHeading {
        contentItem: RowLayout {
            PlasmaExtras.Heading {
                Layout.fillWidth: true
                level: 4
                text: i18n("Recent Screenshots")
            }
            PlasmaComponents.ToolButton {
                checkable: true
                checked: !root.hideOnWindowDeactivate
                icon.name: "window-pin"
                display: PlasmaComponents.AbstractButton.IconOnly
                text: i18n("Keep Open")
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                onToggled: root.hideOnWindowDeactivate = !root.hideOnWindowDeactivate
            }
        }
    }

    PlasmaComponents.TabBar {
        id: tabBar
        Layout.fillWidth: true
        visible: folderPaths.length > 1

        Repeater {
            model: fullRoot.folderPaths
            PlasmaComponents.TabButton {
                required property int index
                required property string modelData
                text: index < fullRoot.folderLabels.length ? fullRoot.folderLabels[index] : modelData.split("/").pop()
            }
        }
    }

    StackLayout {
        id: stackLayout
        Layout.fillWidth: true
        Layout.fillHeight: true
        currentIndex: tabBar.currentIndex

        Repeater {
            model: fullRoot.folderPaths
            FolderPage {
                required property int index
                required property string modelData
                folderPath: modelData
                maxItems: fullRoot.maxItems
                jpegQualityHigh: fullRoot.jpegQualityHigh
                jpegQualityLow: fullRoot.jpegQualityLow
            }
        }
    }

    PlasmaComponents.Button {
        id: openFolderButton
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: Kirigami.Units.smallSpacing
        icon.name: "folder-open"
        text: i18n("Open Folder")
        onClicked: {
            var idx = tabBar.currentIndex
            if (idx >= 0 && idx < fullRoot.folderPaths.length) {
                Qt.openUrlExternally("file://" + fullRoot.folderPaths[idx])
            }
        }
    }
}
