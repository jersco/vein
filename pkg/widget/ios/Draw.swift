import AppIntents
import SwiftUI
import WidgetKit

/// Reads the tree `widget.View` packs and shows it with SwiftUI.
struct BloodTree {
    struct Ink { var light: Color, dark: Color }
    struct Font { var size: CGFloat, weight: SwiftUI.Font.Weight, design: SwiftUI.Font.Design, ink: Ink, lines: Int }
    struct Stack { var gap: CGFloat, align: Int, fill: Bool, pad: CGFloat, bg: Ink?, radius: CGFloat }
    indirect enum Node {
        case column(Stack, [Node]), row(Stack, [Node]), layers(Stack, [Node])
        case text(String, Font), clock(Date, Font), symbol(String, CGFloat, Ink), image(String, CGFloat)
        case ring(Double, CGFloat, Ink, [Node]), bar(Double, CGFloat, Ink), chart([Double], Ink)
        case barBetween(Date, Date, CGFloat, Ink)
        case button(String, [Node]), link(URL?, [Node]), spacer, line
        /// All a control shows. `on` is nil for a button.
        case control(String, String, String, Bool?)
    }

    var nodes: [Node] = [], background: (Ink, Ink)?, opens: URL?, refresh: Double?

    private let bytes: Data
    private var at = 0
    init(_ data: Data) { bytes = data; nodes = read() }

    private mutating func byte() -> UInt8 {
        guard at < bytes.count else { return 0 }
        defer { at += 1 }
        return bytes[bytes.startIndex + at]
    }
    private mutating func word(_ size: Int) -> UInt64 { (0..<size).reduce(0) { $0 | UInt64(byte()) << (UInt64($1) * 8) } }
    private mutating func num() -> Double { Double(bitPattern: word(8)) }
    private mutating func int() -> Int { Int(Int64(bitPattern: word(8))) }
    private mutating func words() -> String {
        let n = min(max(0, int()), bytes.count - at)
        defer { at += n }
        return String(decoding: bytes[bytes.startIndex + at ..< bytes.startIndex + at + n], as: UTF8.self)
    }
    private mutating func ink() -> Ink? {
        let tag = byte(), a = word(4), b = word(4)
        func color(_ x: UInt64) -> Color { Color(red: Double(x >> 16 & 255) / 255, green: Double(x >> 8 & 255) / 255, blue: Double(x & 255) / 255) }
        switch tag {
        case 0: return Ink(light: .primary, dark: .primary)
        case 1: return Ink(light: .secondary, dark: .secondary)
        case 2: return Ink(light: .accentColor, dark: .accentColor)
        case 3: return nil
        default: return Ink(light: color(a), dark: color(b))
        }
    }
    private mutating func solid() -> Ink { ink() ?? Ink(light: .clear, dark: .clear) }
    private mutating func stack() -> Stack { Stack(gap: num(), align: Int(byte()), fill: byte() != 0, pad: num(), bg: ink(), radius: num()) }
    private mutating func font() -> Font {
        Font(size: num(), weight: [.regular, .medium, .semibold, .bold, .heavy][min(Int(byte()), 4)], design: [.default, .rounded, .serif, .monospaced][min(Int(byte()), 3)], ink: solid(), lines: int())
    }

    private mutating func read() -> [Node] {
        var all: [Node] = []
        while at < bytes.count {
            switch byte() {
            case 0: return all
            case 1: all.append(.column(stack(), read()))
            case 2: all.append(.row(stack(), read()))
            case 3: all.append(.layers(stack(), read()))
            case 4: all.append(.text(words(), font()))
            case 5: all.append(.symbol(words(), num(), solid()))
            case 6: all.append(.ring(num(), num(), solid(), read()))
            case 7: all.append(.bar(num(), num(), solid()))
            case 8: all.append(.clock(Date(timeIntervalSince1970: num()), font()))
            case 9:
                let n = min(max(0, int()), bytes.count)
                all.append(.chart((0..<n).map { _ in num() }, solid()))
            case 10: all.append(.button(words(), read()))
            case 11: all.append(.link(URL(string: words()), read()))
            case 12: all.append(.spacer)
            case 13: all.append(.line)
            case 14: background = (solid(), solid())
            case 15: opens = URL(string: words())
            case 16: refresh = num()
            case 17: all.append(.image(words(), num()))
            case 18:
                let action = words(), symbol = words(), shown = words(), on = byte()
                all.append(.control(action, symbol, shown, on == 0 ? nil : on == 2))
            case 19: all.append(.barBetween(Date(timeIntervalSince1970: num()), Date(timeIntervalSince1970: num()), num(), solid()))
            default: return all // Packed by a newer version.
            }
        }
        return all
    }
}

struct BloodNodes: View {
    let nodes: [BloodTree.Node], kind: String
    var body: some View { ForEach(nodes.indices, id: \.self) { BloodNode(node: nodes[$0], kind: kind) } }
}

private struct BloodNode: View {
    let node: BloodTree.Node, kind: String
    @Environment(\.colorScheme) private var scheme

    private func of(_ ink: BloodTree.Ink) -> Color { scheme == .dark ? ink.dark : ink.light }
    private func font(_ f: BloodTree.Font) -> Font { .system(size: f.size, weight: f.weight, design: f.design) }

    var body: some View {
        switch node {
        case .column(let s, let inside):
            dress(s, Alignment(horizontal: across(s.align), vertical: .center)) { VStack(alignment: across(s.align), spacing: s.gap) { BloodNodes(nodes: inside, kind: kind) } }
        case .row(let s, let inside):
            dress(s, .center) { HStack(alignment: [.top, .center, .bottom][s.align], spacing: s.gap) { BloodNodes(nodes: inside, kind: kind) } }
        case .layers(let s, let inside):
            dress(s, .center) { ZStack(alignment: [.topLeading, .center, .bottomTrailing][s.align]) { BloodNodes(nodes: inside, kind: kind) } }
        case .text(let words, let f):
            Text(words).font(font(f)).foregroundStyle(of(f.ink)).lineLimit(f.lines > 0 ? f.lines : nil).minimumScaleFactor(0.6)
        case .clock(let moment, let f):
            Text(moment, style: .timer).font(font(f).monospacedDigit()).foregroundStyle(of(f.ink)).lineLimit(1).minimumScaleFactor(0.6)
                // A clock asks for all the width there is. This fits 59:59, and hours a little smaller.
                .multilineTextAlignment(.trailing).frame(maxWidth: f.size * 3.1, alignment: .trailing)
        case .symbol(let name, let size, let ink):
            Image(systemName: name).font(.system(size: size, weight: .semibold)).foregroundStyle(of(ink))
        case .image(let name, let radius):
            if let url = BloodShared.picture(name), let picture = UIImage(contentsOfFile: url.path) {
                Image(uiImage: picture).resizable().aspectRatio(contentMode: .fill).clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            }
        case .ring(let value, let width, let ink, let inside):
            ZStack {
                Circle().stroke(of(ink).opacity(0.2), lineWidth: width)
                Circle().trim(from: 0, to: min(max(value, 0), 1)).stroke(of(ink), style: StrokeStyle(lineWidth: width, lineCap: .round)).rotationEffect(.degrees(-90)).widgetAccentable()
                BloodNodes(nodes: inside, kind: kind)
            }
            .padding(width / 2)
        case .bar(let value, let height, let ink):
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(of(ink).opacity(0.2))
                    Capsule().fill(of(ink)).frame(width: max(height, box.size.width * min(max(value, 0), 1))).widgetAccentable()
                }
            }
            .frame(height: height)
        case .barBetween(let from, let to, let height, let ink):
            // The system fills it by itself. Its own bar is 4 points high.
            ProgressView(timerInterval: from...max(to, from.addingTimeInterval(1)), countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                .progressViewStyle(.linear).tint(of(ink)).scaleEffect(x: 1, y: height / 4).frame(height: height).widgetAccentable()
        case .chart(let values, let ink):
            let top = max(values.max() ?? 1, 0.001)
            GeometryReader { box in
                HStack(alignment: .bottom, spacing: 5) {
                    ForEach(values.indices, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 3, style: .continuous).fill(of(ink).opacity(i == values.count - 1 ? 1 : 0.35)).frame(height: max(3, box.size.height * values[i] / top))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
        case .button(let action, let inside):
            Button(intent: BloodTap(kind: kind, action: action)) { BloodNodes(nodes: inside, kind: kind) }.buttonStyle(.plain)
        case .link(let url, let inside):
            if let url { Link(destination: url) { BloodNodes(nodes: inside, kind: kind) } } else { BloodNodes(nodes: inside, kind: kind) }
        case .spacer: Spacer(minLength: 0)
        case .line: Divider()
        // Only in the size WidgetKit never asks a widget for.
        case .control: EmptyView()
        }
    }

    private func across(_ align: Int) -> HorizontalAlignment { [.leading, .center, .trailing][min(align, 2)] }

    /// The room, inset and card around a stack.
    private func dress(_ s: BloodTree.Stack, _ align: Alignment, @ViewBuilder _ inside: () -> some View) -> some View {
        inside().padding(s.pad).frame(maxWidth: s.fill ? .infinity : nil, alignment: align)
            .background { if let bg = s.bg { RoundedRectangle(cornerRadius: s.radius, style: .continuous).fill(of(bg)) } }
    }
}

struct BloodBackground: View {
    let inks: (BloodTree.Ink, BloodTree.Ink)?
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if let (top, bottom) = inks {
            LinearGradient(colors: scheme == .dark ? [top.dark, bottom.dark] : [top.light, bottom.light], startPoint: .top, endPoint: .bottom)
        } else { Rectangle().fill(.background) }
    }
}
