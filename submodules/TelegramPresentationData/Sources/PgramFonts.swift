import Foundation
import UIKit
import CoreText

/// Pgram: one font for every message, chosen in Pgram features.
public enum PgramFonts {
    public struct Option: Equatable {
        public let id: String
        public let title: String
        public let fileName: String?

        public init(id: String, title: String, fileName: String?) {
            self.id = id
            self.title = title
            self.fileName = fileName
        }
    }

    public static let options: [Option] = [
        Option(id: "default", title: "افتراضي", fileName: nil),
        Option(id: "ruqaa", title: "رقعة", fileName: "ArefRuqaa-Regular"),
        Option(id: "naskh", title: "نسخ", fileName: "NotoNaskhArabic"),
        Option(id: "amiri", title: "أميري", fileName: "Amiri-Regular"),
        Option(id: "kufi", title: "كوفي", fileName: "ReemKufi"),
        Option(id: "cairo", title: "القاهرة", fileName: "Cairo"),
        Option(id: "tajawal", title: "تجوال", fileName: "Tajawal-Regular")
    ]

    private static let selectedKey = "pgram.font"
    private static let lock = NSLock()
    nonisolated(unsafe) private static var fontNames: [String: String] = [:]

    public static var selectedId: String {
        get {
            return UserDefaults.standard.string(forKey: selectedKey) ?? "default"
        }
        set {
            UserDefaults.standard.set(newValue, forKey: selectedKey)
        }
    }

    private static func fileURL(_ name: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: "ttf") {
            return url
        }
        if let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "PgramFonts") {
            return url
        }
        for bundle in Bundle.allBundles {
            if let url = bundle.url(forResource: name, withExtension: "ttf") {
                return url
            }
        }
        return nil
    }

    private static func fontName(for option: Option) -> String? {
        guard let fileName = option.fileName else {
            return nil
        }
        lock.lock()
        defer {
            lock.unlock()
        }
        if let cached = fontNames[option.id] {
            return cached
        }
        guard let url = fileURL(fileName) else {
            return nil
        }
        guard let list = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor], let first = list.first else {
            return nil
        }
        guard let name = CTFontDescriptorCopyAttribute(first, kCTFontNameAttribute) as? String else {
            return nil
        }
        _ = CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        fontNames[option.id] = name
        return name
    }

    public static func font(optionId: String, size: CGFloat) -> UIFont? {
        guard let option = options.first(where: { $0.id == optionId }), let name = fontName(for: option) else {
            return nil
        }
        return UIFont(name: name, size: size)
    }

    public static func messageFonts(baseFontSize: CGFloat) -> ChatMessageTextFonts? {
        let current = selectedId
        if current == "default" {
            return nil
        }
        guard let regular = font(optionId: current, size: baseFontSize) else {
            return nil
        }
        var bold = regular
        if let boldDescriptor = regular.fontDescriptor.withSymbolicTraits(.traitBold) {
            bold = UIFont(descriptor: boldDescriptor, size: baseFontSize)
        }
        return ChatMessageTextFonts(regular: regular, bold: bold, italic: regular, boldItalic: bold)
    }
}
