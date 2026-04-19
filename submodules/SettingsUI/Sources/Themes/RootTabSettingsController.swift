import Foundation
import Display
import SwiftSignalKit
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import ItemListPeerActionItem
import AccountContext
import AlertUI

private final class RootTabSettingsControllerArguments {
    let openVisibleTabOptions: (TelegramRootTab, [TelegramRootTab]) -> Void
    let showHiddenTab: (TelegramRootTab, [TelegramRootTab]) -> Void
    let restoreDefaults: () -> Void

    init(
        openVisibleTabOptions: @escaping (TelegramRootTab, [TelegramRootTab]) -> Void,
        showHiddenTab: @escaping (TelegramRootTab, [TelegramRootTab]) -> Void,
        restoreDefaults: @escaping () -> Void
    ) {
        self.openVisibleTabOptions = openVisibleTabOptions
        self.showHiddenTab = showHiddenTab
        self.restoreDefaults = restoreDefaults
    }
}

private enum RootTabSettingsSection: Int32 {
    case visible
    case hidden
    case reset
}

private enum RootTabSettingsEntry: ItemListNodeEntry {
    case visibleHeader(PresentationTheme, String)
    case visibleTab(PresentationTheme, TelegramRootTab, String, String, [TelegramRootTab])
    case visibleInfo(PresentationTheme, String)
    case hiddenHeader(PresentationTheme, String)
    case hiddenTab(PresentationTheme, TelegramRootTab, String, [TelegramRootTab])
    case hiddenInfo(PresentationTheme, String)
    case reset(PresentationTheme, String)

    var section: ItemListSectionId {
        switch self {
        case .visibleHeader, .visibleTab, .visibleInfo:
            return RootTabSettingsSection.visible.rawValue
        case .hiddenHeader, .hiddenTab, .hiddenInfo:
            return RootTabSettingsSection.hidden.rawValue
        case .reset:
            return RootTabSettingsSection.reset.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .visibleHeader:
            return 0
        case let .visibleTab(_, tab, _, _, _):
            switch tab {
            case .contacts:
                return 1
            case .calls:
                return 2
            case .chats:
                return 3
            case .settings:
                return 4
            }
        case .visibleInfo:
            return 5
        case .hiddenHeader:
            return 6
        case let .hiddenTab(_, tab, _, _):
            switch tab {
            case .contacts:
                return 7
            case .calls:
                return 8
            case .chats:
                return 9
            case .settings:
                return 10
            }
        case .hiddenInfo:
            return 11
        case .reset:
            return 12
        }
    }

    static func ==(lhs: RootTabSettingsEntry, rhs: RootTabSettingsEntry) -> Bool {
        switch lhs {
        case let .visibleHeader(lhsTheme, lhsText):
            if case let .visibleHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .visibleTab(lhsTheme, lhsTab, lhsTitle, lhsLabel, lhsVisibleTabs):
            if case let .visibleTab(rhsTheme, rhsTab, rhsTitle, rhsLabel, rhsVisibleTabs) = rhs, lhsTheme === rhsTheme, lhsTab == rhsTab, lhsTitle == rhsTitle, lhsLabel == rhsLabel, lhsVisibleTabs == rhsVisibleTabs {
                return true
            } else {
                return false
            }
        case let .visibleInfo(lhsTheme, lhsText):
            if case let .visibleInfo(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .hiddenHeader(lhsTheme, lhsText):
            if case let .hiddenHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .hiddenTab(lhsTheme, lhsTab, lhsTitle, lhsVisibleTabs):
            if case let .hiddenTab(rhsTheme, rhsTab, rhsTitle, rhsVisibleTabs) = rhs, lhsTheme === rhsTheme, lhsTab == rhsTab, lhsTitle == rhsTitle, lhsVisibleTabs == rhsVisibleTabs {
                return true
            } else {
                return false
            }
        case let .hiddenInfo(lhsTheme, lhsText):
            if case let .hiddenInfo(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .reset(lhsTheme, lhsText):
            if case let .reset(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        }
    }

    static func <(lhs: RootTabSettingsEntry, rhs: RootTabSettingsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! RootTabSettingsControllerArguments

        switch self {
        case let .visibleHeader(_, text), let .hiddenHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .visibleTab(_, tab, title, label, visibleTabs):
            return ItemListDisclosureItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: title,
                label: label,
                labelStyle: .text,
                sectionId: self.section,
                style: .blocks,
                disclosureStyle: .arrow,
                action: {
                    arguments.openVisibleTabOptions(tab, visibleTabs)
                }
            )
        case let .visibleInfo(_, text), let .hiddenInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .hiddenTab(_, tab, title, visibleTabs):
            return ItemListDisclosureItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: title,
                label: "Show",
                labelStyle: .text,
                sectionId: self.section,
                style: .blocks,
                disclosureStyle: .arrow,
                action: {
                    arguments.showHiddenTab(tab, visibleTabs)
                }
            )
        case let .reset(_, title):
            return ItemListPeerActionItem(
                presentationData: presentationData,
                systemStyle: .glass,
                icon: nil,
                title: title,
                sectionId: self.section,
                height: .generic,
                editing: false,
                action: {
                    arguments.restoreDefaults()
                }
            )
        }
    }
}

private func rootTabTitle(_ tab: TelegramRootTab) -> String {
    switch tab {
    case .contacts:
        return "Contacts"
    case .calls:
        return "Calls"
    case .chats:
        return "Chats"
    case .settings:
        return "Settings"
    }
}

private func rootTabSettingsControllerEntries(presentationData: PresentationData, settings: TelegramRootTabSettings) -> [RootTabSettingsEntry] {
    let visibleTabs = TelegramRootTab.sanitizedVisibleTabs(settings.visibleTabs)
    let hiddenTabs = TelegramRootTab.allCases.filter { !visibleTabs.contains($0) }

    var entries: [RootTabSettingsEntry] = []

    entries.append(.visibleHeader(presentationData.theme, "VISIBLE TABS"))
    for (index, tab) in visibleTabs.enumerated() {
        let label: String
        if tab.isRequired {
            label = "\(index + 1) - Required"
        } else {
            label = "\(index + 1)"
        }
        entries.append(.visibleTab(presentationData.theme, tab, rootTabTitle(tab), label, visibleTabs))
    }
    entries.append(.visibleInfo(presentationData.theme, "Tap a visible tab to hide it or move it up and down. Settings always stays visible so you can get back here."))

    entries.append(.hiddenHeader(presentationData.theme, "HIDDEN TABS"))
    if hiddenTabs.isEmpty {
        entries.append(.hiddenInfo(presentationData.theme, "All available tabs are currently visible."))
    } else {
        for tab in hiddenTabs {
            entries.append(.hiddenTab(presentationData.theme, tab, rootTabTitle(tab), visibleTabs))
        }
        entries.append(.hiddenInfo(presentationData.theme, "Tap a hidden tab to show it again at the end of the tab bar."))
    }

    entries.append(.reset(presentationData.theme, "Restore Default Tabs"))

    return entries
}

public func rootTabSettingsController(context: AccountContext) -> ViewController {
    var presentControllerImpl: ((ViewController, Any?) -> Void)?

    let arguments = RootTabSettingsControllerArguments(
        openVisibleTabOptions: { tab, visibleTabs in
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            let actionSheet = ActionSheetController(presentationData: presentationData)

            var items: [ActionSheetItem] = []
            if !tab.isRequired {
                items.append(ActionSheetButtonItem(title: "Hide", color: .accent, action: { [weak actionSheet] in
                    actionSheet?.dismissAnimated()
                    let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                        return current.withUpdatedVisibleTabs(current.visibleTabs.filter { $0 != tab })
                    }).start()
                }))
            }

            if let index = visibleTabs.firstIndex(of: tab), index > 0 {
                items.append(ActionSheetButtonItem(title: "Move Up", color: .accent, action: { [weak actionSheet] in
                    actionSheet?.dismissAnimated()
                    let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                        var updatedTabs = TelegramRootTab.sanitizedVisibleTabs(current.visibleTabs)
                        guard let currentIndex = updatedTabs.firstIndex(of: tab), currentIndex > 0 else {
                            return current
                        }
                        updatedTabs.swapAt(currentIndex, currentIndex - 1)
                        return current.withUpdatedVisibleTabs(updatedTabs)
                    }).start()
                }))
            }

            if let index = visibleTabs.firstIndex(of: tab), index < visibleTabs.count - 1 {
                items.append(ActionSheetButtonItem(title: "Move Down", color: .accent, action: { [weak actionSheet] in
                    actionSheet?.dismissAnimated()
                    let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                        var updatedTabs = TelegramRootTab.sanitizedVisibleTabs(current.visibleTabs)
                        guard let currentIndex = updatedTabs.firstIndex(of: tab), currentIndex < updatedTabs.count - 1 else {
                            return current
                        }
                        updatedTabs.swapAt(currentIndex, currentIndex + 1)
                        return current.withUpdatedVisibleTabs(updatedTabs)
                    }).start()
                }))
            }

            actionSheet.setItemGroups([
                ActionSheetItemGroup(items: items),
                ActionSheetItemGroup(items: [
                    ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                    })
                ])
            ])
            presentControllerImpl?(actionSheet, nil)
        },
        showHiddenTab: { tab, _ in
            let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                let currentVisibleTabs = TelegramRootTab.sanitizedVisibleTabs(current.visibleTabs)
                if currentVisibleTabs.contains(tab) {
                    return current
                }
                return current.withUpdatedVisibleTabs(currentVisibleTabs + [tab])
            }).start()
        },
        restoreDefaults: {
            let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { _ in
                return TelegramRootTabSettings.defaultSettings
            }).start()
        }
    )

    let signal = combineLatest(
        queue: .mainQueue(),
        context.sharedContext.presentationData,
        context.sharedContext.accountManager.sharedData(keys: [
            ApplicationSpecificSharedDataKeys.rootTabSettings
        ])
    )
    |> map { presentationData, sharedData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let settings = sharedData.entries[ApplicationSpecificSharedDataKeys.rootTabSettings]?.get(TelegramRootTabSettings.self) ?? TelegramRootTabSettings.defaultSettings

        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: .text("Tabs"),
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back)
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: rootTabSettingsControllerEntries(presentationData: presentationData, settings: settings),
            style: .blocks
        )

        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    presentControllerImpl = { [weak controller] c, a in
        controller?.present(c, in: .window(.root), with: a, blockInteraction: true)
    }

    return controller
}
