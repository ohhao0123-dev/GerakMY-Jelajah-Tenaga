import SwiftUI

struct PowerUpLandmarkView: View {
    let progress: Double

    private var stage: Int { min(5, Int(ceil(progress * 5))) }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let baseY = proxy.size.height * 0.82
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [Color(red: 0.08, green: 0.13, blue: 0.12), Color(red: 0.15, green: 0.22, blue: 0.18)], startPoint: .top, endPoint: .bottom)

                if stage >= 1 {
                    Rectangle()
                        .fill(GerakTheme.forest)
                        .frame(height: proxy.size.height * 0.18)
                        .transition(.move(edge: .bottom))
                }

                if stage >= 2 {
                    HStack(alignment: .bottom, spacing: width * 0.03) {
                        WingBuilding()
                        ClockTower(lit: stage >= 5)
                        WingBuilding()
                    }
                    .frame(width: width * 0.82, height: proxy.size.height * 0.55)
                    .offset(y: -proxy.size.height * 0.12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if stage >= 3 {
                    ForEach(0..<7, id: \.self) { index in
                        Circle()
                            .fill(GerakTheme.gold.opacity(0.35))
                            .frame(width: CGFloat(5 + index % 3), height: CGFloat(5 + index % 3))
                            .position(x: width * CGFloat(0.12 + Double(index) * 0.12), y: baseY - CGFloat(index % 2) * 12)
                    }
                    .transition(.opacity)
                }

                if stage >= 4 {
                    Capsule()
                        .fill(GerakTheme.gold)
                        .frame(width: 4, height: proxy.size.height * 0.42)
                        .offset(x: -width * 0.39, y: -proxy.size.height * 0.27)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(GerakTheme.hibiscus)
                        .frame(width: width * 0.14, height: proxy.size.height * 0.065)
                        .offset(x: -width * 0.32, y: -proxy.size.height * 0.45)
                        .transition(.move(edge: .leading))
                }

                if stage >= 5 {
                    RadiatingEnergyView()
                        .foregroundStyle(GerakTheme.gold)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.55, dampingFraction: 0.76), value: stage)
        }
    }
}

private struct WingBuilding: View {
    var body: some View {
        VStack(spacing: 3) {
            Rectangle().fill(GerakTheme.gold).frame(height: 7)
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { _ in
                    Capsule().fill(GerakTheme.ink).frame(width: 5, height: 17)
                }
            }
            Rectangle().fill(Color(red: 0.72, green: 0.44, blue: 0.27))
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ClockTower: View {
    let lit: Bool

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "moon.stars.fill")
                .font(.caption)
                .foregroundStyle(GerakTheme.gold)
            Triangle()
                .fill(Color(red: 0.65, green: 0.36, blue: 0.22))
                .frame(width: 40, height: 26)
            Circle()
                .fill(lit ? GerakTheme.gold : GerakTheme.paper)
                .overlay(Circle().stroke(GerakTheme.ink, lineWidth: 2))
                .frame(width: 28, height: 28)
            Rectangle()
                .fill(Color(red: 0.74, green: 0.45, blue: 0.27))
                .overlay(Rectangle().fill(GerakTheme.gold.opacity(lit ? 0.36 : 0)))
        }
        .frame(width: 58)
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct RadiatingEnergyView: View {
    var body: some View {
        ZStack {
            ForEach(0..<12, id: \.self) { index in
                Capsule()
                    .fill(GerakTheme.gold)
                    .frame(width: 4, height: 26)
                    .offset(y: -74)
                    .rotationEffect(.degrees(Double(index) * 30))
            }
        }
    }
}
