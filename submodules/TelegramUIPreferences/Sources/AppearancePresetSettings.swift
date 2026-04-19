import Foundation
import TelegramCore
import SwiftSignalKit

public enum TelegramAppearancePreset: String, Codable, CaseIterable {
    case `default`
    case paper
    case blackGold

    public var title: String {
        switch self {
        case .default:
            return "Default"
        case .paper:
            return "Paper"
        case .blackGold:
            return "Black Gold"
        }
    }
}

public struct AppearancePresetSettings: Codable, Equatable {
    public let preset: TelegramAppearancePreset

    public static var defaultSettings: AppearancePresetSettings {
        return AppearancePresetSettings(preset: .default)
    }

    public init(preset: TelegramAppearancePreset) {
        self.preset = preset
    }

    public func withUpdatedPreset(_ preset: TelegramAppearancePreset) -> AppearancePresetSettings {
        return AppearancePresetSettings(preset: preset)
    }
}

public func updateAppearancePresetSettingsInteractively(accountManager: AccountManager<TelegramAccountManagerTypes>, _ f: @escaping (AppearancePresetSettings) -> AppearancePresetSettings) -> Signal<Void, NoError> {
    return accountManager.transaction { transaction -> Void in
        transaction.updateSharedData(ApplicationSpecificSharedDataKeys.appearancePresetSettings, { entry in
            let currentSettings: AppearancePresetSettings
            if let entry = entry?.get(AppearancePresetSettings.self) {
                currentSettings = entry
            } else {
                currentSettings = AppearancePresetSettings.defaultSettings
            }
            return SharedPreferencesEntry(f(currentSettings))
        })
    }
}
