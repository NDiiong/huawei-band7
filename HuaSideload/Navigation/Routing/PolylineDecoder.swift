import Foundation

protocol PolylineDecoding {
    func decode(_ encoded: String) throws -> [GeoPoint]
}

final class PolylineDecoder: PolylineDecoding {
    private let scale = 100_000.0

    func decode(_ encoded: String) throws -> [GeoPoint] {
        let bytes = Array(encoded.utf8)
        var points: [GeoPoint] = []
        var index = 0
        var latitude = 0
        var longitude = 0
        while index < bytes.count {
            latitude += try nextValue(bytes, &index)
            longitude += try nextValue(bytes, &index)
            let point = GeoPoint(latitude: Double(latitude) / scale, longitude: Double(longitude) / scale)
            guard point.isValid else {
                throw NavigationError.invalidResponse
            }
            points.append(point)
        }
        return points
    }

    private func nextValue(_ bytes: [UInt8], _ index: inout Int) throws -> Int {
        var result = 0
        var shift = 0
        while index < bytes.count, shift < 35 {
            let chunk = Int(bytes[index]) - 63
            guard (0...63).contains(chunk) else {
                throw NavigationError.invalidResponse
            }
            index += 1
            result |= (chunk & 0x1F) << shift
            shift += 5
            if chunk < 0x20 {
                return result & 1 == 1 ? ~(result >> 1) : result >> 1
            }
        }
        throw NavigationError.invalidResponse
    }
}
