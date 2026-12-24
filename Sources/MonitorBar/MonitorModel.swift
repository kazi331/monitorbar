import Foundation
import Combine

struct Monitor: Identifiable {
    let id: Int
    let name: String
    var maximum: Int = 0
    var raw: Int = 0
}

@MainActor
final class MonitorModel: ObservableObject {
    @Published private(set) var displays: [Monitor] = []
    @Published private(set) var loading = false
    @Published private(set) var message: String?
    private let worker = DDCWorker()
    private var generation = 0
    private var pending: [Int: DispatchWorkItem] = [:]

    func refresh() {
        guard !loading else { return }
        generation += 1
        let g = generation
        pending.values.forEach { $0.cancel() }
        pending.removeAll()
        loading = true
        message = nil
        Task {
            do {
                let found = try await worker.displays()
                guard generation == g else { return }
                displays = found
                if found.isEmpty { message = "No external displays detected." }
                else if found.allSatisfy({ $0.maximum == 0 }) {
                    message = "No readable DDC brightness. Check your monitor and connection."
                }
            } catch {
                guard generation == g else { return }
                displays = []
                message = error.localizedDescription
            }
            if generation == g { loading = false }
        }
    }

    func value(for id: Int) -> Double {
        guard let d = displays.first(where: { $0.id == id }), d.maximum > 0 else { return 0 }
        return Double(d.raw) * 100 / Double(d.maximum)
    }

    func change(_ id: Int, to percent: Double) {
        guard let i = displays.firstIndex(where: { $0.id == id }), displays[i].maximum > 0 else { return }
        let raw = Int((min(100, max(0, percent)) * Double(displays[i].maximum) / 100).rounded())
        displays[i].raw = raw
        pending[id]?.cancel()
        let g = generation
        let work = DispatchWorkItem { [weak self] in
            guard let self = self, self.generation == g else { return }
            Task {
                do {
                    try await self.worker.set(id: id, raw: raw)
                    if self.generation == g { self.message = nil }
                } catch {
                    if self.generation == g { self.message = error.localizedDescription }
                }
            }
        }
        pending[id] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
    }
}
