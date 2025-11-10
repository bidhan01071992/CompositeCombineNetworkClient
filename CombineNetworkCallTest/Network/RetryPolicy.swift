//
//  RetryPolicy.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Foundation
import Combine

public struct RetryPolicy {
    let maxRetries: Int
    let backoffBase: TimeInterval // seconds

    public init(maxRetries: Int, backoffBase: TimeInterval) {
        self.maxRetries = maxRetries
        self.backoffBase = backoffBase
    }

    func backoffDelay(at attempt: Int) -> TimeInterval {
        return backoffBase * pow(2.0, Double(attempt - 1))
    }
}

extension Publisher where Failure == APIError {
    func retryOn(apiErrorPredicate predicate: @escaping (APIError) -> Bool,
                 policy: RetryPolicy) -> AnyPublisher<Output, APIError> {
        self.catch { error -> AnyPublisher<Output, APIError> in
            if !predicate(error) { return Fail(error: error).eraseToAnyPublisher() }
            // create attempts publisher
            return Publishers.Sequence(sequence: (1...policy.maxRetries)).flatMap { attempt -> AnyPublisher<Output, APIError> in
                let delay = policy.backoffDelay(at: attempt)
                return self.delay(for: .seconds(delay), scheduler: DispatchQueue.global()).eraseToAnyPublisher()
            }
            .first() // this will only forward the first successful emission, but to keep things simple we fallback to original behavior
            .flatMap { _ in self } // retry chain — simplified
            .eraseToAnyPublisher()
        }
        .eraseToAnyPublisher()
    }
}
