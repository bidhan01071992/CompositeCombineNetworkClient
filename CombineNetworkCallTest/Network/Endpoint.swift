//
//  Endpoint.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Foundation

public protocol Endpoint {
    var baseURL: URL? { get } // default injected by RequestBuilder
    var path: String { get }
    var method: HTTPMethod { get }
    var queryItems: [URLQueryItem]? { get }
    var headers: [String: String]? { get }
    var body: Data? { get }
    var cachePolicy: URLRequest.CachePolicy { get }
    var timeout: TimeInterval { get }
}

public extension Endpoint {
    var headers: [String: String]? { nil }
    var queryItems: [URLQueryItem]? { nil }
    var body: Data? { nil }
    var cachePolicy: URLRequest.CachePolicy { .useProtocolCachePolicy }
    var timeout: TimeInterval { 30 }
    var baseURL: URL? { nil } // allow injection in RequestBuilder
}
