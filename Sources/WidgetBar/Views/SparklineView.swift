import SwiftUI

struct SparklineView: View {
    let values: [Double]
    let minValue: Double
    let maxValue: Double
    let color: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let pts = normalizedPoints(width: w, height: h)

            if pts.count >= 2 {
                ZStack {
                    // Subtle gradient fill
                    Path { path in
                        path.move(to: CGPoint(x: pts[0].x, y: h))
                        for pt in pts {
                            path.addLine(to: pt)
                        }
                        path.addLine(to: CGPoint(x: pts.last!.x, y: h))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.28), color.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    // Crisp line
                    Path { path in
                        path.move(to: pts[0])
                        for pt in pts.dropFirst() {
                            path.addLine(to: pt)
                        }
                    }
                    .stroke(color, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                }
            } else {
                Rectangle()
                    .fill(color.opacity(0.08))
                    .frame(height: 1)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
    }

    private func normalizedPoints(width: CGFloat, height: CGFloat) -> [CGPoint] {
        guard values.count >= 2 else { return [] }
        let span = max(0.001, maxValue - minValue)
        let stepX = width / CGFloat(values.count - 1)
        return values.enumerated().map { idx, val in
            let clamped = min(max(val, minValue), maxValue)
            let norm = (clamped - minValue) / span
            let x = CGFloat(idx) * stepX
            let y = height - (CGFloat(norm) * (height - 4)) - 2
            return CGPoint(x: x, y: y)
        }
    }
}
