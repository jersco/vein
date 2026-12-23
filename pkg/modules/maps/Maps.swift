import MapKit

final class MapsModule: Module {
    override func view(_ kind: String) -> NativeView? { kind == "map" ? MapView() : nil }
}

private final class Pin: MKPointAnnotation {
    var index = 0, symbol = ""
}

private final class MapView: NativeView, MKMapViewDelegate {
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

    override func update(_ r: PacketReader) {
        let place = [r.num(), r.num(), r.num()]
        switch r.int() {
        case 1: map.preferredConfiguration = MKImageryMapConfiguration()
        case 2: map.preferredConfiguration = MKHybridMapConfiguration()
        default: map.preferredConfiguration = MKStandardMapConfiguration()
        }
        map.showsUserLocation = r.flag()
        moves = r.flag()
        map.isUserInteractionEnabled = moves
        let next = r.list { (r.num(), r.num(), r.text(), r.text()) }
        let names = next.map { "\($0.0),\($0.1),\($0.2),\($0.3)" }
        if names != pins {
            pins = names
            map.removeAnnotations(map.annotations.filter { $0 is Pin })
            map.addAnnotations(next.enumerated().map { i, p in
                let pin = Pin()
                pin.index = i; pin.symbol = p.3; pin.title = p.2
                pin.coordinate = CLLocationCoordinate2D(latitude: p.0, longitude: p.1)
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
    func mapView(_ map: MKMapView, didSelect note: MKAnnotation) { if let pin = note as? Pin { say("tapped") { $0.int(pin.index) } } }
    func mapView(_ map: MKMapView, regionWillChangeAnimated animated: Bool) {
        byHand = map.subviews.contains { $0.gestureRecognizers?.contains { [.began, .changed, .ended].contains($0.state) } == true }
    }
    func mapView(_ map: MKMapView, regionDidChangeAnimated animated: Bool) {
        guard byHand else { return }
        byHand = false
        let c = map.region.center
        let meters = map.region.span.latitudeDelta * 111_320
        asked = [c.latitude, c.longitude, meters]
        say("moved") { $0.num(c.latitude); $0.num(c.longitude); $0.num(meters) }
    }
    @objc private func held(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        let c = map.convert(g.location(in: map), toCoordinateFrom: map)
        say("held") { $0.num(c.latitude); $0.num(c.longitude) }
    }
}
