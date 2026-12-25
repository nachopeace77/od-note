import SwiftUI

/// Coloca los botones en filas y salta de línea cuando no caben (como en la web).
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width {
                x = 0
                y += rowH + spacing
                rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
            maxX = max(maxX, x - spacing)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX, x + s.width > bounds.maxX {
                x = bounds.minX
                y += rowH + spacing
                rowH = 0
            }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

/// Fondo de vidrio oscuro con borde fino, como `.glass` en la web.
struct Glass: ViewModifier {
    var radius: CGFloat = 14
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial.opacity(0.6), in: RoundedRectangle(cornerRadius: radius))
            .background(Theme.glass, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Theme.line))
    }
}

extension View {
    func glass(_ radius: CGFloat = 14) -> some View { modifier(Glass(radius: radius)) }
}

/// Botón redondeado con punto de color (servicio o prioridad).
struct Chip: View {
    let title: String
    var color: Color?
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let color {
                    Circle().fill(color).frame(width: 9, height: 9)
                }
                Text(title).font(Theme.font(15))
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .foregroundStyle(selected ? Color(hex: 0x111111) : Theme.ink)
            .background(selected ? Theme.ink : .clear, in: Capsule())
            .background(Theme.glass, in: Capsule())
            .overlay(Capsule().strokeBorder(selected ? Theme.ink : Theme.line))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Fila de chips de servicio. Tocar el elegido lo quita.
struct WorkPicker: View {
    @Binding var selection: Work?
    var body: some View {
        FlowLayout {
            ForEach(Work.allCases) { w in
                Chip(title: w.name, color: w.color, selected: selection == w) {
                    selection = selection == w ? nil : w
                }
            }
        }
    }
}

struct PrioPicker: View {
    @Binding var selection: Prio?
    var body: some View {
        FlowLayout {
            ForEach(Prio.allCases) { p in
                Chip(title: p.name, color: p.color, selected: selection == p) {
                    selection = selection == p ? nil : p
                }
            }
        }
    }
}

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(Theme.font(14, .semibold))
            .opacity(0.85)
            .shadow(color: .black.opacity(0.5), radius: 3)
    }
}

/// Foto de fondo + capa negra según "oscurecer".
struct BackgroundView: View {
    let image: UIImage?
    let dim: Double
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Theme.base
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    Theme.fallbackGradient
                }
                Color.black.opacity(dim)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
