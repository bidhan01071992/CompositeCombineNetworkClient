//
//  RequestBuilder.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Foundation

public struct RequestBuilder {
    let defaultBaseURL: URL
    let defaultHeaders: [String: String]

    public init(baseURL: URL, defaultHeaders: [String: String] = [:]) {
        self.defaultBaseURL = baseURL
        self.defaultHeaders = defaultHeaders
    }

    public func makeRequest(for endpoint: Endpoint) throws -> URLRequest {
        let base = endpoint.baseURL ?? defaultBaseURL
        guard var comps = URLComponents(url: base.appendingPathComponent(endpoint.path), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        comps.queryItems = endpoint.queryItems
        guard let url = comps.url else { throw APIError.invalidURL }
        var req = URLRequest(url: url, cachePolicy: endpoint.cachePolicy, timeoutInterval: endpoint.timeout)
        req.httpMethod = endpoint.method.rawValue
        req.httpBody = endpoint.body

        // default headers + endpoint headers (endpoint takes precedence)
        var h = defaultHeaders
        endpoint.headers?.forEach { h[$0.key] = $0.value }
        h.forEach { req.setValue($0.value, forHTTPHeaderField: $0.key) }
        return req
    }
}
