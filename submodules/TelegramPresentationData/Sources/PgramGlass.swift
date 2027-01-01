import Foundation
import UIKit

/// Pgram: see-through glass message bubbles.
public enum PgramGlass {
    private static let enabledKey = "pgram.glass"
    private static let lock = NSLock()
    nonisolated(unsafe) private static let cache = NSMapTable<PresentationTheme, PresentationTheme>.weakToStrongObjects()
    nonisolated(unsafe) private static let results = NSHashTable<PresentationTheme>.weakObjects()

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

    private static func glass(_ components: PresentationThemeBubbleColorComponents, outgoing: Bool, dark: Bool) -> PresentationThemeBubbleColorComponents {
        let fill: UIColor
        if outgoing {
            fill = (components.fill.first ?? UIColor.white).withAlphaComponent(0.45)
        } else {
            fill = dark ? UIColor(white: 1.0, alpha: 0.12) : UIColor(white: 1.0, alpha: 0.55)
        }
        let stroke = UIColor(white: 1.0, alpha: dark ? 0.22 : 0.7)
        return components.withUpdated(fill: [fill], highlightedFill: fill.withAlphaComponent(min(1.0, fill.pgramAlpha + 0.2)), stroke: stroke)
    }

    public static func apply(_ theme: PresentationTheme) -> PresentationTheme {
        if !isEnabled {
            return theme
        }
        lock.lock()
        defer {
            lock.unlock()
        }
        if results.contains(theme) {
            return theme
        }
        if let cached = cache.object(forKey: theme) {
            return cached
        }
        let dark = theme.overallDarkAppearance
        let message = theme.chat.message
        let incomingBubble = message.incoming.bubble.withUpdated(
            withWallpaper: glass(message.incoming.bubble.withWallpaper, outgoing: false, dark: dark),
            withoutWallpaper: glass(message.incoming.bubble.withoutWallpaper, outgoing: false, dark: dark)
        )
        let outgoingBubble = message.outgoing.bubble.withUpdated(
            withWallpaper: glass(message.outgoing.bubble.withWallpaper, outgoing: true, dark: dark),
            withoutWallpaper: glass(message.outgoing.bubble.withoutWallpaper, outgoing: true, dark: dark)
        )
        let updatedMessage = message.withUpdated(
            incoming: message.incoming.withUpdated(bubble: incomingBubble),
            outgoing: message.outgoing.withUpdated(bubble: outgoingBubble)
        )
        let result = theme.withUpdated(chat: theme.chat.withUpdated(message: updatedMessage))
        cache.setObject(result, forKey: theme)
        results.add(result)
        return result
    }
}

private extension UIColor {
    var pgramAlpha: CGFloat {
        var alpha: CGFloat = 0.0
        self.getRed(nil, green: nil, blue: nil, alpha: &alpha)
        return alpha
    }
}
