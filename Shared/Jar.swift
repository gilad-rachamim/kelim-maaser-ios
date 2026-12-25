import SwiftUI

enum Palette {
    static let night = Color(red: 0.13, green: 0.06, blue: 0.18)      // חציל כהה
    static let plum = Color(red: 0.22, green: 0.11, blue: 0.30)
    static let mint = Color(red: 0.55, green: 0.94, blue: 0.78)
    static let cream = Color(red: 0.97, green: 0.95, blue: 0.99)
    static let lilac = Color(red: 0.82, green: 0.75, blue: 0.88)
}

struct JarShape: Shape {
    func path(in r: CGRect) -> Path {
        let neck = r.width * 0.16
        let top = r.minY + r.height * 0.10
        let shoulder = r.minY + r.height * 0.26
        let corner = r.width * 0.18
        var p = Path()
        p.move(to: CGPoint(x: r.minX + neck, y: top))
        p.addLine(to: CGPoint(x: r.maxX - neck, y: top))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: shoulder), control: CGPoint(x: r.maxX - neck * 0.2, y: top + r.height * 0.08))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - corner))
        p.addQuadCurve(to: CGPoint(x: r.maxX - corner, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + corner, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - corner), control: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: shoulder))
        p.addQuadCurve(to: CGPoint(x: r.minX + neck, y: top), control: CGPoint(x: r.minX + neck * 0.2, y: top + r.height * 0.08))
        p.closeSubpath()
        return p
    }
}

/// צנצנת צדקה שמתמלאת
struct JarView: View {
    var fill: Double

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .bottom) {
                JarShape().fill(Color.white.opacity(0.07))
                Rectangle()
                    .fill(LinearGradient(colors: [Palette.mint, Palette.mint.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                    .frame(height: h * 0.86 * fill)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .clipShape(JarShape())
                JarShape().stroke(Palette.lilac, lineWidth: max(2, w * 0.025))
                Capsule().fill(Palette.lilac)
                    .frame(width: w * 0.76, height: h * 0.085)
                    .frame(maxHeight: .infinity, alignment: .top)
                // חריץ המטבעות
                Capsule().fill(Palette.night)
                    .frame(width: w * 0.34, height: h * 0.022)
                    .padding(.top, h * 0.031)
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .aspectRatio(0.8, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
    }
}
