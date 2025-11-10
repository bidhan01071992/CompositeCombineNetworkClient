//
//  ObjectCache.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Foundation

public final class ObjectCache {
    private let cache = NSCache<NSString, AnyObject>()
    public init(limit: Int = 100) { cache.countLimit = limit }

    public func set<T: AnyObject>(_ object: T, for key: String) {
        cache.setObject(object, forKey: key as NSString)
    }
    public func get<T: AnyObject>(_ key: String) -> T? {
        cache.object(forKey: key as NSString) as? T
    }
    public func remove(_ key: String) { cache.removeObject(forKey: key as NSString) }
}
