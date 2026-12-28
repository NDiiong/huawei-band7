import Foundation

@MainActor
protocol RepeatingTiming: AnyObject {
    func start(every seconds: Double, _ action: @escaping @MainActor () -> Void)
    func stop()
}

@MainActor
final class RepeatingTimer: RepeatingTiming {
    private var task: Task<Void, Never>?

    func start(every seconds: Double, _ action: @escaping @MainActor () -> Void) {
        task?.cancel()
        task = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else {
                    return
                }
                action()
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }
}
