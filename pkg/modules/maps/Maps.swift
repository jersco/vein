import MapKit

final class MapsPlugin: Plugin, MapsViews {
    func map() -> any MapsMapView { MapView() }
}

private final class Pin: MKPointAnnotation {
    var index = 0, symbol = ""
}

private final class MapView: NativeView, MapsMapView, MKMapViewDelegate {
    private let map = MKMapView()
    private var asked: [Double] = [], pins: [String] = [], moves = true, byHand = false
    override init(frame: CGRect) {
        super.init(frame: frame)
        map.delegate = self
        map.showsCompass = false
        addSubview(map)
        map.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(held)))
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); map.frame = bounds }

    func update(area: MapsRegion, style: MapsStyle, me: Bool, moves: Bool, pins next: [MapsPin]) {
        let place = [area.lat, area.lon, area.meters]
        switch style {
        case .satellite: map.preferredConfiguration = MKImageryMapConfiguration()
        case .hybrid: map.preferredConfiguration = MKHybridMapConfiguration()
        case .standard: map.preferredConfiguration = MKStandardMapConfiguration()
        }
        map.showsUserLocation = me
        self.moves = moves
        map.isUserInteractionEnabled = moves
        let names = next.map { "\($0.lat),\($0.lon),\($0.title),\($0.symbol)" }
        if names != pins {
            pins = names
            map.removeAnnotations(map.annotations.filter { $0 is Pin })
            map.addAnnotations(next.enumerated().map { i, p in
                let pin = Pin()
                pin.index = i; pin.symbol = p.symbol; pin.title = p.title
                pin.coordinate = CLLocationCoordinate2D(latitude: p.lat, longitude: p.lon)
                return pin
            })
        }
        let center = CLLocationCoordinate2D(latitude: place[0], longitude: place[1])
        // The app may answer a move with the place it was just told.
        if place != asked, CLLocationCoordinate2DIsValid(center) {
            let first = asked.isEmpty
            asked = place
            map.setRegion(MKCoordinateRegion(center: center, latitudinalMeters: place[2], longitudinalMeters: place[2]), animated: !first)
        }
    }

    func mapView(_ map: MKMapView, viewFor note: MKAnnotation) -> MKAnnotationView? {
        guard let pin = note as? Pin else { return nil }
        let view = map.dequeueReusableAnnotationView(withIdentifier: "pin") as? MKMarkerAnnotationView ?? MKMarkerAnnotationView(annotation: pin, reuseIdentifier: "pin")
        view.annotation = pin
        view.glyphImage = pin.symbol.isEmpty ? nil : UIImage(systemName: pin.symbol)
        return view
    }
    func mapView(_ map: MKMapView, didSelect note: MKAnnotation) { if let pin = note as? Pin { say(MapsEvent.tapped(pin.index)) } }
    func mapView(_ map: MKMapView, regionWillChangeAnimated animated: Bool) {
        byHand = map.subviews.contains { $0.gestureRecognizers?.contains { [.began, .changed, .ended].contains($0.state) } == true }
    }
    func mapView(_ map: MKMapView, regionDidChangeAnimated animated: Bool) {
        guard byHand else { return }
        byHand = false
        let c = map.region.center
        let meters = map.region.span.latitudeDelta * 111_320
        asked = [c.latitude, c.longitude, meters]
        say(MapsEvent.moved(MapsRegion(lat: c.latitude, lon: c.longitude, meters: meters)))
    }
    @objc private func held(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        let c = map.convert(g.location(in: map), toCoordinateFrom: map)
        say(MapsEvent.held(c.latitude, c.longitude))
    }
}
