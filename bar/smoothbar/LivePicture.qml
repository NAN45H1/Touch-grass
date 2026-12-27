import QtQuick
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TM

// A window as it looks now, as large as fits
Loader {
    id: root
    property var model          // Of Smooth.windows
    property real shape: { const g = model?.Geometry; return g && g.height > 0 ? g.width / g.height : 1.6; }
    readonly property bool live: item?.ready ?? false
    anchors.centerIn: parent
    active: visible && !!model && model.IsMinimized !== true
    width: Math.min(parent.width, parent.height * shape); height: width / shape
    sourceComponent: PipeWire.PipeWireSourceItem {
        nodeId: cast.nodeId
        TM.ScreencastingRequest { id: cast; uuid: String(root.model?.WinIdList?.[0] ?? "") }
    }
}
