import Foundation

struct SegmentProjection {
    let fraction: Double
    let offset: Double
}

protocol GeoCalculating {
    func distance(_ a: GeoPoint, _ b: GeoPoint) -> Double
    func bearing(_ a: GeoPoint, _ b: GeoPoint) -> Double
    func project(_ point: GeoPoint, from a: GeoPoint, to b: GeoPoint) -> SegmentProjection
    func interpolate(_ a: GeoPoint, _ b: GeoPoint, _ fraction: Double) -> GeoPoint
}

final class GeoCalculator: GeoCalculating {
    private let earthRadius = 6_371_000.0

    func distance(_ a: GeoPoint, _ b: GeoPoint) -> Double {
        let vector = planar(from: a, to: b)
        return hypot(vector.x, vector.y)
    }

    func bearing(_ a: GeoPoint, _ b: GeoPoint) -> Double {
        let vector = planar(from: a, to: b)
        let degrees = atan2(vector.x, vector.y) * 180 / .pi
        return degrees < 0 ? degrees + 360 : degrees
    }

    func project(_ point: GeoPoint, from a: GeoPoint, to b: GeoPoint) -> SegmentProjection {
        let segment = planar(from: a, to: b)
        let target = planar(from: a, to: point)
        let squared = segment.x * segment.x + segment.y * segment.y
        let raw = squared > 0 ? (target.x * segment.x + target.y * segment.y) / squared : 0
        let fraction = min(1, max(0, raw))
        let offset = hypot(target.x - segment.x * fraction, target.y - segment.y * fraction)
        return SegmentProjection(fraction: fraction, offset: offset)
    }

    func interpolate(_ a: GeoPoint, _ b: GeoPoint, _ fraction: Double) -> GeoPoint {
        GeoPoint(latitude: a.latitude + (b.latitude - a.latitude) * fraction,
                 longitude: a.longitude + (b.longitude - a.longitude) * fraction)
    }

    private func planar(from a: GeoPoint, to b: GeoPoint) -> (x: Double, y: Double) {
        let radians = Double.pi / 180
        let middle = (a.latitude + b.latitude) / 2 * radians
        let x = (b.longitude - a.longitude) * radians * cos(middle) * earthRadius
        let y = (b.latitude - a.latitude) * radians * earthRadius
        return (x, y)
    }
}
