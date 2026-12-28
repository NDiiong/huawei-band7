import CoreLocation

@MainActor
protocol LocationSource: AnyObject {
    var onUpdate: ((CLLocation) -> Void)? { get set }
    var onFailure: ((NavigationError) -> Void)? { get set }
    func currentLocation() async throws -> CLLocation
    func startTracking() throws
    func stopTracking()
}

@MainActor
final class CoreLocationSource: NSObject, LocationSource {
    var onUpdate: ((CLLocation) -> Void)?
    var onFailure: ((NavigationError) -> Void)?

    private let manager = CLLocationManager()
    private let maximumAge = 15.0
    private let maximumAccuracy = 100.0
    private let waitLimit = 30.0
    private var latest: CLLocation?
    private var isTracking = false
    private var waiting = 0

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.activityType = .automotiveNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.pausesLocationUpdatesAutomatically = false
    }

    func currentLocation() async throws -> CLLocation {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        try checkPermission()
        waiting += 1
        manager.startUpdatingLocation()
        defer { finishWaiting() }
        let deadline = Date().addingTimeInterval(waitLimit)
        while Date() < deadline {
            try checkPermission()
            if let latest, isFresh(latest) {
                return latest
            }
            try await Task.sleep(for: .milliseconds(200))
        }
        throw NavigationError.locationUnavailable
    }

    func startTracking() throws {
        try checkPermission()
        isTracking = true
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
    }

    func stopTracking() {
        isTracking = false
        manager.allowsBackgroundLocationUpdates = false
        stopIfIdle()
    }

    private func finishWaiting() {
        waiting -= 1
        stopIfIdle()
    }

    private func stopIfIdle() {
        guard !isTracking, waiting == 0 else {
            return
        }
        manager.stopUpdatingLocation()
    }

    private func isFresh(_ location: CLLocation) -> Bool {
        let accuracy = location.horizontalAccuracy
        return accuracy >= 0 && accuracy <= maximumAccuracy && Date().timeIntervalSince(location.timestamp) <= maximumAge
    }

    private func checkPermission() throws {
        switch manager.authorizationStatus {
        case .denied, .restricted: throw NavigationError.locationDenied
        case .authorizedAlways, .authorizedWhenInUse:
            guard manager.accuracyAuthorization == .fullAccuracy else {
                throw NavigationError.preciseLocationRequired
            }
        default: return
        }
    }
}

extension CoreLocationSource: @preconcurrency CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            return
        }
        latest = location
        if isTracking {
            onUpdate?(location)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        reportLostPermission()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if waiting > 0 || isTracking {
            manager.startUpdatingLocation()
        }
        reportLostPermission()
    }

    private func reportLostPermission() {
        guard isTracking else {
            return
        }
        do {
            try checkPermission()
        } catch let error as NavigationError {
            onFailure?(error)
        } catch {
            onFailure?(.locationUnavailable)
        }
    }
}
