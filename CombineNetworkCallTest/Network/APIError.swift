//
//  APIError.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//


import Foundation

// MARK: - APIError
public enum APIError: LocalizedError {
    case invalidURL
    case network(URLError)
    case http(statusCode: Int, data: Data?)
    case decoding(Error, Data?)
    case cancelled
    case unknown(Error)

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .network(let e): return e.localizedDescription
        case .http(let code, _): return "HTTP \(code)"
        case .decoding(let e, _): return "Decoding: \(e.localizedDescription)"
        case .cancelled: return "Cancelled"
        case .unknown(let e): return e.localizedDescription
        }
    }
}
