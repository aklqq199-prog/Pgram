import Foundation
import Postbox

/// Pgram: keeps messages that the other side deletes and remembers which ones they were.
public enum PgramDeletedMessages {
    private static let enabledKey = "pgram.keepDeleted"
    private static let storeKey = "pgram.deletedIds"
    private static let limit = 20000
    private static let lock = NSLock()
    nonisolated(unsafe) private static var cachedSet: Set<String>?
    nonisolated(unsafe) private static var cachedOrder: [String] = []

    public static var isEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: enabledKey) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: enabledKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: enabledKey)
        }
    }

    private static func loadLocked() -> Set<String> {
        if let cachedSet = cachedSet {
            return cachedSet
        }
        let stored = UserDefaults.standard.stringArray(forKey: storeKey) ?? []
        cachedOrder = stored
        let result = Set(stored)
        cachedSet = result
        return result
    }

    private static func add(_ keys: [String]) {
        if keys.isEmpty {
            return
        }
        lock.lock()
        var current = loadLocked()
        for key in keys {
            if !current.contains(key) {
                current.insert(key)
                cachedOrder.append(key)
            }
        }
        if cachedOrder.count > limit {
            let removed = cachedOrder.prefix(cachedOrder.count - limit)
            for key in removed {
                current.remove(key)
            }
            cachedOrder.removeFirst(removed.count)
        }
        cachedSet = current
        let order = cachedOrder
        lock.unlock()
        UserDefaults.standard.set(order, forKey: storeKey)
    }

    static func markGlobal(_ ids: [Int32]) {
        add(ids.map { "g:\($0)" })
    }

    static func mark(_ ids: [MessageId]) {
        add(ids.map { "c:\($0.peerId.toInt64()):\($0.id)" })
    }

    public static func isDeleted(_ id: MessageId) -> Bool {
        if id.namespace != Namespaces.Message.Cloud {
            return false
        }
        lock.lock()
        let current = loadLocked()
        lock.unlock()
        if current.isEmpty {
            return false
        }
        if id.peerId.namespace == Namespaces.Peer.CloudChannel {
            return current.contains("c:\(id.peerId.toInt64()):\(id.id)")
        } else {
            return current.contains("g:\(id.id)")
        }
    }

    public static func clearAll() {
        lock.lock()
        cachedSet = Set()
        cachedOrder = []
        lock.unlock()
        UserDefaults.standard.removeObject(forKey: storeKey)
    }
}

/// Pgram: ghost options.
public enum PgramGhost {
    private static let hideTypingKey = "pgram.hideTyping"

    public static var hideTyping: Bool {
        get {
            return UserDefaults.standard.bool(forKey: hideTypingKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: hideTypingKey)
        }
    }
}
