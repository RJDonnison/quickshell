import QtQuick
import qs.config
import qs.services

Item {
    id: root

    property int weekStartDay: 1
    property int cellSize: 32
    property int gridSpacing: 3
    readonly property int panelPadding: 8

    // Reuse Time's shared SystemClock and split to date parts so the grid only rebuilds at midnight.
    readonly property int todayYear: Time.date.getFullYear()
    readonly property int todayMonth: Time.date.getMonth()
    readonly property int todayDay: Time.date.getDate()
    property int viewYear: todayYear
    property int viewMonth: todayMonth
    property var selectedDate: null
    readonly property bool viewingTodayMonth: viewYear === todayYear && viewMonth === todayMonth

    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var dayLabels: {
        const base = ["S", "M", "T", "W", "T", "F", "S"]
        return base.slice(root.weekStartDay).concat(base.slice(0, root.weekStartDay))
    }

    property var gridCells: buildGrid()

    implicitWidth: root.cellSize * 7 + root.gridSpacing * 6 + root.panelPadding * 2
    implicitHeight: content.implicitHeight

    function isSelected(cell) {
        return root.selectedDate !== null
            && cell.year === root.selectedDate.year
            && cell.month === root.selectedDate.month
            && cell.day === root.selectedDate.day
    }

    function selectCell(cell) {
        if (isSelected(cell)) {
            root.selectedDate = null
            return
        }
        root.selectedDate = { year: cell.year, month: cell.month, day: cell.day }
        if (!cell.isCurrentMonth) {
            root.viewYear = cell.year
            root.viewMonth = cell.month
        }
    }
    function buildGrid() {
        const firstOfMonth = new Date(root.viewYear, root.viewMonth, 1)
        const startOffset = (firstOfMonth.getDay() - root.weekStartDay + 7) % 7
        const gridStart = new Date(root.viewYear, root.viewMonth, 1 - startOffset)

        const cells = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(gridStart)
            d.setDate(gridStart.getDate() + i)
            cells.push({
                year: d.getFullYear(),
                month: d.getMonth(),
                day: d.getDate(),
                isCurrentMonth: d.getMonth() === root.viewMonth,
                isToday: d.getFullYear() === root.todayYear &&
                         d.getMonth() === root.todayMonth &&
                         d.getDate() === root.todayDay
            })
        }
        return cells
    }

    function previousMonth() {
        if (root.viewMonth === 0) {
            root.viewMonth = 11
            root.viewYear -= 1
        } else {
            root.viewMonth -= 1
        }
    }

    function nextMonth() {
        if (root.viewMonth === 11) {
            root.viewMonth = 0
            root.viewYear += 1
        } else {
            root.viewMonth += 1
        }
    }

    function goToToday() {
        root.viewYear = root.todayYear
        root.viewMonth = root.todayMonth
        root.selectedDate = null
    }

    Column {
        id: content
        width: parent.width
        spacing: 10

        Item {
            id: header
            width: parent.width
            height: 30

            Rectangle {
                id: prevBtn
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                radius: Theme.controlRadius
                color: prevMouse.pressed ? Theme.surfacePressed
                    : prevMouse.containsMouse ? Theme.surfaceHover
                    : Theme.surfaceInteractive
                Behavior on color { ColorAnimation { duration: Theme.fastMotion } }

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "chevron_left"
                    size: 18
                    color: Theme.textColor
                }

                MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.previousMonth()
                }
            }

            Rectangle {
                anchors.left: prevBtn.right
                anchors.right: nextBtn.left
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                height: 28
                radius: Theme.controlRadius
                color: titleMouse.pressed ? Theme.surfacePressed
                    : titleMouse.containsMouse ? Theme.surfaceHover
                    : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fastMotion } }

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: root.monthNames[root.viewMonth] + " " + root.viewYear
                        color: Theme.textColor
                        font.pixelSize: Theme.textTitle
                        font.weight: Theme.weightTitle
                    }

                    Rectangle {
                        visible: !root.viewingTodayMonth
                        anchors.verticalCenter: parent.verticalCenter
                        width: 5
                        height: 5
                        radius: 3
                        color: Theme.accentColor
                    }
                }

                MouseArea {
                    id: titleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToToday()
                }
            }

            Rectangle {
                id: nextBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                radius: Theme.controlRadius
                color: nextMouse.pressed ? Theme.surfacePressed
                    : nextMouse.containsMouse ? Theme.surfaceHover
                    : Theme.surfaceInteractive
                Behavior on color { ColorAnimation { duration: Theme.fastMotion } }

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "chevron_right"
                    size: 18
                    color: Theme.textColor
                }

                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.nextMonth()
                }
            }
        }

        Rectangle {
            width: parent.width
            implicitHeight: gridColumn.implicitHeight + root.panelPadding * 2
            radius: Theme.cardRadius
            color: Theme.surfaceElevated

            Column {
                id: gridColumn
                x: root.panelPadding
                y: root.panelPadding
                width: parent.width - root.panelPadding * 2
                spacing: 6

                Row {
                    id: weekdayRow
                    spacing: root.gridSpacing

                    Repeater {
                        model: root.dayLabels
                        delegate: Text {
                            required property string modelData
                            width: root.cellSize
                            height: 20
                            text: modelData
                            color: Theme.textMuted
                            font.pixelSize: Theme.textCaption
                            font.weight: Theme.weightTitle
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.surfaceOutline
                }

                Grid {
                    id: grid
                    columns: 7
                    spacing: root.gridSpacing

                    Repeater {
                        model: root.gridCells
                        delegate: Rectangle {
                            id: dayCell
                            required property var modelData
                            readonly property bool selected: root.isSelected(modelData)

                            width: root.cellSize
                            height: root.cellSize
                            radius: root.cellSize / 2
                            color: modelData.isToday ? Theme.accentColor
                                : cellMouse.pressed ? Theme.surfacePressed
                                : selected ? Theme.surfaceActive
                                : cellMouse.containsMouse ? Theme.surfaceHover
                                : "transparent"
                            border.width: selected && !modelData.isToday ? 1 : 0
                            border.color: Theme.accentColor
                            Behavior on color { ColorAnimation { duration: Theme.fastMotion } }

                            Text {
                                anchors.centerIn: parent
                                text: dayCell.modelData.day
                                color: dayCell.modelData.isToday ? Theme.textOnAccent
                                    : dayCell.selected ? Theme.accentColor
                                    : dayCell.modelData.isCurrentMonth ? Theme.textColor
                                    : Theme.textSubtle
                                font.pixelSize: Theme.textMeta
                                font.weight: dayCell.modelData.isToday || dayCell.selected
                                    ? Theme.weightTitle
                                    : (dayCell.modelData.isCurrentMonth ? Theme.weightMedium : Theme.weightBody)
                            }

                            MouseArea {
                                id: cellMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectCell(dayCell.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
