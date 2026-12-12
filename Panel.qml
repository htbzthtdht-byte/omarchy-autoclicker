import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Panel {
  id: root
  moduleName: "io.github.htbzthtdht-byte.autoclicker"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root
  readonly property color contentForeground: bar ? bar.barForeground : Commons.Color.foreground
  readonly property color urgentColor: bar ? bar.urgent : Commons.Color.urgent
  readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property bool clicking: hostWidget && hostWidget.clicking === true
  readonly property int clickCount: hostWidget ? hostWidget.clickCount : 0
  readonly property string engineError: {
    var engine = hostWidget ? hostWidget.engine : null
    return engine ? String(engine.lastError || "") : ""
  }
  readonly property int intervalMs: hostWidget ? hostWidget.intervalMs : 100
  readonly property string buttonName: hostWidget ? hostWidget.buttonName : "left"
  readonly property string clickType: hostWidget ? hostWidget.clickType : "single"
  readonly property int repeatCount: hostWidget ? hostWidget.repeatCount : 0
  readonly property int jitterMs: hostWidget ? hostWidget.jitterMs : 0
  readonly property int holdMs: hostWidget ? hostWidget.holdMs : 40
  readonly property string positionMode: hostWidget ? hostWidget.positionMode : "cursor"
  readonly property int fixedX: hostWidget ? hostWidget.fixedX : 0
  readonly property int fixedY: hostWidget ? hostWidget.fixedY : 0

  function open() {
    root.controller.show()
  }

  function close() {
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  function commit(values) {
    if (root.hostWidget && root.hostWidget.persistSettings)
      root.hostWidget.persistSettings(values)
  }

  function setupScript() {
    var text = Qt.resolvedUrl("setup.sh").toString()
    if (text.indexOf("file://") === 0) text = text.substring(7)
    return decodeURIComponent(text)
  }

  function openSetup() {
    if (!root.bar || !root.bar.run) return
    root.bar.run("omarchy-launch-floating-terminal-with-presentation " +
      Util.shellQuote(root.setupScript()))
  }

  function capturePointer() {
    cursorProbe.running = true
  }

  Process {
    id: cursorProbe
    command: ["hyprctl", "cursorpos"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parts = String(text || "").split(",")
        if (parts.length < 2) return
        var x = Math.round(Number(parts[0]))
        var y = Math.round(Number(parts[1]))
        if (!isFinite(x) || !isFinite(y)) return
        root.commit({ positionMode: "fixed", fixedX: x, fixedY: y })
      }
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(content.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: content
        width: parent.width
        spacing: Style.space(10)

        Text {
          width: parent.width
          text: "Auto clicker"
          color: root.contentForeground
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.engineError !== ""
            ? root.engineError
            : (root.clicking
              ? ("Running · " + root.clickCount + " clicks")
              : "Stopped")
          color: root.engineError !== "" ? root.urgentColor : Qt.darker(root.contentForeground, 1.35)
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.body
        }

        Button {
          width: parent.width
          text: root.clicking ? "Stop" : "Start"
          active: root.clicking
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onClicked: {
            if (root.hostWidget) root.hostWidget.toggleClicking()
          }
        }

        PanelSeparator { foreground: root.contentForeground }

        PanelSectionHeader {
          text: "MOUSE BUTTON"
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
        }

        ButtonGroup {
          width: parent.width
          value: root.buttonName
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          options: [
            { value: "left", label: "Left" },
            { value: "right", label: "Right" },
            { value: "middle", label: "Middle" }
          ]
          onChanged: function(value) { root.commit({ button: value }) }
        }

        PanelSectionHeader {
          text: "CLICK"
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
        }

        ButtonGroup {
          width: parent.width
          value: root.clickType
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          options: [
            { value: "single", label: "Single" },
            { value: "double", label: "Double" },
            { value: "hold", label: "Hold" }
          ]
          onChanged: function(value) { root.commit({ clickType: value }) }
        }

        NumberField {
          width: parent.width
          fieldWidth: parent.width
          label: "Pause between clicks (ms)"
          from: 20
          to: 60000
          stepSize: 10
          value: root.intervalMs
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onModified: function(value) { root.commit({ intervalMs: value }) }
        }

        NumberField {
          width: parent.width
          fieldWidth: parent.width
          label: "Repeat count (0 = until stopped)"
          from: 0
          to: 1000000
          stepSize: 1
          value: root.repeatCount
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onModified: function(value) { root.commit({ repeatCount: value }) }
        }

        NumberField {
          width: parent.width
          fieldWidth: parent.width
          label: "Extra random pause (ms)"
          from: 0
          to: 5000
          stepSize: 10
          value: root.jitterMs
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onModified: function(value) { root.commit({ jitterMs: value }) }
        }

        NumberField {
          visible: root.clickType === "hold"
          width: parent.width
          fieldWidth: parent.width
          label: "Hold duration (ms)"
          from: 1
          to: 10000
          stepSize: 10
          value: root.holdMs
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onModified: function(value) { root.commit({ holdMs: value }) }
        }

        PanelSeparator { foreground: root.contentForeground }

        Toggle {
          width: parent.width
          label: "Fixed point"
          description: "Move back to a captured spot before each click"
          checked: root.positionMode === "fixed"
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onClicked: {
            root.commit({
              positionMode: root.positionMode === "fixed" ? "cursor" : "fixed"
            })
          }
        }

        Text {
          visible: root.positionMode === "fixed"
          width: parent.width
          text: "Captured at " + root.fixedX + ", " + root.fixedY
          color: Qt.darker(root.contentForeground, 1.35)
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.caption
        }

        Button {
          visible: root.positionMode === "fixed"
          width: parent.width
          text: "Capture pointer"
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onClicked: root.capturePointer()
        }

        PanelSeparator { foreground: root.contentForeground }

        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          text: "Super+Alt+C starts and stops. Super+Alt+Shift+C opens this panel. Move the pointer off the bar before starting, or the clicks will land on the bar."
          color: Qt.darker(root.contentForeground, 1.35)
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.caption
        }

        Button {
          width: parent.width
          text: "Set up ydotool"
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          onClicked: root.openSetup()
        }
      }
    }
  }
}
