//
//  InFlightRequests.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Foundation
import Combine

final class InFlightRequests {
    private class Entry {
        let publisher: Any
        var cleanup: AnyCancellable?
        init(publisher: Any) { self.publisher = publisher }
    }

    private var store: [String: Entry] = [:]
    private let lock = NSLock()

    func getOrAdd<T: Decodable>(_ key: String, publisherFactory: () -> AnyPublisher<T, APIError>) -> AnyPublisher<T, APIError> {
        // Fast-path check under lock
        lock.lock()
        if let entry = store[key], let existing = entry.publisher as? AnyPublisher<T, APIError> {
            lock.unlock()
            return existing
        }
        // Reserve entry so other threads see this key in-flight
        let placeholder = Entry(publisher: NSNull())
        store[key] = placeholder
        lock.unlock()

        // create publisher outside lock
        let pub = publisherFactory()
            .handleEvents(receiveCompletion: { [weak self] _ in
                // Clean up on completion
                self?.lock.lock()
                self?.store.removeValue(forKey: key)
                self?.lock.unlock()
            },receiveCancel: {
                /* no-op: cleanup handled by sink */
                self.lock.lock()
                self.store.removeValue(forKey: key)
                self.lock.unlock()
            })
            .share()
            .eraseToAnyPublisher()

        lock.lock()
        // Replace placeholder with actual entry
        let realEntry = Entry(publisher: pub)
        store[key] = realEntry
        lock.unlock()

        return pub
    }
}
