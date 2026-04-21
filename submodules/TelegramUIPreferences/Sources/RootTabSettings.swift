import Foundation
import TelegramCore
import SwiftSignalKit

public enum TelegramRootTab: String, Codable, CaseIterable {
    case contacts
    case calls
    case chats
    case settings

    private enum CodingKeys: String, CodingKey {
        case value
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawValue = try container.decode(String.self, forKey: .value)
        self = TelegramRootTab(rawValue: rawValue) ?? .settings
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.rawValue, forKey: .value)
    }

    public var isRequired: Bool {
        return self == .settings
    }

    public static var defaultVisibleTabs: [TelegramRootTab] {
        return [.contacts, .calls, .chats, .settings]
    }

    public static func sanitizedVisibleTabs(_ tabs: [TelegramRootTab]) -> [TelegramRootTab] {
        var orderedTabs: [TelegramRootTab] = []
        for tab in tabs where !orderedTabs.contains(tab) {
            orderedTabs.append(tab)
        }
        if !orderedTabs.contains(.settings) {
            orderedTabs.append(.settings)
        }
        return orderedTabs.isEmpty ? self.defaultVisibleTabs : orderedTabs
    }
}

public struct TelegramRootTabSettings: Codable, Equatable {
    public let visibleTabs: [TelegramRootTab]

    public static var defaultSettings: TelegramRootTabSettings {
        return TelegramRootTabSettings(visibleTabs: TelegramRootTab.defaultVisibleTabs)
    }

    public init(visibleTabs: [TelegramRootTab]) {
        self.visibleTabs = TelegramRootTab.sanitizedVisibleTabs(visibleTabs)
    }

    public func withUpdatedVisibleTabs(_ visibleTabs: [TelegramRootTab]) -> TelegramRootTabSettings {
        return TelegramRootTabSettings(visibleTabs: visibleTabs)
    }
}

public func updateTelegramRootTabSettingsInteractively(accountManager: AccountManager<TelegramAccountManagerTypes>, _ f: @escaping (TelegramRootTabSettings) -> TelegramRootTabSettings) -> Signal<Void, NoError> {
    return accountManager.transaction { transaction -> Void in
        transaction.updateSharedData(ApplicationSpecificSharedDataKeys.rootTabSettings, { entry in
            let currentSettings: TelegramRootTabSettings
            if let entry = entry?.get(TelegramRootTabSettings.self) {
                currentSettings = entry
            } else {
                currentSettings = TelegramRootTabSettings.defaultSettings
            }
            return SharedPreferencesEntry(f(currentSettings))
        })
    }
}
