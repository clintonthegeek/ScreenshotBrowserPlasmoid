import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.draganddrop as DnD
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.plasma5support as P5Support
import Qt.labs.folderlistmodel

ColumnLayout {
    id: folderPage

    required property string folderPath
    required property int maxItems
    required property int jpegQualityHigh
    required property int jpegQualityLow

    readonly property int thumbSize: Kirigami.Units.gridUnit * 6
    readonly property int columns: Math.ceil(Math.sqrt(maxItems))
    readonly property alias model: rawModel

    readonly property string tempBaseHigh: "/tmp/screenshot-browser/q" + folderPage.jpegQualityHigh
    readonly property string tempBaseLow: "/tmp/screenshot-browser/q" + folderPage.jpegQualityLow

    property var pendingJpegs: ({})
    property var readyJpegsHigh: ({})
    property var readyJpegsLow: ({})

    onJpegQualityHighChanged: {
        readyJpegsHigh = {}
    }

    onJpegQualityLowChanged: {
        readyJpegsLow = {}
    }

    function shellEscape(s) {
        return "'" + s.replace(/'/g, "'\\''") + "'"
    }

    function requestJpeg(srcPath, fileName, quality, tier) {
        var readyMap = tier === "high" ? readyJpegsHigh : readyJpegsLow
        if (readyMap[srcPath] !== undefined)
            return
        var tmpDir = tier === "high" ? tempBaseHigh : tempBaseLow
        var dstPath = tmpDir + "/" + fileName.replace(/\.[^.]+$/, ".jpg")
        // Check if already pending for this source+tier
        for (var cmd in pendingJpegs) {
            var p = pendingJpegs[cmd]
            if (p.srcPath === srcPath && p.tier === tier)
                return
        }
        var shellCmd = "mkdir -p " + shellEscape(tmpDir)
            + " && /usr/bin/magick " + shellEscape(srcPath)
            + " -quality " + quality
            + " " + shellEscape(dstPath)
        var newPending = Object.assign({}, pendingJpegs)
        newPending[shellCmd] = { srcPath: srcPath, dstPath: dstPath, tier: tier }
        pendingJpegs = newPending
        jpegRunner.connectSource(shellCmd)
    }

    P5Support.DataSource {
        id: jpegRunner
        engine: "executable"
        connectedSources: []

        onNewData: function(source, data) {
            var info = folderPage.pendingJpegs[source]
            if (info) {
                var exitCode = data["exit code"]
                if (exitCode !== undefined && exitCode !== 0) {
                    console.warn("JPEG conversion failed for", info.srcPath,
                                 "tier:", info.tier,
                                 "exit code:", exitCode,
                                 "stderr:", data["exit status"] || data["stderr"] || "")
                } else {
                    if (info.tier === "high") {
                        var newHigh = Object.assign({}, folderPage.readyJpegsHigh)
                        newHigh[info.srcPath] = info.dstPath
                        folderPage.readyJpegsHigh = newHigh
                    } else {
                        var newLow = Object.assign({}, folderPage.readyJpegsLow)
                        newLow[info.srcPath] = info.dstPath
                        folderPage.readyJpegsLow = newLow
                    }
                }
                var newPending = Object.assign({}, folderPage.pendingJpegs)
                delete newPending[source]
                folderPage.pendingJpegs = newPending
            }
            disconnectSource(source)
        }
    }

    FolderListModel {
        id: rawModel
        folder: "file://" + folderPage.folderPath
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        showDirs: false
        sortField: FolderListModel.Unsorted
    }

    KItemModels.KSortFilterProxyModel {
        id: screenshotModel
        sourceModel: rawModel
        sortRoleName: "fileModified"
        sortOrder: Qt.DescendingOrder
    }

    // Hidden helper for clipboard copy
    TextEdit {
        id: clipboardHelper
        visible: false
    }

    PlasmaComponents.Label {
        text: i18n("No screenshots found in\n%1", folderPage.folderPath)
        horizontalAlignment: Text.AlignHCenter
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: rawModel.status === FolderListModel.Ready && rawModel.count === 0
    }

    PlasmaComponents.Label {
        text: i18n("Folder not found:\n%1", folderPage.folderPath)
        horizontalAlignment: Text.AlignHCenter
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: rawModel.status === FolderListModel.Null
    }

    GridView {
        id: gridView
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: Kirigami.Units.smallSpacing
        Layout.rightMargin: Kirigami.Units.smallSpacing

        cellWidth: folderPage.thumbSize + Kirigami.Units.smallSpacing * 2
        cellHeight: folderPage.thumbSize + Kirigami.Units.gridUnit * 2
                    + Math.round(Kirigami.Units.gridUnit * 1.2)
                    + Kirigami.Units.smallSpacing * 2

        model: screenshotModel
        clip: true

        delegate: Item {
            id: delegateItem
            width: gridView.cellWidth
            height: gridView.cellHeight
            visible: index < folderPage.maxItems

            required property int index
            required property string fileName
            required property string filePath
            required property url fileUrl

            readonly property bool jpegHighReady: folderPage.readyJpegsHigh[delegateItem.filePath] !== undefined
            readonly property string jpegHighPath: jpegHighReady ? folderPage.readyJpegsHigh[delegateItem.filePath] : ""
            readonly property bool jpegLowReady: folderPage.readyJpegsLow[delegateItem.filePath] !== undefined
            readonly property string jpegLowPath: jpegLowReady ? folderPage.readyJpegsLow[delegateItem.filePath] : ""

            Component.onCompleted: {
                if (index < folderPage.maxItems) {
                    folderPage.requestJpeg(filePath, fileName, folderPage.jpegQualityHigh, "high")
                    folderPage.requestJpeg(filePath, fileName, folderPage.jpegQualityLow, "low")
                }
            }

            Connections {
                target: folderPage
                function onJpegQualityHighChanged() {
                    if (delegateItem.index < folderPage.maxItems) {
                        folderPage.requestJpeg(delegateItem.filePath, delegateItem.fileName, folderPage.jpegQualityHigh, "high")
                    }
                }
                function onJpegQualityLowChanged() {
                    if (delegateItem.index < folderPage.maxItems) {
                        folderPage.requestJpeg(delegateItem.filePath, delegateItem.fileName, folderPage.jpegQualityLow, "low")
                    }
                }
            }

            // Thumbnail drag area — original anchoring pattern
            DnD.DragArea {
                id: dragArea
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: jpegRow.top
                anchors.margins: Kirigami.Units.smallSpacing
                supportedActions: Qt.CopyAction

                mimeData {
                    url: delegateItem.fileUrl
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Kirigami.Units.smallSpacing

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: Kirigami.Theme.backgroundColor
                        radius: Kirigami.Units.smallSpacing

                        Image {
                            anchors.fill: parent
                            anchors.margins: 2
                            source: delegateItem.fileUrl
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            sourceSize.width: folderPage.thumbSize
                            sourceSize.height: folderPage.thumbSize
                            cache: true

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: Kirigami.Units.iconSizes.large
                                height: Kirigami.Units.iconSizes.large
                                source: "image-loading"
                                visible: parent.status === Image.Loading
                            }
                        }
                    }

                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: delegateItem.fileName
                        elide: Text.ElideMiddle
                        horizontalAlignment: Text.AlignHCenter
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        maximumLineCount: 1
                    }
                }
            }

            // JPEG buttons row anchored at bottom
            RowLayout {
                id: jpegRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: Kirigami.Units.smallSpacing
                anchors.rightMargin: Kirigami.Units.smallSpacing
                anchors.bottomMargin: Kirigami.Units.smallSpacing
                height: Math.round(Kirigami.Units.gridUnit * 1.2)
                spacing: Kirigami.Units.smallSpacing

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    opacity: delegateItem.jpegHighReady ? 1.0 : 0.4

                    RowLayout {
                        anchors.fill: parent
                        spacing: 2

                        Kirigami.Icon {
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            source: "image-jpeg"
                        }

                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: "Hi"
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            elide: Text.ElideRight
                        }
                    }

                    DnD.DragArea {
                        id: jpegHighDragArea
                        anchors.fill: parent
                        supportedActions: Qt.CopyAction
                        enabled: delegateItem.jpegHighReady
                        mimeData {
                            url: delegateItem.jpegHighReady ? "file://" + delegateItem.jpegHighPath : ""
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    opacity: delegateItem.jpegLowReady ? 1.0 : 0.4

                    RowLayout {
                        anchors.fill: parent
                        spacing: 2

                        Kirigami.Icon {
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            source: "image-jpeg"
                        }

                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: "Lo"
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            elide: Text.ElideRight
                        }
                    }

                    DnD.DragArea {
                        id: jpegLowDragArea
                        anchors.fill: parent
                        supportedActions: Qt.CopyAction
                        enabled: delegateItem.jpegLowReady
                        mimeData {
                            url: delegateItem.jpegLowReady ? "file://" + delegateItem.jpegLowPath : ""
                        }
                    }
                }
            }

            // Right-click overlay
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                z: 1
                onClicked: (mouse) => {
                    fileContextMenu.popup()
                }
            }

            QQC2.Menu {
                id: fileContextMenu

                QQC2.MenuItem {
                    text: i18n("Open")
                    icon.name: "document-open"
                    onTriggered: Qt.openUrlExternally(delegateItem.fileUrl)
                }

                QQC2.MenuItem {
                    text: i18n("Open Containing Folder")
                    icon.name: "folder-open"
                    onTriggered: Qt.openUrlExternally(rawModel.folder)
                }

                QQC2.MenuSeparator {}

                QQC2.MenuItem {
                    text: i18n("Copy File Path")
                    icon.name: "edit-copy-path"
                    onTriggered: {
                        clipboardHelper.text = delegateItem.filePath
                        clipboardHelper.selectAll()
                        clipboardHelper.copy()
                    }
                }
            }
        }
    }
}
