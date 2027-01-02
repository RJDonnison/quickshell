import QtQuick
import QtQuick.Controls
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami
import qs.config
import qs.services

Flickable {
    id: root

    width: 36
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

        onActiveTaskChanged: root.resolveTask(tasks.activeTask)
    }

    function resolveTask(index) {
        const appId = tasks.data(index, TaskManager.AbstractTasksModel.AppId);
        const appName = tasks.data(index, TaskManager.AbstractTasksModel.AppName);
        const launcherUrl = tasks.data(index, TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon);
        if (appId || appName || launcherUrl)
            NotificationService.resolveForApp(appId, appName, launcherUrl);
    }

    function activateTask(row, grouped) {
        if (!grouped) {
            const index = tasks.makeModelIndex(row);
            tasks.requestActivate(index);
            root.resolveTask(index);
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
        const target = tasks.makeModelIndex(row, next);
        tasks.requestActivate(target);
        root.resolveTask(target);
    }

    Column {
        id: tasksColumn
        width: root.width
        spacing: 6

        move: Transition {
            enabled: !Theme.reducedMotion
            NumberAnimation { property: "y"; duration: Theme.enterMotion; easing.type: Theme.enterCurve }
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
                    radius: Theme.cardRadius
                    color: cell.down ? Theme.surfacePressed
                        : cell.hovered ? Theme.surfaceHover
                        : cell.model.IsActive ? Theme.surfaceElevated
                        : "transparent"
                    border.width: cell.visualFocus ? 1 : 0
                    border.color: Theme.focusOutline
                    Behavior on color { ColorAnimation { duration: Theme.fastMotion } }
                }

                contentItem: Item {
                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 16
                        radius: 2
                        color: Theme.accentColor
                        opacity: cell.model.IsActive ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.fastMotion } }
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        source: cell.model.decoration
                        fallback: "application-x-executable"
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 4
                        visible: cell.model.IsGroupParent
                        width: 5
                        height: 5
                        radius: 3
                        color: Theme.accentColor
                    }
                }
            }
        }
    }
}
