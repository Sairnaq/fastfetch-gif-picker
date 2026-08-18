import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Ui

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false

  // "tenor" or "local"
  property string activeTab: "local"
  property string searchText: ""
  property int selectedIndex: 0
  property int columns: 5
  property string statusMessage: ""

  // Tenor pagination state
  property int tenorPage: 1
  property bool tenorLoadingMore: false

  property string manager: Quickshell.env("HOME") + "/.config/omarchy/plugins/fastfetch-gif-picker/ffgif-manager"
  property color background: Color.menu.background
  property color foreground: Color.menu.text
  property color scrim: Color.menu.scrim
  property color selectedBackground: Color.menu.selectedBackground
  property color selectedText: Color.menu.selectedText
  property color accentColor: Color.accent || "#e5c07b"
  property color deleteHoverColor: "#e06c75"
  property var borderSpec: Border.surfaceSpec("menu", "border", Color.menu.border, Math.max(1, Style.space(2)))

  readonly property var categories: ["Trending", "✨ Stickers", "Anime", "Dance", "Cat", "Reaction", "Gaming", "Meme", "Vibe"]
  property var rawLocalRecords: []

  function open(payload) {
    opened = true
    searchText = ""
    selectedIndex = 0
    statusMessage = ""
    tenorPage = 1
    tenorLoadingMore = false
    refreshLocal()
    if (activeTab === "tenor" && tenorModel.count === 0) {
      triggerTenorSearch("")
    }
    Qt.callLater(function() { searchInput.forceActiveFocus() })
  }

  function close() { opened = false }

  function dismiss() {
    opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "fastfetch-gif-picker")
  }

  function switchTab(tab) {
    if (activeTab === tab) return
    activeTab = tab
    selectedIndex = 0
    searchText = ""
    statusMessage = ""
    if (tab === "local") {
      refreshLocal()
    } else {
      tenorPage = 1
      tenorLoadingMore = false
      triggerTenorSearch("")
    }
    Qt.callLater(function() { searchInput.forceActiveFocus() })
  }

  function refreshLocal() {
    if (!listProc.running) listProc.running = true
  }

  function triggerTenorSearch(query) {
    if (tenorProc.running) tenorProc.running = false
    tenorPage = 1
    tenorLoadingMore = false
    var q = (query !== undefined ? query : searchText).trim()
    tenorProc.command = ["python3", root.manager, "search-tenor", q, "--page", "1"]
    tenorProc.running = true
  }

  function loadMoreTenor() {
    if (tenorProc.running || tenorLoadingMore) return
    tenorPage += 1
    tenorLoadingMore = true
    statusMessage = "Loading more GIFs (Page " + tenorPage + ")..."
    var q = searchText.trim()
    tenorProc.command = ["python3", root.manager, "search-tenor", q, "--page", String(tenorPage)]
    tenorProc.running = true
  }

  function rebuildLocal(records) {
    rawLocalRecords = records || []
    filterLocal(searchText)
  }

  function filterLocal(query) {
    localModel.clear()
    var needle = (query || "").toLowerCase().trim()
    for (var i = 0; i < rawLocalRecords.length; i++) {
      var item = rawLocalRecords[i]
      if (!needle || String(item.name).toLowerCase().indexOf(needle) !== -1) {
        localModel.append({
          name: item.name,
          path: item.path,
          sourceUrl: "",
          starred: item.starred,
          remote: false
        })
      }
    }
    if (selectedIndex >= localModel.count) selectedIndex = Math.max(0, localModel.count - 1)
  }

  function toggleLocalStar(index) {
    if (index < 0 || index >= localModel.count || toggleProc.running) return
    var item = localModel.get(index)
    toggleProc.command = ["python3", root.manager, "toggle", item.name]
    toggleProc.running = true
  }

  function currentModel() { return activeTab === "tenor" ? tenorModel : localModel }
  function currentCount() { return currentModel().count }
  function currentItem(index) { return currentModel().get(index) }

  function activate(index) {
    if (index < 0 || index >= currentCount()) return
    var item = currentItem(index)
    if (activeTab === "tenor") {
      if (!remoteImportProc.running) {
        statusMessage = "Downloading & starring '" + item.name + "'..."
        remoteImportProc.command = ["python3", root.manager, "import-url", "--star", item.sourceUrl]
        remoteImportProc.running = true
      }
    } else {
      toggleLocalStar(index)
    }
  }

  function previewLocal(index) {
    if (index < 0 || index >= localModel.count || previewProc.running) return
    var item = localModel.get(index)
    previewProc.command = ["python3", root.manager, "preview", item.name]
    previewProc.running = true
  }

  function deleteLocal(index) {
    if (index < 0 || index >= localModel.count) return
    var item = localModel.get(index)
    var name = item.name
    statusMessage = "Deleted '" + name + "' to trash"
    statusTimer.restart()

    // Immediate UI removal
    localModel.remove(index)

    // Remove from cached records
    for (var r = 0; r < rawLocalRecords.length; r++) {
      if (rawLocalRecords[r].name === name) {
        rawLocalRecords.splice(r, 1)
        break
      }
    }

    if (selectedIndex >= localModel.count) selectedIndex = Math.max(0, localModel.count - 1)

    // Run delete command in background
    deleteProc.command = ["python3", root.manager, "delete", name]
    deleteProc.running = true
  }

  ListModel { id: localModel }
  ListModel { id: tenorModel }

  Timer {
    id: tenorDebounce
    interval: 320
    repeat: false
    onTriggered: root.triggerTenorSearch(root.searchText)
  }

  Timer {
    id: statusTimer
    interval: 3500
    repeat: false
    onTriggered: root.statusMessage = ""
  }

  Process {
    id: listProc
    command: ["python3", root.manager, "list"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try { root.rebuildLocal(JSON.parse(text || "[]")) }
        catch (error) { root.rebuildLocal([]) }
      }
    }
  }

  Process {
    id: deleteProc
    onExited: root.refreshLocal()
  }

  Process {
    id: toggleProc
    onExited: root.refreshLocal()
  }

  Process {
    id: tenorProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var records = JSON.parse(text || "[]")
          if (!root.tenorLoadingMore) {
            tenorModel.clear()
          }
          for (var i = 0; i < records.length; i++) {
            tenorModel.append(records[i])
          }
          if (root.tenorLoadingMore) {
            root.statusMessage = "Loaded Page " + root.tenorPage + " (" + tenorModel.count + " total GIFs)"
          }
        } catch (error) {}
        root.tenorLoadingMore = false
        if (root.selectedIndex >= tenorModel.count) root.selectedIndex = 0
      }
    }
  }

  Process {
    id: remoteImportProc
    onExited: {
      root.statusMessage = "★ Added to Fastfetch rotation!"
      statusTimer.restart()
      root.refreshLocal()
    }
  }

  Process {
    id: importProc
    command: ["python3", root.manager, "import-clipboard"]
    onExited: {
      root.statusMessage = "Imported GIF from clipboard!"
      statusTimer.restart()
      root.refreshLocal()
    }
  }

  Process {
    id: previewProc
  }

  PanelWindow {
    id: panel
    visible: root.opened
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "fastfetch-gif-picker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    Rectangle { anchors.fill: parent; color: root.scrim }
    MouseArea { anchors.fill: parent; onClicked: root.dismiss() }

    BorderSurface {
      id: card
      width: Math.min(1080, panel.width - Style.gapsOut * 2)
      height: Math.min(780, panel.height - Style.gapsOut * 2)
      anchors.centerIn: parent
      color: root.background
      borderSpec: root.borderSpec
      radius: Style.cornerRadius
      padding: Style.spacing.panelPadding

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: globalKeyScope
        anchors.fill: parent
        anchors.margins: Style.spacing.panelPadding
        focus: true

        function handleKey(event) {
          if (event.key === Qt.Key_Escape) {
            if (searchInput.text) { searchInput.text = ""; root.searchText = "" }
            else root.dismiss()
            event.accepted = true
          } else if (event.key === Qt.Key_Tab) {
            root.switchTab(root.activeTab === "tenor" ? "local" : "tenor")
            event.accepted = true
          } else if (event.key === Qt.Key_Delete && root.activeTab === "local") {
            root.deleteLocal(root.selectedIndex)
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown && root.activeTab === "tenor") {
            root.loadMoreTenor()
            event.accepted = true
          } else if (event.key === Qt.Key_Left && root.selectedIndex > 0) {
            root.selectedIndex -= 1
            event.accepted = true
          } else if (event.key === Qt.Key_Right && root.selectedIndex < root.currentCount() - 1) {
            root.selectedIndex += 1
            event.accepted = true
          } else if (event.key === Qt.Key_Up && root.selectedIndex >= root.columns) {
            root.selectedIndex -= root.columns
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            if (root.selectedIndex + root.columns < root.currentCount()) {
              root.selectedIndex += root.columns
            } else if (root.activeTab === "tenor") {
              root.loadMoreTenor()
            }
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.activeTab === "tenor") root.activate(root.selectedIndex)
            else root.previewLocal(root.selectedIndex)
            event.accepted = true
          } else if (event.key === Qt.Key_Space && (event.modifiers & Qt.ControlModifier)) {
            root.activate(root.selectedIndex)
            event.accepted = true
          } else if (event.key === Qt.Key_V && (event.modifiers & Qt.ControlModifier)) {
            if (!importProc.running) importProc.running = true
            event.accepted = true
          }
          if (event.accepted) grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
        }

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) { globalKeyScope.handleKey(event) }

        Column {
          anchors.fill: parent
          spacing: Style.spacing.sm

          // Top Header & Tab Bar
          Row {
            width: parent.width
            height: 38
            spacing: Style.spacing.md

            Text {
              text: "Fastfetch GIF Hub"
              color: root.foreground
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.heading
              anchors.verticalCenter: parent.verticalCenter
            }

            // Tabs
            Row {
              spacing: 6
              anchors.verticalCenter: parent.verticalCenter

              // Local Library Tab
              Rectangle {
                width: 140
                height: 32
                radius: Style.cornerRadius
                color: root.activeTab === "local" ? root.selectedBackground : "transparent"
                border.color: root.activeTab === "local" ? root.selectedBackground : Color.menu.border
                border.width: 1

                Row {
                  anchors.centerIn: parent
                  spacing: 6
                  Text {
                    text: "★ My GIFs (" + root.rawLocalRecords.length + ")"
                    color: root.activeTab === "local" ? root.selectedText : root.foreground
                    font.family: Style.font.menuFamily
                    font.pixelSize: Style.font.body
                    font.bold: root.activeTab === "local"
                  }
                }

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.switchTab("local")
                }
              }

              // Tenor Tab
              Rectangle {
                width: 130
                height: 32
                radius: Style.cornerRadius
                color: root.activeTab === "tenor" ? root.selectedBackground : "transparent"
                border.color: root.activeTab === "tenor" ? root.selectedBackground : Color.menu.border
                border.width: 1

                Row {
                  anchors.centerIn: parent
                  spacing: 6
                  Text {
                    text: "🌐 Tenor Search"
                    color: root.activeTab === "tenor" ? root.selectedText : root.foreground
                    font.family: Style.font.menuFamily
                    font.pixelSize: Style.font.body
                    font.bold: root.activeTab === "tenor"
                  }
                }

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.switchTab("tenor")
                }
              }
            }

            // Status message
            Item {
              height: parent.height
              width: parent.width - 460
              clip: true

              Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.statusMessage ? root.statusMessage :
                      (tenorProc.running ? "Searching Tenor..." :
                      (remoteImportProc.running ? "Importing GIF..." :
                      (root.activeTab === "tenor" ? "Live search as you type · Click or Enter to star" : "Del / : Trash · Space: Star · Enter: Preview")))
                color: root.statusMessage.indexOf("★") !== -1 ? root.accentColor : (root.statusMessage.indexOf("Deleted") !== -1 ? root.deleteHoverColor : root.foreground)
                opacity: root.statusMessage ? 1.0 : 0.7
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.caption
                font.bold: root.statusMessage !== ""
              }
            }
          }

          // Search Bar Input
          Rectangle {
            width: parent.width
            height: 42
            radius: Style.cornerRadius
            color: Style.controlFill(searchInput.activeFocus, false, root.foreground, root.accentColor)
            border.color: searchInput.activeFocus ? root.selectedBackground : Color.menu.border
            border.width: 1

            Row {
              anchors.fill: parent
              anchors.leftMargin: 12
              anchors.rightMargin: 12
              spacing: 8

              Text {
                text: ""
                color: root.foreground
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                anchors.verticalCenter: parent.verticalCenter
              }

              TextInput {
                id: searchInput
                width: parent.width - 60
                anchors.verticalCenter: parent.verticalCenter
                color: root.foreground
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.body
                focus: true
                selectByMouse: true

                Text {
                  anchors.fill: parent
                  verticalAlignment: Text.AlignVCenter
                  text: root.activeTab === "tenor" ? "Search Tenor for animated GIFs... (live search)" : "Filter local GIFs by filename..."
                  color: root.foreground
                  opacity: 0.4
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.body
                  visible: !searchInput.text
                }

                onTextChanged: {
                  root.searchText = text
                  if (root.activeTab === "tenor") {
                    tenorDebounce.restart()
                  } else {
                    root.filterLocal(text)
                  }
                }

                Keys.priority: Keys.BeforeItem
                Keys.onPressed: function(event) {
                  if (event.key === Qt.Key_Delete && root.activeTab === "local") {
                    root.deleteLocal(root.selectedIndex)
                    event.accepted = true
                  } else if (event.key === Qt.Key_PageDown && root.activeTab === "tenor") {
                    root.loadMoreTenor()
                    event.accepted = true
                  } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Up || event.key === Qt.Key_Down || event.key === Qt.Key_Return || event.key === Qt.Key_Enter || (event.key === Qt.Key_Space && (event.modifiers & Qt.ControlModifier))) {
                    globalKeyScope.handleKey(event)
                  }
                }
              }

              // Clear button
              Item {
                width: 24
                height: 24
                anchors.verticalCenter: parent.verticalCenter
                visible: searchInput.text !== ""

                Text {
                  anchors.centerIn: parent
                  text: ""
                  color: root.foreground
                  opacity: 0.6
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                }

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: { searchInput.text = ""; root.searchText = "" }
                }
              }
            }
          }

          // Category Pills (Tenor mode only)
          Row {
            width: parent.width
            height: 28
            spacing: 6
            visible: root.activeTab === "tenor"

            Repeater {
              model: root.categories

              Rectangle {
                height: 26
                width: categoryText.implicitWidth + 16
                radius: Style.cornerRadius
                color: root.searchText.toLowerCase() === modelData.toLowerCase() ? root.selectedBackground : "transparent"
                border.color: Color.menu.border
                border.width: 1

                Text {
                  id: categoryText
                  anchors.centerIn: parent
                  text: modelData
                  color: root.searchText.toLowerCase() === modelData.toLowerCase() ? root.selectedText : root.foreground
                  opacity: root.searchText.toLowerCase() === modelData.toLowerCase() ? 1.0 : 0.75
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.caption
                }

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    if (modelData === "Trending") {
                      searchInput.text = ""
                      root.triggerTenorSearch("")
                    } else if (modelData === "✨ Stickers") {
                      searchInput.text = "stickers"
                      root.triggerTenorSearch("stickers")
                    } else {
                      searchInput.text = modelData
                      root.triggerTenorSearch(modelData)
                    }
                  }
                }
              }
            }
          }

          // Grid of GIFs + Load More Footer
          Item {
            width: parent.width
            height: parent.height - (root.activeTab === "tenor" ? 158 : 90)

            GridView {
              id: grid
              anchors.fill: parent
              model: root.currentModel()
              cellWidth: width / root.columns
              cellHeight: 155
              clip: true
              boundsBehavior: Flickable.StopAtBounds

              delegate: Item {
                id: tileDelegate
                required property int index
                required property string name
                required property string path
                required property string sourceUrl
                required property bool starred
                required property bool remote
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                  anchors.fill: parent
                  anchors.margins: 5
                  radius: Style.cornerRadius
                  color: root.selectedIndex === index ? root.selectedBackground : "transparent"
                  border.color: root.selectedIndex === index ? root.selectedBackground : "transparent"
                  border.width: 1

                  Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Style.cornerRadius - 1
                    color: Style.controlFill(false, tileMouse.containsMouse, root.foreground, root.accentColor)

                    AnimatedImage {
                      id: preview
                      anchors.top: parent.top
                      anchors.topMargin: 6
                      anchors.horizontalCenter: parent.horizontalCenter
                      width: parent.width - 12
                      height: 104
                      fillMode: Image.PreserveAspectFit
                      source: remote ? path : "file://" + path
                      playing: root.opened
                      asynchronous: true
                    }

                    // Title label
                    Text {
                      anchors.left: parent.left
                      anchors.leftMargin: 8
                      anchors.right: remote ? starButton.left : deleteButton.left
                      anchors.rightMargin: 4
                      anchors.bottom: parent.bottom
                      anchors.bottomMargin: 6
                      text: name
                      color: root.foreground
                      font.family: Style.font.menuFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }

                    // Delete trash button (Local mode only)
                    Rectangle {
                      id: deleteButton
                      visible: !remote
                      anchors.right: starButton.left
                      anchors.rightMargin: 4
                      anchors.bottom: parent.bottom
                      anchors.bottomMargin: 4
                      width: 24
                      height: 22
                      radius: 4
                      color: deleteMouse.containsMouse ? root.deleteHoverColor : "transparent"

                      Text {
                        anchors.centerIn: parent
                        text: ""
                        color: deleteMouse.containsMouse ? "#ffffff" : root.foreground
                        opacity: deleteMouse.containsMouse ? 1.0 : 0.6
                        font.family: Style.font.family
                        font.pixelSize: Style.font.caption
                      }

                      MouseArea {
                        id: deleteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.deleteLocal(index)
                      }
                    }

                    // Star / Action badge
                    Rectangle {
                      id: starButton
                      anchors.right: parent.right
                      anchors.rightMargin: 6
                      anchors.bottom: parent.bottom
                      anchors.bottomMargin: 4
                      width: remote ? 52 : 24
                      height: 22
                      radius: 4
                      color: remote ? (root.selectedIndex === index ? root.selectedBackground : "transparent") : "transparent"

                      Row {
                        anchors.centerIn: parent
                        spacing: 2
                        Text {
                          text: remote ? "＋ Star" : (starred ? "★" : "☆")
                          color: starred ? root.accentColor : root.foreground
                          font.family: Style.font.menuFamily
                          font.pixelSize: remote ? Style.font.caption : Style.font.title
                          font.bold: starred || remote
                        }
                      }

                      MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activate(index)
                      }
                    }
                  }
                }

                MouseArea {
                  id: tileMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  z: -1
                  onContainsMouseChanged: if (containsMouse) root.selectedIndex = index
                  onClicked: {
                    root.selectedIndex = index
                    root.activate(index)
                  }
                  onDoubleClicked: {
                    if (root.activeTab === "local") root.previewLocal(index)
                  }
                }
              }
            }

            // Empty & Loading states
            Item {
              anchors.fill: parent
              visible: root.activeTab === "tenor" && !tenorProc.running && tenorModel.count === 0
              Column {
                anchors.centerIn: parent
                spacing: 8
                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: "No GIFs found on Tenor matching '" + root.searchText + "'"
                  color: root.foreground
                  opacity: 0.6
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.body
                }
                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: "Try searching another query or click one of the category tags above"
                  color: root.foreground
                  opacity: 0.4
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.caption
                }
              }
            }

            Item {
              anchors.fill: parent
              visible: root.activeTab === "local" && !listProc.running && localModel.count === 0
              Column {
                anchors.centerIn: parent
                spacing: 8
                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: root.searchText ? ("No saved GIFs matching '" + root.searchText + "'") : "No GIFs in your local library yet"
                  color: root.foreground
                  opacity: 0.6
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.body
                }
                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: "Switch to the Tenor tab above to browse, search, and star GIFs!"
                  color: root.foreground
                  opacity: 0.4
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.caption
                }
              }
            }
          }

          // Tenor Load More Footer
          Row {
            width: parent.width
            height: 32
            spacing: 12
            visible: root.activeTab === "tenor" && tenorModel.count > 0

            Text {
              text: "Showing " + tenorModel.count + " GIFs (Page " + root.tenorPage + ")"
              color: root.foreground
              opacity: 0.6
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
              anchors.verticalCenter: parent.verticalCenter
            }

            // Load More button
            Rectangle {
              height: 28
              width: 170
              radius: Style.cornerRadius
              color: loadMoreMouse.containsMouse ? root.selectedBackground : "transparent"
              border.color: loadMoreMouse.containsMouse ? root.selectedBackground : Color.menu.border
              border.width: 1
              anchors.verticalCenter: parent.verticalCenter

              Row {
                anchors.centerIn: parent
                spacing: 6
                Text {
                  text: root.tenorLoadingMore ? "" : ""
                  color: loadMoreMouse.containsMouse ? root.selectedText : root.foreground
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                }
                Text {
                  text: root.tenorLoadingMore ? "Loading Page " + (root.tenorPage + 1) + "..." : "Load More GIFs"
                  color: loadMoreMouse.containsMouse ? root.selectedText : root.foreground
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }
              }

              MouseArea {
                id: loadMoreMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.loadMoreTenor()
              }
            }

            Text {
              text: "· Tip: Press PgDn or Down arrow to load more"
              color: root.foreground
              opacity: 0.4
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
              anchors.verticalCenter: parent.verticalCenter
            }
          }
        }
      }
    }
  }
}
