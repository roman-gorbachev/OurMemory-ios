import MapKit
import SwiftUI

struct MemoryRouteScreen: View {
    private static let stopZoom: Float = 18.5
    private static let mapHeightRatio: CGFloat = 0.48

    let routes: [QuestRoute]
    let selectedRouteIndex: Int
    let selectedStopIndex: Int
    let stopScores: [String: Int]
    let qrMismatch: Bool
    let useBelarusian: Bool
    let onSelectRoute: (Int) -> Void
    let onSelectStop: (Int) -> Void
    let onScanQr: () -> Void
    let onRemoteComplete: () -> Void
    let onOpenVeteran: (String) -> Void

    var body: some View {
        let route = routes.indices.contains(selectedRouteIndex) ? routes[selectedRouteIndex] : nil
        let stop = route.flatMap { current in
            return current.stops.indices.contains(selectedStopIndex) ? current.stops[selectedStopIndex] : nil
        }
        return GeometryReader { proxy in
            VStack(spacing: 0) {
                if routes.count > 1 {
                    Picker("game_route_title", selection: Binding(
                        get: { return selectedRouteIndex },
                        set: { onSelectRoute($0) }
                    )) {
                        ForEach(Array(routes.enumerated()), id: \.offset) { index, item in
                            Text(verbatim: useBelarusian ? item.titleBe : item.titleRu).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, Spacing.m)
                    .padding(.vertical, Spacing.s)
                }
                if let route {
                    YandexMapView(
                        content: MapContent(routeStops: route.stops.enumerated().map { index, item in
                            return MapRouteStop(
                                index: index,
                                number: index + 1,
                                latitude: item.latitude,
                                longitude: item.longitude
                            )
                        }),
                        camera: camera(for: stop),
                        onStopTap: onSelectStop
                    )
                    .frame(height: proxy.size.height * Self.mapHeightRatio)
                }
                if let route, let stop {
                    ScrollView {
                        stopCard(stop: stop, totalStops: route.stops.count)
                            .padding(Spacing.m)
                    }
                }
            }
        }
        .navigationTitle("game_route_title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func camera(for stop: QuestStop?) -> MapCamera? {
        guard let stop else {
            return nil
        }
        return MapCamera(latitude: stop.latitude, longitude: stop.longitude, zoom: Self.stopZoom, isAnimated: true)
    }

    private func stopCard(stop: QuestStop, totalStops: Int) -> some View {
        let earned = stopScores[stop.id] ?? 0
        let stopName = useBelarusian ? stop.nameBe : stop.nameRu
        return VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text(verbatim: L10n.format("game_route_stop_counter", selectedStopIndex + 1, totalStops))
                    .appStyle(.caption, weight: .bold)
                    .foregroundStyle(Palette.primary)
                Spacer()
                if earned > 0 {
                    Text(verbatim: L10n.format("game_route_stop_earned", earned))
                        .appStyle(.caption, weight: .bold)
                        .foregroundStyle(.green)
                }
            }
            Text(verbatim: stopName)
                .appStyle(.title3, weight: .bold)
            if !stop.years.isEmpty {
                Text(verbatim: stop.years)
                    .appStyle(.subheadline)
                    .foregroundStyle(Palette.onSurfaceVariant)
            }
            if qrMismatch {
                Text("game_route_qr_mismatch")
                    .appStyle(.caption)
                    .foregroundStyle(.red)
            }
            HStack(spacing: Spacing.s) {
                Button("game_route_scan_qr", action: onScanQr)
                    .buttonStyle(.borderedProminent)
                    .disabled(earned >= QuestCheckMode.qrPoints)
                    .frame(maxWidth: .infinity)
                Button("game_route_remote", action: onRemoteComplete)
                    .buttonStyle(.bordered)
                    .disabled(earned > 0)
                    .frame(maxWidth: .infinity)
            }
            HStack {
                Button("game_route_directions") {
                    openDirections(for: stop, name: stopName)
                }
                Spacer()
                Button("game_route_open_veteran") {
                    onOpenVeteran(stop.veteranId)
                }
            }
            .padding(.top, Spacing.xs)
        }
        .padding(Spacing.m)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func openDirections(for stop: QuestStop, name: String) {
        let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: stop.latitude, longitude: stop.longitude))
        let item = MKMapItem(placemark: placemark)
        item.name = name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}
