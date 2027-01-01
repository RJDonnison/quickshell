import QtQuick
import QtQuick.Controls
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami
import qs.config
import qs.services

Flickable {
    id: root

    width: 40
    contentWidth: width
    contentHeight: tasksColumn.implicitHeight
    flickableDirection: Flickable.VerticalFlick
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // KWin's task model includes both native Wayland and XWayland windows.
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupApplications
        groupingWindowTasksThreshold: -1
        sortMode: TaskManager.TasksModel.SortManual

        onActiveTaskChanged: {
            const appId = tasks.data(tasks.activeTask, TaskManager.AbstractTasksModel.AppId);
            const appName = tasks.data(tasks.activeTask, TaskManager.AbstractTasksModel.AppName);
            if (appId || appName)
                NotificationService.resolveForApp(appId, appName);
        }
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

    Column {
        id: tasksColumn
        width: root.width
        spacing: 6

        move: Transition {
            enabled: !Theme.reducedMotion
            NumberAnimation { property: "y"; duration: Theme.enterMotion; easing.type: Easing.OutCubic }
        }

        Repeater {
            id: taskRepeater
            model: tasks

            delegate: AbstractButton {
                id: cell
                required property int index
                required property var model

                width: root.width
                height: width
                padding: 0
                hoverEnabled: true
                text: model.display ?? "Application"
                Accessible.name: model.IsGroupParent ? text + ", " + model.ChildCount + " windows" : text
                onClicked: root.activateTask(index, model.IsGroupParent)

                background: Rectangle {
                    radius: 8
                    color: cell.hovered || cell.down || cell.visualFocus ? Theme.foregroundColor : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.fastMotion } }
                }

                contentItem: Item {
                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: parent.height * 0.6
                        radius: 2
                        color: Theme.accentColor
                        opacity: cell.model.IsActive ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.fastMotion } }
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        source: cell.model.decoration
                        fallback: "application-x-executable"
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 4
                        visible: cell.model.IsGroupParent
                        width: 6
                        height: 6
                        radius: 3
                        color: Theme.accentColor
                    }
                }
            }
        }
    }
}
