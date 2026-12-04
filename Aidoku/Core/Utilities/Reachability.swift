//
//  Reachability.swift
//  Aidoku
//
//  Created by Skitty on 6/1/22.
//

import Foundation
import Network

enum NetworkDataType {
    case none
    case cellular
    case wifi
}

actor Reachability {
    static let shared = Reachability()

    private var observers: [UUID: NWPathMonitor] = [:]
    private let queue = DispatchQueue(label: "ReachabilityMonitorQueue")

    // Keep a monitor alive so synchronous callers can read the latest path without
    // starting a new monitor (whose initial path would not yet be available).
    private static let connectionMonitor: NWPathMonitor = {
        let monitor = NWPathMonitor()
        monitor.start(queue: DispatchQueue(label: "ReachabilitySnapshotQueue"))
        return monitor
    }()

    nonisolated static func startMonitoring() {
        _ = connectionMonitor
    }

    nonisolated static func getConnectionType() -> NetworkDataType {
        connectionType(for: connectionMonitor.currentPath)
    }

    nonisolated private static func connectionType(for path: NWPath) -> NetworkDataType {
        guard path.status == .satisfied else { return .none }
        if path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet) {
            return .wifi
        } else if path.usesInterfaceType(.cellular) {
            return .cellular
        } else {
            return .none
        }
    }

    func registerConnectionTypeObserver(
        _ handle: @escaping @MainActor @Sendable (NetworkDataType) -> Void
    ) -> UUID {
        let monitor = NWPathMonitor()
        let id = UUID()

        monitor.pathUpdateHandler = { path in
            let connectionType = Self.connectionType(for: path)
            Task { @MainActor in
                handle(connectionType)
            }
        }

        observers[id] = monitor
        monitor.start(queue: self.queue)

        return id
    }

    func unregisterConnectionTypeObserver(_ id: UUID) {
        observers.removeValue(forKey: id)?.cancel()
    }
}
