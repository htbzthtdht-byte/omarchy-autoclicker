import QtQuick
import Quickshell
import Quickshell.Io

// One click engine for every monitor. The bar widget pushes settings here
// and the hotkey talks to this process over shell IPC.
Item {
  id: root

  property var shell: null
  property int intervalMs: 100
  property int button: 0
  property string clickType: "single"
  property int repeatCount: 0
  property int jitterMs: 0
  property int holdMs: 40
  property string positionMode: "cursor"
  property int fixedX: 0
  property int fixedY: 0
  property int clicks: 0
  property string lastError: ""
  property bool restartPending: false

  readonly property bool running: clicker.running

  function clampInt(value, from, to, fallback) {
    var number = Number(value)
    if (!isFinite(number)) return fallback
    number = Math.round(number)
    if (number < from) return from
    if (number > to) return to
    return number
  }

  function scriptFile() {
    var text = Qt.resolvedUrl("click-loop.sh").toString()
    if (text.indexOf("file://") === 0) text = text.substring(7)
    return decodeURIComponent(text)
  }

  function apply(config, restartIfRunning) {
    if (!config) return
    root.intervalMs = root.clampInt(config.intervalMs, 20, 60000, 100)
    var buttonName = String(config.button || "left")
    root.button = buttonName === "right" ? 1 : (buttonName === "middle" ? 2 : 0)
    var typeName = String(config.clickType || "single")
    root.clickType = (typeName === "double" || typeName === "hold") ? typeName : "single"
    root.repeatCount = root.clampInt(config.repeatCount, 0, 1000000, 0)
    root.jitterMs = root.clampInt(config.jitterMs, 0, 5000, 0)
    root.holdMs = root.clampInt(config.holdMs, 1, 10000, 40)
    root.positionMode = String(config.positionMode || "cursor") === "fixed" ? "fixed" : "cursor"
    root.fixedX = root.clampInt(config.fixedX, -100000, 100000, 0)
    root.fixedY = root.clampInt(config.fixedY, -100000, 100000, 0)
    if (restartIfRunning && clicker.running) root.start()
  }

  function commandArgs() {
    var x = root.positionMode === "fixed" ? String(root.fixedX) : "-"
    var y = root.positionMode === "fixed" ? String(root.fixedY) : "-"
    return [
      root.scriptFile(),
      String(root.button),
      String(root.intervalMs),
      String(root.repeatCount),
      String(root.jitterMs),
      String(root.holdMs),
      root.clickType,
      x,
      y
    ]
  }

  function launch() {
    root.restartPending = false
    root.clicks = 0
    clicker.command = root.commandArgs()
    clicker.running = true
  }

  function start() {
    root.lastError = ""
    if (clicker.running) {
      root.restartPending = true
      clicker.running = false
      return
    }
    root.launch()
  }

  function stop() {
    root.restartPending = false
    clicker.running = false
  }

  function toggle() {
    if (clicker.running) root.stop()
    else root.start()
  }

  Process {
    id: clicker
    command: ["true"]

    stderr: StdioCollector {
      id: errors
    }

    onExited: function(exitCode) {
      if (root.restartPending) {
        root.launch()
        return
      }
      if (exitCode !== 0) {
        var message = String(errors.text || "").trim()
        root.lastError = message !== "" ? message : ("Clicking stopped (exit " + exitCode + ").")
      }
    }
  }

  Timer {
    interval: Math.max(20, root.intervalMs)
    repeat: true
    running: clicker.running
    onTriggered: root.clicks += 1
  }

  IpcHandler {
    target: "io.github.htbzthtdht-byte.autoclicker"

    function toggle(): string {
      root.toggle()
      return root.running ? "running" : "stopped"
    }

    function start(): string {
      root.start()
      return root.running ? "running" : (root.lastError || "stopped")
    }

    function stop(): string {
      root.stop()
      return "stopped"
    }

    function status(): string {
      return JSON.stringify({
        running: root.running,
        clicks: root.clicks,
        error: root.lastError,
        intervalMs: root.intervalMs,
        button: root.button,
        clickType: root.clickType
      })
    }
  }
}
