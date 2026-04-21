import Foundation
import Display
import SwiftSignalKit
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import ItemListPeerActionItem
import AccountContext

private final class RootTabSettingsControllerArguments {
    let hideVisibleTab: (TelegramRootTab) -> Void
    let showHiddenTab: (TelegramRootTab) -> Void
    let restoreDefaults: () -> Void

    init(
        hideVisibleTab: @escaping (TelegramRootTab) -> Void,
        showHiddenTab: @escaping (TelegramRootTab) -> Void,
        restoreDefaults: @escaping () -> Void
    ) {
        self.hideVisibleTab = hideVisibleTab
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
    case visibleTab(Int, PresentationTheme, TelegramRootTab, String, String, RootTabSettingsListItemActionStyle, Bool)
    case visibleInfo(PresentationTheme, String)
    case hiddenHeader(PresentationTheme, String)
    case hiddenTab(Int, PresentationTheme, TelegramRootTab, String, String)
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
        case let .visibleTab(_, _, tab, _, _, _, _):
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
        case let .hiddenTab(_, _, tab, _, _):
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

    private var sortIndex: Int32 {
        switch self {
        case .visibleHeader:
            return 0
        case let .visibleTab(index, _, _, _, _, _, _):
            return 1 + Int32(index)
        case .visibleInfo:
            return 10
        case .hiddenHeader:
            return 20
        case let .hiddenTab(index, _, _, _, _):
            return 21 + Int32(index)
        case .hiddenInfo:
            return 30
        case .reset:
            return 40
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
        case let .visibleTab(lhsIndex, lhsTheme, lhsTab, lhsTitle, lhsActionTitle, lhsActionStyle, lhsActionEnabled):
            if case let .visibleTab(rhsIndex, rhsTheme, rhsTab, rhsTitle, rhsActionTitle, rhsActionStyle, rhsActionEnabled) = rhs, lhsIndex == rhsIndex, lhsTheme === rhsTheme, lhsTab == rhsTab, lhsTitle == rhsTitle, lhsActionTitle == rhsActionTitle, lhsActionStyle == rhsActionStyle, lhsActionEnabled == rhsActionEnabled {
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
        case let .hiddenTab(lhsIndex, lhsTheme, lhsTab, lhsTitle, lhsActionTitle):
            if case let .hiddenTab(rhsIndex, rhsTheme, rhsTab, rhsTitle, rhsActionTitle) = rhs, lhsIndex == rhsIndex, lhsTheme === rhsTheme, lhsTab == rhsTab, lhsTitle == rhsTitle, lhsActionTitle == rhsActionTitle {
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
        return lhs.sortIndex < rhs.sortIndex
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! RootTabSettingsControllerArguments

        switch self {
        case let .visibleHeader(_, text), let .hiddenHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .visibleTab(_, _, tab, title, actionTitle, actionStyle, actionEnabled):
            return RootTabSettingsListItem(
                presentationData: presentationData,
                title: title,
                actionTitle: actionTitle,
                actionStyle: actionStyle,
                action: actionEnabled ? {
                    arguments.hideVisibleTab(tab)
                } : nil,
                reorderable: true,
                sectionId: self.section,
            )
        case let .visibleInfo(_, text), let .hiddenInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .hiddenTab(_, _, tab, title, actionTitle):
            return RootTabSettingsListItem(
                presentationData: presentationData,
                title: title,
                actionTitle: actionTitle,
                actionStyle: .accent,
                action: {
                    arguments.showHiddenTab(tab)
                },
                reorderable: false,
                sectionId: self.section,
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

private func rootTabSettingsControllerEntries(presentationData: PresentationData, visibleTabs: [TelegramRootTab]) -> [RootTabSettingsEntry] {
    let hiddenTabs = TelegramRootTab.allCases.filter { !visibleTabs.contains($0) }

    var entries: [RootTabSettingsEntry] = []

    entries.append(.visibleHeader(presentationData.theme, localizedRootTabsVisibleHeader(strings: presentationData.strings)))
    for (index, tab) in visibleTabs.enumerated() {
        let actionTitle: String
        let actionStyle: RootTabSettingsListItemActionStyle
        let actionEnabled: Bool
        if tab.isRequired {
            actionTitle = localizedRootTabsPinnedAction(strings: presentationData.strings)
            actionStyle = .subdued
            actionEnabled = false
        } else {
            actionTitle = localizedRootTabsHideAction(strings: presentationData.strings)
            actionStyle = .tinted
            actionEnabled = true
        }
        entries.append(.visibleTab(index, presentationData.theme, tab, localizedRootTabTitle(tab, strings: presentationData.strings), actionTitle, actionStyle, actionEnabled))
    }
    entries.append(.visibleInfo(presentationData.theme, localizedRootTabsVisibleInfo(strings: presentationData.strings)))

    entries.append(.hiddenHeader(presentationData.theme, localizedRootTabsHiddenHeader(strings: presentationData.strings)))
    if hiddenTabs.isEmpty {
        entries.append(.hiddenInfo(presentationData.theme, localizedRootTabsHiddenEmptyInfo(strings: presentationData.strings)))
    } else {
        for (index, tab) in hiddenTabs.enumerated() {
            entries.append(.hiddenTab(index, presentationData.theme, tab, localizedRootTabTitle(tab, strings: presentationData.strings), localizedRootTabsShowAction(strings: presentationData.strings)))
        }
        entries.append(.hiddenInfo(presentationData.theme, localizedRootTabsHiddenInfo(strings: presentationData.strings)))
    }

    entries.append(.reset(presentationData.theme, localizedRootTabsRestoreDefaultTitle(strings: presentationData.strings)))

    return entries
}

public func rootTabSettingsController(context: AccountContext) -> ViewController {
    let temporaryVisibleTabs = Promise<[TelegramRootTab]?>(nil)

    let arguments = RootTabSettingsControllerArguments(
        hideVisibleTab: { tab in
            guard !tab.isRequired else {
                return
            }
            let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                let updatedVisibleTabs = TelegramRootTab.sanitizedVisibleTabs(current.visibleTabs).filter { $0 != tab }
                return current.withUpdatedVisibleTabs(updatedVisibleTabs)
            }).start(completed: {
                temporaryVisibleTabs.set(.single(nil))
            })
        },
        showHiddenTab: { tab in
            let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                let currentVisibleTabs = TelegramRootTab.sanitizedVisibleTabs(current.visibleTabs)
                if currentVisibleTabs.contains(tab) {
                    return current
                }
                return current.withUpdatedVisibleTabs(currentVisibleTabs + [tab])
            }).start(completed: {
                temporaryVisibleTabs.set(.single(nil))
            })
        },
        restoreDefaults: {
            temporaryVisibleTabs.set(.single(nil))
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
        ]),
        temporaryVisibleTabs.get()
    )
    |> map { presentationData, sharedData, temporaryVisibleTabs -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let settings = sharedData.entries[ApplicationSpecificSharedDataKeys.rootTabSettings]?.get(TelegramRootTabSettings.self) ?? TelegramRootTabSettings.defaultSettings
        let visibleTabs = temporaryVisibleTabs ?? TelegramRootTab.sanitizedVisibleTabs(settings.visibleTabs)

        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: .text(presentationData.strings.PeerInfo_Topics_Tabs),
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back)
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: rootTabSettingsControllerEntries(presentationData: presentationData, visibleTabs: visibleTabs),
            style: .blocks
        )

        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    controller.setReorderEntry({ (fromIndex: Int, toIndex: Int, entries: [RootTabSettingsEntry]) -> Signal<Bool, NoError> in
        let fromEntry = entries[fromIndex]
        guard case let .visibleTab(_, _, fromTab, _, _, _, _) = fromEntry else {
            return .single(false)
        }

        var currentVisibleTabs: [TelegramRootTab] = []
        for entry in entries {
            if case let .visibleTab(_, _, tab, _, _, _, _) = entry {
                currentVisibleTabs.append(tab)
            }
        }

        guard let previousIndex = currentVisibleTabs.firstIndex(of: fromTab) else {
            return .single(false)
        }
        currentVisibleTabs.remove(at: previousIndex)

        var didReorder = false

        if toIndex < entries.count {
            switch entries[toIndex] {
            case let .visibleTab(_, _, toTab, _, _, _, _):
                if let targetIndex = currentVisibleTabs.firstIndex(of: toTab) {
                    let insertionIndex: Int
                    if fromIndex < toIndex {
                        insertionIndex = min(currentVisibleTabs.count, targetIndex + 1)
                    } else {
                        insertionIndex = targetIndex
                    }
                    didReorder = previousIndex != insertionIndex
                    currentVisibleTabs.insert(fromTab, at: insertionIndex)
                } else {
                    currentVisibleTabs.append(fromTab)
                    didReorder = previousIndex != currentVisibleTabs.count - 1
                }
            case .visibleHeader:
                currentVisibleTabs.insert(fromTab, at: 0)
                didReorder = previousIndex != 0
            default:
                currentVisibleTabs.append(fromTab)
                didReorder = previousIndex != currentVisibleTabs.count - 1
            }
        } else {
            currentVisibleTabs.append(fromTab)
            didReorder = previousIndex != currentVisibleTabs.count - 1
        }

        temporaryVisibleTabs.set(.single(currentVisibleTabs))
        return .single(didReorder)
    })
    controller.setReorderCompleted({ (entries: [RootTabSettingsEntry]) -> Void in
        var currentVisibleTabs: [TelegramRootTab] = []
        for entry in entries {
            if case let .visibleTab(_, _, tab, _, _, _, _) = entry {
                currentVisibleTabs.append(tab)
            }
        }

        let _ = updateTelegramRootTabSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
            return current.withUpdatedVisibleTabs(currentVisibleTabs)
        }).start(completed: {
            temporaryVisibleTabs.set(.single(nil))
        })
    })

    return controller
}
