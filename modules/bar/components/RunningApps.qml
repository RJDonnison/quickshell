import QtQuick
import QtQuick.Layouts
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami
import qs.config

Item {
    id: root

    property int iconSize: 28
    property int cellPadding: 6
    property int itemSpacing: 6
    property color hoverColor: Theme.foregroundColor
    property color activeAccent: Theme.accentColor
    property color badgeColor: Theme.accentColor

    implicitWidth: iconSize + cellPadding * 2
    implicitHeight: column.implicitHeight

    // KWin's task model includes both native Wayland and XWayland windows.
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupApplications
        groupingWindowTasksThreshold: -1
        sortMode: TaskManager.TasksModel.SortManual
    }

    function activateTask(row, grouped) {
        if (!grouped) {
            tasks.requestActivate(tasks.makeModelIndex(row));
            return;
        }

        const parentIndex = tasks.makeModelIndex(row);
        const count = tasks.rowCount(parentIndex);
        let next = 0;
        for (let i = 0; i < count; i++) {
            const child = tasks.makeModelIndex(row, i);
            if (tasks.data(child, TaskManager.AbstractTasksModel.IsActive)) {
                next = (i + 1) % count;
                break;
            }
        }
        tasks.requestActivate(tasks.makeModelIndex(row, next));
    }

    ColumnLayout {
        id: column
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: root.itemSpacing

        Repeater {
            model: tasks

            delegate: Item {
                id: cell
                required property int index
                required property var model

                Layout.alignment: Qt.AlignHCenter
                implicitWidth: root.iconSize + root.cellPadding * 2
                implicitHeight: root.iconSize + root.cellPadding * 2

                Rectangle {
                    visible: cell.model.IsActive
                    width: 3
                    radius: 2
                    color: root.activeAccent
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height * 0.6
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: mouseArea.containsMouse ? root.hoverColor : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    source: cell.model.decoration
                    fallback: "application-x-executable"
                }

                Rectangle {
                    visible: cell.model.IsGroupParent
                    width: 6
                    height: 6
                    radius: 3
                    color: root.badgeColor
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 4
                    anchors.bottomMargin: 4
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activateTask(cell.index, cell.model.IsGroupParent)
                }
            }
        }
    }
}
