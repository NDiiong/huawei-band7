import Foundation

enum NavigationError: LocalizedError, Equatable {
    case missingAPIKey(String)
    case rejectedAPIKey(String)
    case quotaExceeded(String)
    case serverError(Int)
    case invalidResponse
    case noRoute
    case noResults
    case offline
    case unreadableLink
    case locationDenied
    case preciseLocationRequired
    case locationUnavailable

    var errorDescription: String? {
        switch self {
        case .missingAPIKey(let provider): return "Chưa nhập khóa API của \(provider)."
        case .rejectedAPIKey(let provider): return "\(provider) từ chối khóa API. Kiểm tra lại khóa và quyền của khóa."
        case .quotaExceeded(let provider): return "\(provider) đã hết lượt hoặc khóa chưa bật API này."
        case .serverError(let status): return "Máy chủ bản đồ trả về lỗi \(status)."
        case .invalidResponse: return "Dữ liệu trả về không đúng định dạng."
        case .noRoute: return "Không tìm được đường cho xe máy."
        case .noResults: return "Không tìm thấy địa điểm."
        case .offline: return "Không có kết nối mạng."
        case .unreadableLink: return "Không đọc được điểm đến từ link này. Hãy thử gõ tên địa điểm."
        case .locationDenied: return "Chưa có quyền vị trí. Mở Cài đặt, chọn app này và cho phép Vị trí."
        case .preciseLocationRequired: return "Cần bật Vị trí chính xác cho app này trong Cài đặt."
        case .locationUnavailable: return "Chưa lấy được vị trí GPS. Ra chỗ thoáng rồi thử lại."
        }
    }
}
