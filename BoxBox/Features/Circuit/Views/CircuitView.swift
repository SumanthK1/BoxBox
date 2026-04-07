import SwiftUI
import UIKit

struct CircuitView: View {
    @StateObject private var viewModel: CircuitViewModel
    @State private var circuitPageHeight: CGFloat = 0

    init(service: CircuitServicing) {
        _viewModel = StateObject(wrappedValue: CircuitViewModel(service: service))
    }

    init(viewModel: CircuitViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BoxBoxTheme.Spacing.section) {
                content
            }
            .padding(BoxBoxTheme.Spacing.screen)
        }
        .navigationTitle("Circuit")
        .boxBoxScreen()
        .task {
            if case .idle = viewModel.state {
                await viewModel.load()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            LoadingStateView(title: "Loading circuit guide...")
        case .empty(let message):
            EmptyStateView(title: "No circuit data", message: message)
        case .failed(let message):
            ErrorStateView(title: "Unable to load Circuit", message: message, actionTitle: "Retry") {
                Task { await viewModel.load() }
            }
        case .loaded(let data):
            browseSection(circuits: data.circuits)
            if let selectedCircuit = viewModel.selectedCircuit {
                cornerListSection(for: selectedCircuit)
            }
        }
    }

    private func browseSection(circuits: [CircuitScreenData]) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(
                "Browse Tracks",
                subtitle: "Opens on the current or upcoming Grand Prix, then lets you swipe through the full circuit library"
            )

            TabView(
                selection: Binding(
                    get: {
                        if viewModel.selectedCircuitID.isEmpty {
                            return circuits.first?.circuit.id ?? ""
                        }

                        return viewModel.selectedCircuitID
                    },
                    set: { viewModel.selectCircuit(id: $0) }
                )
            ) {
                ForEach(circuits, id: \.circuit.id) { circuitData in
                    circuitPage(for: circuitData)
                        .tag(circuitData.circuit.id)
                        .padding(.horizontal, 2)
                        .background(
                            GeometryReader { geometry in
                                Color.clear.preference(
                                    key: CircuitPageHeightPreferenceKey.self,
                                    value: [circuitData.circuit.id: geometry.size.height]
                                )
                            }
                        )
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: max(circuitPageHeight, 460))
            .onPreferenceChange(CircuitPageHeightPreferenceKey.self) { heights in
                let selectedID = viewModel.selectedCircuitID.isEmpty ? circuits.first?.circuit.id : viewModel.selectedCircuitID
                if let selectedID, let height = heights[selectedID] {
                    circuitPageHeight = height
                } else if let fallbackHeight = heights.values.max() {
                    circuitPageHeight = fallbackHeight
                }
            }

            pageStatusRow
        }
    }

    private func circuitPage(for data: CircuitScreenData) -> some View {
        let circuit = data.circuit

        return BoxBoxCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 12) {
                    SectionHeader(
                        circuit.name,
                        eyebrow: "Track Guide",
                        subtitle: circuit.location
                    )

                    Spacer(minLength: 0)

                    if circuit.id == viewModel.selectedCircuit?.circuit.id, viewModel.isShowingDefaultCircuit {
                        detailChip(title: "Current Weekend", tint: BoxBoxTheme.Colors.success)
                    }
                }

                HStack(spacing: 12) {
                    circuitStat(title: "Lap Length", value: circuit.lapLengthText)
                    circuitStat(title: "Race Laps", value: "\(circuit.raceLaps)")
                }

                HStack(spacing: 12) {
                    circuitStat(title: "Distance", value: circuit.raceDistanceText)
                    circuitStat(title: "DRS Zones", value: "\(circuit.drsZones)")
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    BoxBoxTheme.Colors.surfaceRaised.opacity(0.95),
                                    BoxBoxTheme.Colors.background.opacity(0.92)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    CircuitTrackArtworkView(circuit: circuit)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 18)
                }
                .frame(height: 290)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(BoxBoxTheme.Colors.border, lineWidth: 1)
                )
            }
        }
        .background(
            LinearGradient(
                colors: [
                    BoxBoxTheme.Colors.surface,
                    BoxBoxTheme.Colors.surfaceRaised.opacity(0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: BoxBoxTheme.Radius.card, style: .continuous)
        )
    }

    private var pageStatusRow: some View {
        HStack(spacing: 10) {
            Text("Track \(viewModel.selectedIndex + 1) of \(max(viewModel.totalCircuitCount, 1))")
                .font(BoxBoxTheme.Typography.captionStrong)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)

            Spacer()

            if viewModel.isShowingDefaultCircuit {
                detailChip(title: "Showing current / upcoming circuit", tint: BoxBoxTheme.Colors.secondaryAccent)
            }
        }
    }

    @ViewBuilder
    private func cornerListSection(for data: CircuitScreenData) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(
                "Corner Guide",
                subtitle: "\(data.circuit.name) corner-by-corner notes, ordered from Turn 1 onward"
            )

            if data.corners.isEmpty {
                BoxBoxCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Corner guide coming soon")
                            .font(BoxBoxTheme.Typography.sectionTitle)
                            .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                        Text("This circuit is available for browsing now, and detailed turn-by-turn notes will be added as the guide catalog expands.")
                            .font(BoxBoxTheme.Typography.subheadline)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }
                }
            } else {
                ForEach(data.corners.sorted(by: { $0.number < $1.number })) { corner in
                    cornerRow(for: corner)
                }
            }
        }
    }

    private func cornerRow(for corner: CircuitCorner) -> some View {
        BoxBoxCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(BoxBoxTheme.Colors.secondaryAccent.opacity(0.18))
                            .frame(width: 40, height: 40)

                        Text("\(corner.number)")
                            .font(BoxBoxTheme.Typography.cardTitle)
                            .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(corner.name)
                            .font(BoxBoxTheme.Typography.sectionTitle)
                            .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                        Text("Turn \(corner.number)")
                            .font(BoxBoxTheme.Typography.captionStrong)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }

                    Spacer(minLength: 0)

                    detailChip(title: corner.typeDisplayName, tint: BoxBoxTheme.Colors.accent)
                }

                Text(corner.description)
                    .font(BoxBoxTheme.Typography.subheadline)
                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    detailChip(title: "Overtaking: \(corner.overtakeLabel)", tint: BoxBoxTheme.Colors.secondaryAccent)
                    detailChip(title: "Type: \(corner.typeDisplayName)", tint: BoxBoxTheme.Colors.warning)
                }
            }
        }
    }

    private func detailChip(title: String, tint: Color) -> some View {
        Text(title)
            .font(BoxBoxTheme.Typography.captionStrong)
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(tint.opacity(0.12), in: Capsule(style: .continuous))
    }

    private func circuitStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(BoxBoxTheme.Typography.caption)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Text(value)
                .font(BoxBoxTheme.Typography.cardTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(BoxBoxTheme.Colors.surfaceRaised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct CircuitTrackArtworkView: View {
    let circuit: CircuitInfo

    var body: some View {
        Image(uiImage: CircuitTrackArtworkFactory.image(for: circuit))
            .resizable()
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }
}

private struct CircuitPageHeightPreferenceKey: PreferenceKey {
    static var defaultValue: [String: CGFloat] = [:]

    static func reduce(value: inout [String: CGFloat], nextValue: () -> [String: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

private enum CircuitTrackArtworkFactory {
    private static let cache = NSCache<NSString, UIImage>()
    private static let canvasSize = CGSize(width: 1400, height: 820)

    static func image(for circuit: CircuitInfo) -> UIImage {
        let cacheKey = NSString(string: circuit.id.lowercased())
        if let cachedImage = cache.object(forKey: cacheKey) {
            return cachedImage
        }

        if let assetImage = loadBundledTrackImage(for: circuit) {
            cache.setObject(assetImage, forKey: cacheKey)
            return assetImage
        }

        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 2

        let image = UIGraphicsImageRenderer(size: canvasSize, format: format).image { context in
            let cgContext = context.cgContext
            let trackPath = makeTrackPath(for: circuit.id)

            cgContext.setAllowsAntialiasing(true)
            cgContext.setShouldAntialias(true)

            UIColor.white.withAlphaComponent(0.08).setStroke()
            trackPath.lineWidth = 122
            trackPath.lineCapStyle = .round
            trackPath.lineJoinStyle = .round
            trackPath.stroke()

            UIColor(red: 0.94, green: 0.96, blue: 1.0, alpha: 0.98).setStroke()
            trackPath.lineWidth = 74
            trackPath.stroke()

            UIColor(red: 0.70, green: 0.85, blue: 1.0, alpha: 0.32).setStroke()
            trackPath.lineWidth = 18
            trackPath.stroke()

            drawStartFinishMarker(on: cgContext, using: normalizedTrackPoints(for: circuit.id))
        }

        cache.setObject(image, forKey: cacheKey)
        return image
    }

    private static func loadBundledTrackImage(for circuit: CircuitInfo) -> UIImage? {
        for assetName in preferredAssetNames(for: circuit) {
            if let image = UIImage(named: assetName) {
                return image
            }
        }

        return nil
    }

    private static func preferredAssetNames(for circuit: CircuitInfo) -> [String] {
        var candidates: [String] = []
        let normalizedID = circuit.id.lowercased()

        let aliases: [String: [String]] = [
            "miami": ["track-miami"],
            "las-vegas": ["track-las-vegas"],
            "interlagos": ["track-interlagos"],
            "sao-paulo": ["track-interlagos"],
            "yas-marina": ["track-yas-marina"],
            "abu-dhabi": ["track-yas-marina"],
            "singapore": ["track-singapore"],
            "marina-bay": ["track-singapore"],
            "austin": ["track-austin"],
            "cota": ["track-austin"],
            "circuit-of-the-americas": ["track-austin"],
            "baku": ["track-baku"],
            "monza": ["track-monza"],
            "madring": ["track-madring"],
            "madrid": ["track-madring"],
            "zandvoort": ["track-zandvoort"],
            "hungaroring": ["track-hungaroring"],
            "spa": ["track-spa"],
            "spa-francorchamps": ["track-spa"],
            "spielberg": ["track-spielberg"],
            "red-bull-ring": ["track-spielberg"],
            "mexico-city": ["track-mexico-city"],
            "autodromo-hermanos-rodriguez": ["track-mexico-city"],
            "catalunya": ["track-catalunya"],
            "barcelona": ["track-catalunya"],
            "montreal": ["track-montreal"],
            "gilles-villeneuve": ["track-montreal"],
            "monte-carlo": ["track-monte-carlo"],
            "monaco": ["track-monte-carlo"],
            "silverstone": ["track-silverstone"],
            "lusail": ["track-lusail"],
            "qatar": ["track-lusail"]
        ]

        candidates.append("track-\(normalizedID)")
        candidates.append(contentsOf: aliases[normalizedID] ?? [])

        let trackMapName = circuit.trackMapAssetName
            .split(separator: "/")
            .last
            .map(String.init)?
            .replacingOccurrences(of: ".svg", with: "")
            .replacingOccurrences(of: ".png", with: "")
            .lowercased()

        if let trackMapName, !trackMapName.isEmpty {
            candidates.append("track-\(trackMapName)")
            candidates.append(contentsOf: aliases[trackMapName] ?? [])
        }

        var uniqueCandidates: [String] = []
        for candidate in candidates where !uniqueCandidates.contains(candidate) {
            uniqueCandidates.append(candidate)
        }

        return uniqueCandidates
    }

    private static func makeTrackPath(for circuitID: String) -> UIBezierPath {
        let points = normalizedTrackPoints(for: circuitID).map { point in
            CGPoint(x: canvasSize.width * point.x, y: canvasSize.height * point.y)
        }

        let path = UIBezierPath()
        if let first = points.first {
            path.move(to: first)

            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        }

        return path
    }

    private static func drawStartFinishMarker(on context: CGContext, using points: [CGPoint]) {
        guard points.count >= 2 else { return }

        let start = CGPoint(x: canvasSize.width * points[0].x, y: canvasSize.height * points[0].y)
        let next = CGPoint(x: canvasSize.width * points[1].x, y: canvasSize.height * points[1].y)
        let vector = CGPoint(x: next.x - start.x, y: next.y - start.y)
        let length = max(sqrt((vector.x * vector.x) + (vector.y * vector.y)), 1)
        let perpendicular = CGPoint(x: -vector.y / length, y: vector.x / length)
        let markerHalfLength: CGFloat = 34
        let markerCenter = CGPoint(x: start.x + (vector.x * 0.14), y: start.y + (vector.y * 0.14))
        let markerStart = CGPoint(
            x: markerCenter.x - (perpendicular.x * markerHalfLength),
            y: markerCenter.y - (perpendicular.y * markerHalfLength)
        )
        let markerEnd = CGPoint(
            x: markerCenter.x + (perpendicular.x * markerHalfLength),
            y: markerCenter.y + (perpendicular.y * markerHalfLength)
        )

        context.setStrokeColor(UIColor(red: 1.0, green: 0.36, blue: 0.30, alpha: 0.95).cgColor)
        context.setLineWidth(10)
        context.setLineCap(.round)
        context.move(to: markerStart)
        context.addLine(to: markerEnd)
        context.strokePath()
    }

    private static func normalizedTrackPoints(for circuitID: String) -> [CGPoint] {
        switch circuitID.lowercased() {
        case "suzuka":
            return [
                CGPoint(x: 0.69, y: 0.16), CGPoint(x: 0.78, y: 0.24), CGPoint(x: 0.79, y: 0.35),
                CGPoint(x: 0.71, y: 0.43), CGPoint(x: 0.63, y: 0.47), CGPoint(x: 0.57, y: 0.50),
                CGPoint(x: 0.52, y: 0.56), CGPoint(x: 0.49, y: 0.64), CGPoint(x: 0.46, y: 0.74),
                CGPoint(x: 0.38, y: 0.81), CGPoint(x: 0.26, y: 0.76), CGPoint(x: 0.20, y: 0.62),
                CGPoint(x: 0.23, y: 0.49), CGPoint(x: 0.31, y: 0.39), CGPoint(x: 0.41, y: 0.31),
                CGPoint(x: 0.54, y: 0.26), CGPoint(x: 0.66, y: 0.28), CGPoint(x: 0.76, y: 0.39),
                CGPoint(x: 0.80, y: 0.54), CGPoint(x: 0.73, y: 0.68), CGPoint(x: 0.64, y: 0.79),
                CGPoint(x: 0.55, y: 0.73), CGPoint(x: 0.60, y: 0.57), CGPoint(x: 0.69, y: 0.16)
            ]
        case "shanghai":
            return [
                CGPoint(x: 0.70, y: 0.16), CGPoint(x: 0.81, y: 0.24), CGPoint(x: 0.83, y: 0.37),
                CGPoint(x: 0.77, y: 0.48), CGPoint(x: 0.65, y: 0.54), CGPoint(x: 0.51, y: 0.57),
                CGPoint(x: 0.38, y: 0.59), CGPoint(x: 0.27, y: 0.64), CGPoint(x: 0.23, y: 0.72),
                CGPoint(x: 0.29, y: 0.81), CGPoint(x: 0.45, y: 0.84), CGPoint(x: 0.63, y: 0.81),
                CGPoint(x: 0.78, y: 0.74), CGPoint(x: 0.85, y: 0.61), CGPoint(x: 0.82, y: 0.46),
                CGPoint(x: 0.74, y: 0.33), CGPoint(x: 0.70, y: 0.16)
            ]
        case "miami":
            return [
                CGPoint(x: 0.77, y: 0.84), CGPoint(x: 0.80, y: 0.74), CGPoint(x: 0.78, y: 0.63),
                CGPoint(x: 0.72, y: 0.53), CGPoint(x: 0.63, y: 0.46), CGPoint(x: 0.52, y: 0.41),
                CGPoint(x: 0.40, y: 0.37), CGPoint(x: 0.29, y: 0.34), CGPoint(x: 0.19, y: 0.30),
                CGPoint(x: 0.14, y: 0.24), CGPoint(x: 0.20, y: 0.17), CGPoint(x: 0.33, y: 0.18),
                CGPoint(x: 0.47, y: 0.22), CGPoint(x: 0.60, y: 0.27), CGPoint(x: 0.71, y: 0.33),
                CGPoint(x: 0.79, y: 0.42), CGPoint(x: 0.81, y: 0.54), CGPoint(x: 0.75, y: 0.65),
                CGPoint(x: 0.66, y: 0.74), CGPoint(x: 0.59, y: 0.82), CGPoint(x: 0.66, y: 0.89),
                CGPoint(x: 0.77, y: 0.84)
            ]
        default:
            return [
                CGPoint(x: 0.18, y: 0.69), CGPoint(x: 0.28, y: 0.26), CGPoint(x: 0.72, y: 0.22),
                CGPoint(x: 0.80, y: 0.46), CGPoint(x: 0.60, y: 0.61), CGPoint(x: 0.34, y: 0.80),
                CGPoint(x: 0.18, y: 0.69)
            ]
        }
    }
}

private struct CircuitView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                CircuitView(viewModel: CircuitViewModel(previewState: .loaded(previewData)))
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loaded")

            NavigationStack {
                CircuitView(viewModel: CircuitViewModel(previewState: .loading))
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loading")

            NavigationStack {
                CircuitView(viewModel: CircuitViewModel(previewState: .empty("No corner metadata is available for this circuit yet.")))
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Empty")

            NavigationStack {
                CircuitView(viewModel: CircuitViewModel(previewState: .failed("The mock circuit guide failed to load.")))
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Error")
        }
    }

    private static let previewData = try! BundleJSONLoader().load(CircuitScreenData.self, resource: "circuit_suzuka")
}
