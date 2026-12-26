import QtQuick
import QtQuick.Shapes
import ".."

// Seamless inverted-corner (concave fillet) shape that merges a menu flush into the top bar.
// Place at x = menuX - leftFillet, y = barBottom - 1, width = menuW + leftFillet + rightFillet, height = menuH + 1
Shape {
    id: root
    property real leftFillet: 16
    property real rightFillet: 16
    property real bottomRadius: 18
    property color fillColor: Theme.barBackground
    property color borderColor: Theme.barBorder
    property real borderWidth: 1

    readonly property real fl: Math.max(0, leftFillet)
    readonly property real fr: Math.max(0, rightFillet)
    readonly property real w: Math.max(0, width - fl - fr)
    readonly property real h: Math.max(0, height)
    readonly property real r: Math.max(0, Math.min(bottomRadius, w / 2, (h - 1 - Math.max(fl, fr)) / 2))

    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    // Filled silhouette (includes 1px top bridge overlapping bar bottom border)
    ShapePath {
        strokeWidth: 0
        strokeColor: "transparent"
        fillColor: root.fillColor

        startX: 0
        startY: 0
        PathLine { x: root.width; y: 0 }
        PathLine { x: root.width; y: 1 }
        PathQuad {
            x: root.fl + root.w
            y: 1 + root.fr
            controlX: root.fl + root.w
            controlY: 1
        }
        PathLine { x: root.fl + root.w; y: root.h - root.r }
        PathQuad {
            x: root.fl + root.w - root.r
            y: root.h
            controlX: root.fl + root.w
            controlY: root.h
        }
        PathLine { x: root.fl + root.r; y: root.h }
        PathQuad {
            x: root.fl
            y: root.h - root.r
            controlX: root.fl
            controlY: root.h
        }
        PathLine { x: root.fl; y: 1 + root.fl }
        PathQuad {
            x: 0
            y: 1
            controlX: root.fl
            controlY: 1
        }
        PathLine { x: 0; y: 0 }
    }

    // Continuous outer border curving from bar bottom -> fillets -> menu sides -> bottom
    ShapePath {
        strokeWidth: root.borderWidth
        strokeColor: root.borderColor
        fillColor: "transparent"
        capStyle: ShapePath.FlatCap

        startX: 0
        startY: 0.5
        PathQuad {
            x: root.fl
            y: 0.5 + root.fl
            controlX: root.fl
            controlY: 0.5
        }
        PathLine { x: root.fl; y: root.h - root.r }
        PathQuad {
            x: root.fl + root.r
            y: root.h - 0.5
            controlX: root.fl
            controlY: root.h - 0.5
        }
        PathLine { x: root.fl + root.w - root.r; y: root.h - 0.5 }
        PathQuad {
            x: root.fl + root.w
            y: root.h - root.r
            controlX: root.fl + root.w
            controlY: root.h - 0.5
        }
        PathLine { x: root.fl + root.w; y: 0.5 + root.fr }
        PathQuad {
            x: root.width
            y: 0.5
            controlX: root.fl + root.w
            controlY: 0.5
        }
    }
}
