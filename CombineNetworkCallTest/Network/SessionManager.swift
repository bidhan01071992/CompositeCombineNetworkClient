//
//  SessionManager.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Foundation

public final class SessionManager {
    public static let shared = SessionManager()

    public let config: URLSessionConfiguration
    public let backgroundQueue: DispatchQueue
    public let jsonDecoder: JSONDecoder
    private init() {
        config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        config.httpMaximumConnectionsPerHost = 6 // tune this
        config.requestCachePolicy = .returnCacheDataElseLoad

        // configure URLCache: keep reasonable sizes
        let memoryCapacity = 20 * 1024 * 1024 // 20 MB
        let diskCapacity = 100 * 1024 * 1024 // 100 MB
        config.urlCache = URLCache(memoryCapacity: memoryCapacity, diskCapacity: diskCapacity, diskPath: "urlcache")
        config.httpShouldSetCookies = false

        self.backgroundQueue = DispatchQueue(label: "network.decoder.queue", qos: .userInitiated)
        self.jsonDecoder = JSONDecoder()
        // jsonDecoder.keyDecodingStrategy = .convertFromSnakeCase if needed
    }
}
