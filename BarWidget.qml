import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.htbzthtdht-byte.autoclicker"

  property QtObject engine: null

  readonly property int intervalMs: clampInt(setting("intervalMs", 100), 20, 60000, 100)
  readonly property string buttonName: normalizedButton(setting("button", "left"))
  readonly property string clickType: normalizedType(setting("clickType", "single"))
  readonly property int repeatCount: clampInt(setting("repeatCount", 0), 0, 1000000, 0)
  readonly property int jitterMs: clampInt(setting("jitterMs", 0), 0, 5000, 0)
  readonly property int holdMs: clampInt(setting("holdMs", 40), 1, 10000, 40)
  readonly property string positionMode: String(setting("positionMode", "cursor")) === "fixed" ? "fixed" : "cursor"
  readonly property int fixedX: clampInt(setting("fixedX", 0), -100000, 100000, 0)
  readonly property int fixedY: clampInt(setting("fixedY", 0), -100000, 100000, 0)
  readonly property bool clicking: engine && engine.running === true
  readonly property int clickCount: engine ? engine.clicks : 0

  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool popoutSwitchClosing: panelLoader.item
    ? panelLoader.item.popoutSwitchClosing === true
    : false
  readonly property real openPanelIndicatorWidth: button.labelWidth

  function clampInt(value, from, to, fallback) {
    var number = Number(value)
    if (!isFinite(number)) return fallback
    number = Math.round(number)
    if (number < from) return from
    if (number > to) return to
    return number
  }

  function normalizedButton(value) {
    var name = String(value || "left")
    if (name === "right" || name === "middle") return name
    return "left"
  }

  function normalizedType(value) {
    var name = String(value || "single")
    if (name === "double" || name === "hold") return name
    return "single"
  }

  function configFrom(entry) {
    entry = entry || {}
    return {
      intervalMs: root.clampInt(entry.intervalMs, 20, 60000, 100),
      button: root.normalizedButton(entry.button),
      clickType: root.normalizedType(entry.clickType),
      repeatCount: root.clampInt(entry.repeatCount, 0, 1000000, 0),
      jitterMs: root.clampInt(entry.jitterMs, 0, 5000, 0),
      holdMs: root.clampInt(entry.holdMs, 1, 10000, 40),
      positionMode: String(entry.positionMode || "cursor") === "fixed" ? "fixed" : "cursor",
      fixedX: root.clampInt(entry.fixedX, -100000, 100000, 0),
      fixedY: root.clampInt(entry.fixedY, -100000, 100000, 0)
    }
  }

  function currentConfig() {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    return root.configFrom(entry)
  }

  function refreshEngine() {
    var api = root.bar && root.bar.shell
    var next = api && api.serviceFor ? api.serviceFor(root.moduleName) : null
    if (next !== root.engine) root.engine = next
  }

  function persistSettings(values) {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    for (var name in values) entry[name] = values[name]
    root.settings = entry
    if (panelLoader.item && "settings" in panelLoader.item) panelLoader.item.settings = entry
    var shellApi = root.bar && root.bar.shell
    if (shellApi && typeof shellApi.updateEntryInline === "function")
      shellApi.updateEntryInline(root.moduleName, entry)
    root.refreshEngine()
    if (root.engine && root.engine.apply) root.engine.apply(root.configFrom(entry), true)
  }

  function toggleClicking() {
    root.refreshEngine()
    if (!root.engine || !root.engine.toggle) {
      root.open()
      return
    }
    if (root.engine.apply) root.engine.apply(root.currentConfig(), false)
    root.engine.toggle()
  }

  function open() {
    if (panelLoader.item) panelLoader.item.open()
  }

  function close() {
    if (panelLoader.item) panelLoader.item.close()
  }

  function togglePanel() {
    if (panelLoader.item) panelLoader.item.toggle()
  }

  function closeForPopoutSwitch() {
    if (panelLoader.item) panelLoader.item.closeForPopoutSwitch()
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: {
    root.refreshEngine()
    root.injectPanel()
  }
  onSettingsChanged: root.injectPanel()
  onEngineChanged: {
    if (root.engine && root.engine.apply) root.engine.apply(root.currentConfig(), false)
  }
  Component.onCompleted: root.refreshEngine()

  Timer {
    interval: 1000
    repeat: true
    running: root.engine === null
    onTriggered: root.refreshEngine()
  }

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.vertical ? (root.clicking ? "●" : "AC") : (root.clicking ? "Clicking" : "Click")
    active: root.clicking
    tooltipText: root.clicking
      ? ("Auto clicker running, " + root.clickCount + " clicks. Right-click or Super+Alt+C stops it.")
      : "Auto clicker. Left-click opens controls. Right-click or Super+Alt+C starts it."

    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) root.toggleClicking()
      else if (buttonCode === Qt.LeftButton) root.togglePanel()
    }
  }
}
