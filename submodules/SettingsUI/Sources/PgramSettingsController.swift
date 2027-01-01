import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

private final class PgramSettingsControllerArguments {
    let toggleKeepDeleted: (Bool) -> Void
    let clearDeleted: () -> Void
    let toggleHideTyping: (Bool) -> Void
    let toggleGlass: (Bool) -> Void
    let selectFont: (String) -> Void

    init(toggleKeepDeleted: @escaping (Bool) -> Void, clearDeleted: @escaping () -> Void, toggleHideTyping: @escaping (Bool) -> Void, toggleGlass: @escaping (Bool) -> Void, selectFont: @escaping (String) -> Void) {
        self.toggleKeepDeleted = toggleKeepDeleted
        self.clearDeleted = clearDeleted
        self.toggleHideTyping = toggleHideTyping
        self.toggleGlass = toggleGlass
        self.selectFont = selectFont
    }
}

private enum PgramSettingsSection: Int32 {
    case messages
    case privacy
    case appearance
    case font
    case about
}

private struct PgramSettingsState: Equatable {
    var keepDeleted: Bool
    var hideTyping: Bool
    var glass: Bool
    var fontId: String

    static func current() -> PgramSettingsState {
        return PgramSettingsState(keepDeleted: PgramDeletedMessages.isEnabled, hideTyping: PgramGhost.hideTyping, glass: PgramGlass.isEnabled, fontId: PgramFonts.selectedId)
    }
}

private enum PgramSettingsEntry: ItemListNodeEntry {
    case messagesHeader
    case keepDeleted(Bool)
    case clearDeleted
    case messagesFooter
    case privacyHeader
    case hideTyping(Bool)
    case privacyFooter
    case appearanceHeader
    case glass(Bool)
    case appearanceFooter
    case fontHeader
    case font(Int32, String, String, Bool)
    case fontFooter
    case aboutText

    var section: ItemListSectionId {
        switch self {
        case .messagesHeader, .keepDeleted, .clearDeleted, .messagesFooter:
            return PgramSettingsSection.messages.rawValue
        case .privacyHeader, .hideTyping, .privacyFooter:
            return PgramSettingsSection.privacy.rawValue
        case .appearanceHeader, .glass, .appearanceFooter:
            return PgramSettingsSection.appearance.rawValue
        case .fontHeader, .font, .fontFooter:
            return PgramSettingsSection.font.rawValue
        case .aboutText:
            return PgramSettingsSection.about.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .messagesHeader:
            return 0
        case .keepDeleted:
            return 1
        case .clearDeleted:
            return 2
        case .messagesFooter:
            return 3
        case .privacyHeader:
            return 10
        case .hideTyping:
            return 11
        case .privacyFooter:
            return 12
        case .appearanceHeader:
            return 20
        case .glass:
            return 21
        case .appearanceFooter:
            return 22
        case .fontHeader:
            return 30
        case let .font(index, _, _, _):
            return 31 + index
        case .fontFooter:
            return 90
        case .aboutText:
            return 100
        }
    }

    static func <(lhs: PgramSettingsEntry, rhs: PgramSettingsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! PgramSettingsControllerArguments
        switch self {
        case .messagesHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "الرسائل", sectionId: self.section)
        case let .keepDeleted(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "حفظ الرسائل المحذوفة", value: value, sectionId: self.section, style: .blocks, updated: { value in
                arguments.toggleKeepDeleted(value)
            })
        case .clearDeleted:
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: "مسح سجل المحذوفات", kind: .destructive, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.clearDeleted()
            })
        case .messagesFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain("إذا الطرف الثاني حذف رسالة، تبقى عندك ويطلع جنبها «محذوفة»، بالخاص والكروبات والقنوات."), sectionId: self.section)
        case .privacyHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "الخصوصية", sectionId: self.section)
        case let .hideTyping(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "إخفاء «يكتب...»", value: value, sectionId: self.section, style: .blocks, updated: { value in
                arguments.toggleHideTyping(value)
            })
        case .privacyFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain("ما يشوف الطرف الثاني إنك دا تكتب أو تسجل."), sectionId: self.section)
        case .appearanceHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "المظهر", sectionId: self.section)
        case let .glass(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "فقاعات زجاجية", value: value, sectionId: self.section, style: .blocks, updated: { value in
                arguments.toggleGlass(value)
            })
        case .appearanceFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain("الرسائل تصير شفافة مثل الزجاج فوق الخلفية."), sectionId: self.section)
        case .fontHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "خط الرسائل", sectionId: self.section)
        case let .font(_, id, title, selected):
            return ItemListCheckboxItem(presentationData: presentationData, systemStyle: .glass, title: title, style: .left, checked: selected, zeroSeparatorInsets: false, sectionId: self.section, action: {
                arguments.selectFont(id)
            })
        case .fontFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain("كل الرسائل تطلع بالخط اللي تختاره. الخط والزجاج يتطبقون بعد ما تسد Pgram وتفتحه."), sectionId: self.section)
        case .aboutText:
            return ItemListTextItem(presentationData: presentationData, text: .plain("Pgram 1.0"), sectionId: self.section)
        }
    }
}

private func pgramSettingsEntries(state: PgramSettingsState) -> [PgramSettingsEntry] {
    var entries: [PgramSettingsEntry] = []
    entries.append(.messagesHeader)
    entries.append(.keepDeleted(state.keepDeleted))
    entries.append(.clearDeleted)
    entries.append(.messagesFooter)
    entries.append(.privacyHeader)
    entries.append(.hideTyping(state.hideTyping))
    entries.append(.privacyFooter)
    entries.append(.appearanceHeader)
    entries.append(.glass(state.glass))
    entries.append(.appearanceFooter)
    entries.append(.fontHeader)
    var index: Int32 = 0
    for option in PgramFonts.options {
        entries.append(.font(index, option.id, option.title, option.id == state.fontId))
        index += 1
    }
    entries.append(.fontFooter)
    entries.append(.aboutText)
    return entries
}

public func pgramSettingsController(context: AccountContext) -> ViewController {
    let statePromise = ValuePromise(PgramSettingsState.current(), ignoreRepeated: true)
    let refresh: () -> Void = {
        statePromise.set(PgramSettingsState.current())
    }

    let arguments = PgramSettingsControllerArguments(
        toggleKeepDeleted: { value in
            PgramDeletedMessages.isEnabled = value
            refresh()
        },
        clearDeleted: {
            PgramDeletedMessages.clearAll()
            refresh()
        },
        toggleHideTyping: { value in
            PgramGhost.hideTyping = value
            refresh()
        },
        toggleGlass: { value in
            PgramGlass.isEnabled = value
            refresh()
        },
        selectFont: { id in
            PgramFonts.selectedId = id
            refresh()
        }
    )

    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        statePromise.get()
    )
    |> map { presentationData, state -> (ItemListControllerState, (ItemListNodeState, Any)) in
        var presentationData = presentationData
        let updatedTheme = presentationData.theme.withModalBlocksBackground()
        presentationData = presentationData.withUpdated(theme: updatedTheme)

        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text("ميزات Pgram"), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: pgramSettingsEntries(state: state), style: .blocks, animateChanges: true)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    return controller
}
