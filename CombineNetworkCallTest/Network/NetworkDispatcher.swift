//
//  NetworkDispatcher.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Combine
import Foundation

public final class NetworkDispatcher: NSObject {
    private let requestBuilder: RequestBuilder
    private var session: URLSession?
    private let decoderQueue: DispatchQueue
    private let decoder: JSONDecoder
    private var inFlight = InFlightRequests()
    private let cache = ObjectCache(limit: 200)
    private let retryPolicy: RetryPolicy

    public init(requestBuilder: RequestBuilder,
                config: URLSessionConfiguration = SessionManager.shared.config,
                decoder: JSONDecoder = SessionManager.shared.jsonDecoder,
                decoderQueue: DispatchQueue = SessionManager.shared.backgroundQueue,
                retryPolicy: RetryPolicy = RetryPolicy(maxRetries: 2, backoffBase: 0.5)) {
        self.requestBuilder = requestBuilder
        self.decoder = decoder
        self.decoderQueue = decoderQueue
        self.retryPolicy = retryPolicy
        super.init()
        self.session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }

    // Generic request returning decoded model
    public func request<T: Decodable & AnyObject>(_ endpoint: Endpoint) -> AnyPublisher<T, APIError> {
        // build request
        do {
            let req = try requestBuilder.makeRequest(for: endpoint)
            // generate a coalesce key - include method+url+body
            let key = "\(req.httpMethod ?? "GET")|\(req.url?.absoluteString ?? "")|\(req.httpBody?.count ?? 0)"

            // Optionally check in-memory cache (decoded objects)
            if let cached: T = cache.get(key) {
                return Just(cached)
                    .setFailureType(to: APIError.self)
                    .eraseToAnyPublisher()
            }

            // Coalesce duplicates
            return inFlight.getOrAdd(key) {
                createDataPublisher(request: req)
                    .tryMap { output -> Data in
                        guard let http = output.response as? HTTPURLResponse else {
                            throw APIError.unknown(NSError(domain: "NoHTTPResponse", code: -1, userInfo: nil))
                        }
                        if (200...299).contains(http.statusCode) {
                            return output.data
                        } else {
                            throw APIError.http(statusCode: http.statusCode, data: output.data)
                        }
                    }
                    .mapError { err -> APIError in
                        return (err as? APIError) ?? .unknown(err)
                    }
                    .flatMap { [weak self] data -> AnyPublisher<T, APIError> in
                        guard let self = self else {
                            return Fail<T, APIError>(error: .unknown(NSError())).eraseToAnyPublisher()
                        }
                        // Decode on background queue
                        return Just(data)
                            .subscribe(on: self.decoderQueue)
                            .tryMap { data -> T in
                                do {
                                    return try self.decoder.decode(T.self, from: data)
                                } catch {
                                    throw APIError.decoding(error, data)
                                }
                            }
                            .mapError { (err) -> APIError in
                                return (err as? APIError) ?? .unknown(err)
                            }
                            .handleEvents(receiveOutput: { [weak self] (decoded: T) in
                                // store in in-memory cache as AnyObject if possible (you can implement TTL)
                                if let obj = decoded as? AnyObject {
                                    self?.cache.set(obj, for: key)
                                }
                            })
                            .eraseToAnyPublisher()
                    }
                // Retry with backoff for network errors
                    .retryOn(apiErrorPredicate: { error in
                        switch error {
                        case .network(_): return true
                        default: return false
                        }
                    }, policy: self.retryPolicy)
                    .eraseToAnyPublisher()
            }
        } catch let apiErr as APIError {
            return Fail(error: apiErr).eraseToAnyPublisher()
        } catch {
            return Fail(error: APIError.unknown(error)).eraseToAnyPublisher()
        }
    }

private let backgroundQueue = DispatchQueue(
    label: "network.background", 
    qos: .utility,
    attributes: .concurrent
)
    // wrap URLSession.dataTaskPublisher, handle cancellation friendly behaviour
    private func createDataPublisher(request: URLRequest) -> AnyPublisher<(data: Data, response: URLResponse), Error> {
        print("➡️ network call: \(request.url?.absoluteString ?? "nil")")
        return session!.dataTaskPublisher(for: request)
            .subscribe(on: backgroundQueue)
            .receive(on: backgroundQueue)
            .mapError { $0 as Error }
            .eraseToAnyPublisher()
    }
}

extension NetworkDispatcher: URLSessionDelegate {
    // Replace the async method with the completion handler version
    public func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        #if DEBUG
        // ⚠️ Bypass SSL only for development/testing
        print("🔐 Received SSL challenge for: \(challenge.protectionSpace.host)")
        if let serverTrust = challenge.protectionSpace.serverTrust {
            print("✅ Bypassing SSL certificate validation for development")
            completionHandler(.useCredential, URLCredential(trust: serverTrust))
            return
        }
        #endif

        // ✅ Default handling for production
        print("🔒 Using default SSL handling")
        completionHandler(.performDefaultHandling, nil)
    }
}
