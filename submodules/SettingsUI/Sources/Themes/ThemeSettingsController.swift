import Foundation
import UIKit
import AsyncDisplayKit
import Display
import SwiftSignalKit
import Postbox
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import PresentationDataUtils
import AlertUI
import PresentationDataUtils
import MediaResources
import WallpaperResources

import AccountContext
import ContextUI
import UndoUI
import PremiumUI
import PeerNameColorScreen
import ThemeCarouselItem
import ThemeAccentColorScreen
import WallpaperGridScreen
import PeerNameColorItem
import DeviceModel

private final class ThemeSettingsControllerArguments {
    let context: AccountContext
    let selectTheme: (PresentationThemeReference) -> Void
    let openStylePresetOptions: () -> Void
    let openTabsSettings: () -> Void
    let openThemeSettings: () -> Void
    let openWallpaperSettings: () -> Void
    let openNameColorSettings: () -> Void
    let selectAccentColor: (PresentationThemeAccentColor?) -> Void
    let openAccentColorPicker: (PresentationThemeReference, Bool) -> Void
    let toggleNightTheme: (Bool) -> Void
    let openAutoNightTheme: () -> Void
    let openTextSize: () -> Void
    let openBubbleSettings: () -> Void
    let openPowerSavingSettings: () -> Void
    let openStickersAndEmoji: () -> Void
    let toggleSendWithCmdEnter: (Bool) -> Void
    let toggleShowNextMediaOnTap: (Bool) -> Void
    let selectAppIcon: (PresentationAppIcon) -> Void
    let editTheme: (PresentationCloudTheme) -> Void
    let themeContextAction: (Bool, PresentationThemeReference, ASDisplayNode, ContextGesture?) -> Void
    let colorContextAction: (Bool, PresentationThemeReference, ThemeSettingsColorOption?, ASDisplayNode, ContextGesture?) -> Void
    
    init(
        context: AccountContext,
        selectTheme: @escaping (PresentationThemeReference) -> Void,
        openStylePresetOptions: @escaping () -> Void,
        openTabsSettings: @escaping () -> Void,
        openThemeSettings: @escaping () -> Void,
        openWallpaperSettings: @escaping () -> Void,
        openNameColorSettings: @escaping () -> Void,
        selectAccentColor: @escaping (PresentationThemeAccentColor?) -> Void,
        openAccentColorPicker: @escaping (PresentationThemeReference, Bool) -> Void,
        toggleNightTheme: @escaping (Bool) -> Void,
        openAutoNightTheme: @escaping () -> Void,
        openTextSize: @escaping () -> Void,
        openBubbleSettings: @escaping () -> Void,
        openPowerSavingSettings: @escaping () -> Void,
        openStickersAndEmoji: @escaping () -> Void,
        toggleSendWithCmdEnter: @escaping (Bool) -> Void,
        toggleShowNextMediaOnTap: @escaping (Bool) -> Void,
        selectAppIcon: @escaping (PresentationAppIcon) -> Void,
        editTheme: @escaping (PresentationCloudTheme) -> Void,
        themeContextAction: @escaping (Bool, PresentationThemeReference, ASDisplayNode, ContextGesture?) -> Void,
        colorContextAction: @escaping (Bool, PresentationThemeReference, ThemeSettingsColorOption?, ASDisplayNode, ContextGesture?) -> Void
    ) {
        self.context = context
        self.selectTheme = selectTheme
        self.openStylePresetOptions = openStylePresetOptions
        self.openTabsSettings = openTabsSettings
        self.openThemeSettings = openThemeSettings
        self.openWallpaperSettings = openWallpaperSettings
        self.openNameColorSettings = openNameColorSettings
        self.selectAccentColor = selectAccentColor
        self.openAccentColorPicker = openAccentColorPicker
        self.toggleNightTheme = toggleNightTheme
        self.openAutoNightTheme = openAutoNightTheme
        self.openTextSize = openTextSize
        self.openBubbleSettings = openBubbleSettings
        self.openPowerSavingSettings = openPowerSavingSettings
        self.openStickersAndEmoji = openStickersAndEmoji
        self.toggleSendWithCmdEnter = toggleSendWithCmdEnter
        self.toggleShowNextMediaOnTap = toggleShowNextMediaOnTap
        self.selectAppIcon = selectAppIcon
        self.editTheme = editTheme
        self.themeContextAction = themeContextAction
        self.colorContextAction = colorContextAction
    }
}

private enum ThemeSettingsControllerSection: Int32 {
    case chatPreview
    case nightMode
    case message
    case icon
    case powerSaving
    case other
}

public enum ThemeSettingsEntryTag: ItemListItemTag {
    case fontSize
    case theme
    case tint
    case accentColor
    case icon
    case stylePreset
    case tabs
    case powerSaving
    case stickersAndEmoji
    case animations
    case sendWithCmdEnter
    case tapForNextMedia
    case nightMode
    case edit
    
    public func isEqual(to other: ItemListItemTag) -> Bool {
        if let other = other as? ThemeSettingsEntryTag, self == other {
            return true
        } else {
            return false
        }
    }
}

private enum ThemeSettingsControllerEntry: ItemListNodeEntry {
    case themeListHeader(PresentationTheme, String)
    case chatPreview(PresentationTheme, TelegramWallpaper, PresentationFontSize, PresentationChatBubbleCorners, PresentationStrings, PresentationDateTimeFormat, PresentationPersonNameOrder, [ChatPreviewMessageItem])
    case themes(PresentationTheme, PresentationStrings, [PresentationThemeReference], PresentationThemeReference, Bool, [String: [StickerPackItem]], [Int64: PresentationThemeAccentColor], [Int64: TelegramWallpaper])
    case chatTheme(PresentationTheme, String)
    case wallpaper(PresentationTheme, String)
    case nameColor(PresentationTheme, String, String, PeerNameColors.Colors?, PeerNameColors.Colors?)
    case autoNight(PresentationTheme, String, Bool, Bool)
    case autoNightTheme(PresentationTheme, String, String)
    case textSize(PresentationTheme, String, String)
    case bubbleSettings(PresentationTheme, String, String)
    case iconHeader(PresentationTheme, String)
    case iconItem(PresentationTheme, PresentationStrings, [PresentationAppIcon], Bool, String?)
    case powerSaving
    case stickersAndEmoji
    case otherHeader(PresentationTheme, String)
    case stylePreset(PresentationTheme, String, String)
    case tabs(PresentationTheme, String, String)
    case sendWithCmdEnter(PresentationTheme, String, Bool)
    case showNextMediaOnTap(PresentationTheme, String, Bool)
    case showNextMediaOnTapInfo(PresentationTheme, String)
    
    var section: ItemListSectionId {
        switch self {
        case .themeListHeader, .chatPreview, .themes, .chatTheme, .wallpaper, .nameColor:
                return ThemeSettingsControllerSection.chatPreview.rawValue
            case .autoNight, .autoNightTheme:
                return ThemeSettingsControllerSection.nightMode.rawValue
            case .textSize, .bubbleSettings:
                return ThemeSettingsControllerSection.message.rawValue
            case .iconHeader, .iconItem:
                return ThemeSettingsControllerSection.icon.rawValue
            case .powerSaving, .stickersAndEmoji:
                return ThemeSettingsControllerSection.message.rawValue
            case .otherHeader, .stylePreset, .tabs, .sendWithCmdEnter, .showNextMediaOnTap, .showNextMediaOnTapInfo:
                return ThemeSettingsControllerSection.other.rawValue
        }
    }
    
    var stableId: Int32 {
        switch self {
        case .themeListHeader:
            return 0
        case .chatPreview:
            return 1
        case .themes:
            return 2
        case .chatTheme:
            return 3
        case .wallpaper:
            return 4
        case .nameColor:
            return 5
        case .autoNight:
            return 6
        case .autoNightTheme:
            return 7
        case .textSize:
            return 8
        case .bubbleSettings:
            return 9
        case .powerSaving:
            return 10
        case .stickersAndEmoji:
            return 11
        case .iconHeader:
            return 12
        case .iconItem:
            return 13
        case .otherHeader:
            return 14
        case .stylePreset:
            return 15
        case .tabs:
            return 16
        case .sendWithCmdEnter:
            return 17
        case .showNextMediaOnTap:
            return 18
        case .showNextMediaOnTapInfo:
            return 19
        }
    }
    
    static func ==(lhs: ThemeSettingsControllerEntry, rhs: ThemeSettingsControllerEntry) -> Bool {
        switch lhs {
            case let .chatPreview(lhsTheme, lhsWallpaper, lhsFontSize, lhsChatBubbleCorners, lhsStrings, lhsTimeFormat, lhsNameOrder, lhsItems):
                if case let .chatPreview(rhsTheme, rhsWallpaper, rhsFontSize, rhsChatBubbleCorners, rhsStrings, rhsTimeFormat, rhsNameOrder, rhsItems) = rhs, lhsTheme === rhsTheme, lhsWallpaper == rhsWallpaper, lhsFontSize == rhsFontSize, lhsChatBubbleCorners == rhsChatBubbleCorners, lhsStrings === rhsStrings, lhsTimeFormat == rhsTimeFormat, lhsNameOrder == rhsNameOrder, lhsItems == rhsItems {
                    return true
                } else {
                    return false
                }
            case let .themes(lhsTheme, lhsStrings, lhsThemes, lhsCurrentTheme, lhsNightMode, lhsAnimatedEmojiStickers, lhsThemeAccentColors, lhsThemeSpecificChatWallpapers):
                if case let .themes(rhsTheme, rhsStrings, rhsThemes, rhsCurrentTheme, rhsNightMode, rhsAnimatedEmojiStickers, rhsThemeAccentColors, rhsThemeSpecificChatWallpapers) = rhs, lhsTheme === rhsTheme, lhsStrings === rhsStrings, lhsThemes == rhsThemes, lhsCurrentTheme == rhsCurrentTheme, lhsNightMode == rhsNightMode, lhsAnimatedEmojiStickers == rhsAnimatedEmojiStickers, lhsThemeAccentColors == rhsThemeAccentColors, lhsThemeSpecificChatWallpapers == rhsThemeSpecificChatWallpapers {
                    return true
                } else {
                    return false
                }
            case let .chatTheme(lhsTheme, lhsText):
                if case let .chatTheme(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                    return true
                } else {
                    return false
                }
            case let .wallpaper(lhsTheme, lhsText):
                if case let .wallpaper(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                    return true
                } else {
                    return false
                }
            case let .nameColor(lhsTheme, lhsText, lhsName, lhsNameColor, lhsProfileColor):
                if case let .nameColor(rhsTheme, rhsText, rhsName, rhsNameColor, rhsProfileColor) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsName == rhsName, lhsNameColor == rhsNameColor, lhsProfileColor == rhsProfileColor {
                    return true
                } else {
                    return false
                }
            case let .autoNight(lhsTheme, lhsText, lhsValue, lhsEnabled):
                if case let .autoNight(rhsTheme, rhsText, rhsValue, rhsEnabled) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsValue == rhsValue, lhsEnabled == rhsEnabled {
                    return true
                } else {
                    return false
                }
            case let .autoNightTheme(lhsTheme, lhsText, lhsValue):
                if case let .autoNightTheme(rhsTheme, rhsText, rhsValue) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case let .textSize(lhsTheme, lhsText, lhsValue):
                if case let .textSize(rhsTheme, rhsText, rhsValue) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case let .bubbleSettings(lhsTheme, lhsText, lhsValue):
                if case let .bubbleSettings(rhsTheme, rhsText, rhsValue) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case let .themeListHeader(lhsTheme, lhsText):
                if case let .themeListHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                    return true
                } else {
                    return false
                }
            case let .iconHeader(lhsTheme, lhsText):
                if case let .iconHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                    return true
                } else {
                    return false
                }
            case let .iconItem(lhsTheme, lhsStrings, lhsIcons, lhsIsPremium, lhsValue):
                if case let .iconItem(rhsTheme, rhsStrings, rhsIcons, rhsIsPremium, rhsValue) = rhs, lhsTheme === rhsTheme, lhsStrings === rhsStrings, lhsIcons == rhsIcons, lhsIsPremium == rhsIsPremium, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case .powerSaving:
                if case .powerSaving = rhs {
                    return true
                } else {
                    return false
                }
            case .stickersAndEmoji:
                if case .stickersAndEmoji = rhs {
                    return true
                } else {
                    return false
                }
            case let .otherHeader(lhsTheme, lhsText):
                if case let .otherHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                    return true
                } else {
                    return false
                }
            case let .stylePreset(lhsTheme, lhsTitle, lhsValue):
                if case let .stylePreset(rhsTheme, rhsTitle, rhsValue) = rhs, lhsTheme === rhsTheme, lhsTitle == rhsTitle, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case let .tabs(lhsTheme, lhsTitle, lhsValue):
                if case let .tabs(rhsTheme, rhsTitle, rhsValue) = rhs, lhsTheme === rhsTheme, lhsTitle == rhsTitle, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case let .sendWithCmdEnter(lhsTheme, lhsTitle, lhsValue):
                if case let .sendWithCmdEnter(rhsTheme, rhsTitle, rhsValue) = rhs, lhsTheme === rhsTheme, lhsTitle == rhsTitle, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case let .showNextMediaOnTap(lhsTheme, lhsTitle, lhsValue):
                if case let .showNextMediaOnTap(rhsTheme, rhsTitle, rhsValue) = rhs, lhsTheme === rhsTheme, lhsTitle == rhsTitle, lhsValue == rhsValue {
                    return true
                } else {
                    return false
                }
            case let .showNextMediaOnTapInfo(lhsTheme, lhsText):
                if case let .showNextMediaOnTapInfo(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                    return true
                } else {
                    return false
                }
        }
    }
    
    static func <(lhs: ThemeSettingsControllerEntry, rhs: ThemeSettingsControllerEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! ThemeSettingsControllerArguments
        switch self {
            case let .chatPreview(theme, wallpaper, fontSize, chatBubbleCorners, strings, dateTimeFormat, nameDisplayOrder, items):
                return ThemeSettingsChatPreviewItem(context: arguments.context, systemStyle: .glass, theme: theme, componentTheme: theme, strings: strings, sectionId: self.section, fontSize: fontSize, chatBubbleCorners: chatBubbleCorners, wallpaper: wallpaper, dateTimeFormat: dateTimeFormat, nameDisplayOrder: nameDisplayOrder, messageItems: items)
            case let .themes(theme, strings, chatThemes, currentTheme, nightMode, animatedEmojiStickers, themeSpecificAccentColors, themeSpecificChatWallpapers):
                return ThemeCarouselThemeItem(context: arguments.context, theme: theme, strings: strings, sectionId: self.section, themes: chatThemes, hasNoTheme: false, animatedEmojiStickers: animatedEmojiStickers, themeSpecificAccentColors: themeSpecificAccentColors, themeSpecificChatWallpapers: themeSpecificChatWallpapers, nightMode: nightMode, currentTheme: currentTheme, updatedTheme: { theme in
                    if let theme {
                        arguments.selectTheme(theme)
                    }
                }, contextAction: { theme, node, gesture in
                    arguments.themeContextAction(false, theme, node, gesture)
                }, tag: ThemeSettingsEntryTag.theme)
            case let .chatTheme(_, text):
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: text, label: "", sectionId: self.section, style: .blocks, action: {
                    arguments.openThemeSettings()
                })
            case let .wallpaper(_, text):
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: text, label: "", sectionId: self.section, style: .blocks, action: {
                    arguments.openWallpaperSettings()
                })
            case let .nameColor(_, text, _, nameColor, profileColor):
                var colors: [PeerNameColors.Colors] = []
                if let nameColor {
                    colors.append(nameColor)
                }
                if let profileColor {
                    colors.append(profileColor)
                }
            
                let colorImage = generateSettingsMenuPeerColorsLabelIcon(colors: colors)
            
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: text, label: "", labelStyle: .image(image: colorImage, size: colorImage.size), sectionId: self.section, style: .blocks, action: {
                    arguments.openNameColorSettings()
                })
            case let .autoNight(_, title, value, enabled):
                return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, enabled: enabled, sectionId: self.section, style: .blocks, updated: { value in
                    arguments.toggleNightTheme(value)
                }, tag: ThemeSettingsEntryTag.nightMode)
            case let .autoNightTheme(_, text, value):
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: text, label: value, labelStyle: .text, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                    arguments.openAutoNightTheme()
                })
            case let .textSize(_, text, value):
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: text, label: value, labelStyle: .text, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                    arguments.openTextSize()
                })
            case let .bubbleSettings(_, text, value):
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: text, label: value, labelStyle: .text, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                    arguments.openBubbleSettings()
                })
            case let .themeListHeader(_, text):
                return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
            case let .iconHeader(_, text):
                return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
            case let .iconItem(theme, strings, icons, isPremium, value):
                return ThemeSettingsAppIconItem(theme: theme, strings: strings, systemStyle: .glass, sectionId: self.section, icons: icons, isPremium: isPremium, currentIconName: value, updated: { icon in
                    arguments.selectAppIcon(icon)
                }, tag: ThemeSettingsEntryTag.icon)
            case .powerSaving:
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: presentationData.strings.AppearanceSettings_Animations, label: "", labelStyle: .text, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                    arguments.openPowerSavingSettings()
                })
            case .stickersAndEmoji:
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: presentationData.strings.ChatSettings_StickersAndReactions, label: "", labelStyle: .text, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                    arguments.openStickersAndEmoji()
                })
            case let .otherHeader(_, text):
                return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
            case let .stylePreset(_, title, value):
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: title, label: value, labelStyle: .text, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                    arguments.openStylePresetOptions()
                }, tag: ThemeSettingsEntryTag.stylePreset)
            case let .tabs(_, title, value):
                return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: title, label: value, labelStyle: .text, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                    arguments.openTabsSettings()
                }, tag: ThemeSettingsEntryTag.tabs)
            case let .sendWithCmdEnter(_, title, value):
                return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, sectionId: self.section, style: .blocks, updated: { value in
                    arguments.toggleSendWithCmdEnter(value)
                }, tag: ThemeSettingsEntryTag.sendWithCmdEnter)
            case let .showNextMediaOnTap(_, title, value):
                return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, sectionId: self.section, style: .blocks, updated: { value in
                    arguments.toggleShowNextMediaOnTap(value)
                }, tag: ThemeSettingsEntryTag.tapForNextMedia)
            case let .showNextMediaOnTapInfo(_, text):
                return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

private func themeSettingsControllerEntries(
    presentationData: PresentationData,
    presentationThemeSettings: PresentationThemeSettings,
    appearancePreset: TelegramAppearancePreset,
    rootTabSettings: TelegramRootTabSettings,
    chatSettings: ChatSettings,
    mediaSettings: MediaDisplaySettings,
    themeReference: PresentationThemeReference,
    availableThemes: [PresentationThemeReference],
    availableAppIcons: [PresentationAppIcon],
    currentAppIconName: String?,
    isPremium: Bool,
    chatThemes: [PresentationThemeReference],
    animatedEmojiStickers: [String: [StickerPackItem]],
    accountPeer: EnginePeer?,
    nameColors: PeerNameColors
) -> [ThemeSettingsControllerEntry] {
    var entries: [ThemeSettingsControllerEntry] = []
    
    let strings = presentationData.strings
    let title = presentationData.autoNightModeTriggered ? strings.Appearance_ColorThemeNight.uppercased() : strings.Appearance_ColorTheme.uppercased()
    entries.append(.themeListHeader(presentationData.theme, title))
    
    let nameColor: PeerColor
    let profileColor: PeerNameColor?
    var authorName = presentationData.strings.Appearance_PreviewReplyAuthor
    if let accountPeer {
        nameColor = accountPeer.nameColor ?? .preset(.blue)
        if accountPeer._asPeer().hasCustomNameColor {
            authorName = accountPeer.displayTitle(strings: strings, displayOrder: presentationData.nameDisplayOrder)
        }
        profileColor = accountPeer.effectiveProfileColor
    } else {
        nameColor = .preset(.blue)
        profileColor = nil
    }
    
    entries.append(.chatPreview(presentationData.theme, presentationData.chatWallpaper, presentationData.chatFontSize, presentationData.chatBubbleCorners, presentationData.strings, presentationData.dateTimeFormat, presentationData.nameDisplayOrder, [ChatPreviewMessageItem(outgoing: false, reply: (authorName, presentationData.strings.Appearance_PreviewReplyText), text: presentationData.strings.Appearance_PreviewIncomingText, nameColor: nameColor, backgroundEmojiId: accountPeer?.backgroundEmojiId), ChatPreviewMessageItem(outgoing: true, reply: nil, text: presentationData.strings.Appearance_PreviewOutgoingText, nameColor: .preset(.blue), backgroundEmojiId: nil)]))
    
    entries.append(.themes(presentationData.theme, presentationData.strings, chatThemes, themeReference, presentationThemeSettings.automaticThemeSwitchSetting.force || presentationData.autoNightModeTriggered, animatedEmojiStickers, presentationThemeSettings.themeSpecificAccentColors, presentationThemeSettings.themeSpecificChatWallpapers))
    entries.append(.chatTheme(presentationData.theme, strings.Settings_ChatThemes))
    entries.append(.wallpaper(presentationData.theme, strings.Settings_ChatBackground))
    
    let colors: PeerNameColors.Colors
    switch nameColor {
    case let .preset(nameColor):
        colors = nameColors.get(nameColor, dark: presentationData.theme.overallDarkAppearance)
    case let .collectible(collectibleColor):
        colors = collectibleColor.peerNameColors(dark: presentationData.theme.overallDarkAppearance)
    }
    let profileColors = profileColor.flatMap { nameColors.getProfile($0, dark: presentationData.theme.overallDarkAppearance, subject: .palette) }
    entries.append(.nameColor(presentationData.theme, presentationData.strings.Settings_YourColor, accountPeer?.compactDisplayTitle ?? "", colors, profileColors))
    
    entries.append(.autoNight(presentationData.theme, strings.Appearance_NightTheme, presentationThemeSettings.automaticThemeSwitchSetting.force, !presentationData.autoNightModeTriggered || presentationThemeSettings.automaticThemeSwitchSetting.force))
    let autoNightMode: String
    switch presentationThemeSettings.automaticThemeSwitchSetting.trigger {
        case .system:
            if #available(iOSApplicationExtension 13.0, iOS 13.0, *) {
                autoNightMode = strings.AutoNightTheme_System
            } else {
                autoNightMode = strings.AutoNightTheme_Disabled
            }
        case .explicitNone:
            autoNightMode = strings.AutoNightTheme_Disabled
        case .timeBased:
            autoNightMode = strings.AutoNightTheme_Scheduled
        case .brightness:
            autoNightMode = strings.AutoNightTheme_Automatic
    }
    entries.append(.autoNightTheme(presentationData.theme, strings.Appearance_AutoNightTheme, autoNightMode))
    
    let textSizeValue: String
    if presentationThemeSettings.useSystemFont {
        textSizeValue = strings.Appearance_TextSize_Automatic
    } else {
        if presentationThemeSettings.fontSize.baseDisplaySize == presentationThemeSettings.listsFontSize.baseDisplaySize {
            textSizeValue = "\(Int(presentationThemeSettings.fontSize.baseDisplaySize))pt"
        } else {
            textSizeValue = "\(Int(presentationThemeSettings.fontSize.baseDisplaySize))pt / \(Int(presentationThemeSettings.listsFontSize.baseDisplaySize))pt"
        }
    }
    entries.append(.textSize(presentationData.theme, strings.Appearance_TextSizeSetting, textSizeValue))
    entries.append(.bubbleSettings(presentationData.theme, strings.Appearance_BubbleCornersSetting, ""))
    entries.append(.powerSaving)
    entries.append(.stickersAndEmoji)
    
    if !availableAppIcons.isEmpty {
        entries.append(.iconHeader(presentationData.theme, strings.Appearance_AppIcon.uppercased()))
        entries.append(.iconItem(presentationData.theme, presentationData.strings, availableAppIcons, isPremium, currentAppIconName))
    }
    
    entries.append(.otherHeader(presentationData.theme, strings.Appearance_Other.uppercased()))
    entries.append(.stylePreset(presentationData.theme, localizedAppearanceStylePresetTitle(strings: strings), localizedAppearancePresetTitle(appearancePreset, strings: strings)))
    entries.append(.tabs(presentationData.theme, strings.PeerInfo_Topics_Tabs, localizedRootTabsSummary(visibleCount: TelegramRootTab.sanitizedVisibleTabs(rootTabSettings.visibleTabs).count, strings: strings)))
    if DeviceModel.current.isIpad {
        entries.append(.sendWithCmdEnter(presentationData.theme, strings.Appearance_SendWithCmdEnter, chatSettings.sendWithCmdEnter))
    }
    entries.append(.showNextMediaOnTap(presentationData.theme, strings.Appearance_ShowNextMediaOnTap, mediaSettings.showNextMediaOnTap))
    entries.append(.showNextMediaOnTapInfo(presentationData.theme, strings.Appearance_ShowNextMediaOnTapInfo))
    
    return entries
}

public protocol ThemeSettingsController {
    
}

private final class ThemeSettingsControllerImpl: ItemListController, ThemeSettingsController {
}

private enum AppearancePresetThemeVariant {
    case light
    case dark
}

private struct AppearancePresetPalette {
    let title: String
    let referenceTheme: PresentationBuiltinThemeReference
    let accent: UIColor
    let accentSoft: UIColor
    let canvasTop: UIColor
    let canvasMid: UIColor
    let canvasBottom: UIColor
    let primaryText: UIColor
    let secondaryText: UIColor
    let separator: UIColor
    let plainBackground: UIColor
    let blocksBackground: UIColor
    let itemBackground: UIColor
    let surfaceSecondary: UIColor
    let highlightedBackground: UIColor
    let inputBackground: UIColor
    let outgoingBubbleColors: [UInt32]
}

private extension UIColor {
    convenience init(themeRgb: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((themeRgb >> 16) & 0xff) / 255.0,
            green: CGFloat((themeRgb >> 8) & 0xff) / 255.0,
            blue: CGFloat(themeRgb & 0xff) / 255.0,
            alpha: alpha
        )
    }
}

private func paperAppearancePalette(strings: PresentationStrings, variant: AppearancePresetThemeVariant) -> AppearancePresetPalette {
    switch variant {
    case .light:
        return AppearancePresetPalette(
            title: localizedAppearancePresetTitle(.paper, strings: strings),
            referenceTheme: .dayClassic,
            accent: UIColor(themeRgb: 0x63788f),
            accentSoft: UIColor(themeRgb: 0xa2afb8),
            canvasTop: UIColor(themeRgb: 0xf7f2e8),
            canvasMid: UIColor(themeRgb: 0xf2ede3),
            canvasBottom: UIColor(themeRgb: 0xebe3d6),
            primaryText: UIColor(themeRgb: 0x302b26),
            secondaryText: UIColor(themeRgb: 0x6d6659),
            separator: UIColor(themeRgb: 0xc7bcad),
            plainBackground: UIColor(themeRgb: 0xf7f2e8),
            blocksBackground: UIColor(themeRgb: 0xf2ede3),
            itemBackground: UIColor(themeRgb: 0xfaf7f0),
            surfaceSecondary: UIColor(themeRgb: 0xf5efe6),
            highlightedBackground: UIColor(themeRgb: 0xefe7db),
            inputBackground: UIColor(themeRgb: 0xf2ede3),
            outgoingBubbleColors: [0xdbe4eb, 0xcdd9e0]
        )
    case .dark:
        return AppearancePresetPalette(
            title: "\(localizedAppearancePresetTitle(.paper, strings: strings)) (Dark)",
            referenceTheme: .night,
            accent: UIColor(themeRgb: 0x9ca9b6),
            accentSoft: UIColor(themeRgb: 0x697785),
            canvasTop: UIColor(themeRgb: 0x26231f),
            canvasMid: UIColor(themeRgb: 0x1f1c19),
            canvasBottom: UIColor(themeRgb: 0x1a1714),
            primaryText: UIColor(themeRgb: 0xe8e0d1),
            secondaryText: UIColor(themeRgb: 0xb8ad9c),
            separator: UIColor(themeRgb: 0x5c544a),
            plainBackground: UIColor(themeRgb: 0x1f1c19),
            blocksBackground: UIColor(themeRgb: 0x1c1916),
            itemBackground: UIColor(themeRgb: 0x2e2924),
            surfaceSecondary: UIColor(themeRgb: 0x36302b),
            highlightedBackground: UIColor(themeRgb: 0x433b33),
            inputBackground: UIColor(themeRgb: 0x2b2621),
            outgoingBubbleColors: [0x5d6a78, 0x4d5a67]
        )
    }
}

private func appearancePresetLocalThemeFileId(preset: TelegramAppearancePreset, variant: AppearancePresetThemeVariant) -> Int64 {
    switch (preset, variant) {
    case (.paper, .light):
        return 9_000_501
    case (.paper, .dark):
        return 9_000_502
    case (.blackGold, .light):
        return 9_000_503
    case (.blackGold, .dark):
        return 9_000_504
    case (.default, .light):
        return 9_000_505
    case (.default, .dark):
        return 9_000_506
    }
}

private func makePaperPresentationTheme(context: AccountContext, variant: AppearancePresetThemeVariant) -> PresentationTheme? {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    let palette = paperAppearancePalette(strings: strings, variant: variant)
    let baseReference: PresentationThemeReference = .builtin(palette.referenceTheme)

    guard let baseTheme = makePresentationTheme(
        mediaBox: context.sharedContext.accountManager.mediaBox,
        themeReference: baseReference,
        preview: false
    ) else {
        return nil
    }

    let wallpaper = TelegramWallpaper.gradient(
        TelegramWallpaper.Gradient(
            id: nil,
            colors: [palette.canvasTop.rgb, palette.canvasBottom.rgb],
            settings: WallpaperSettings()
        )
    )

    let theme: PresentationTheme
    switch variant {
    case .light:
        theme = customizeDefaultDayTheme(
            theme: baseTheme,
            editing: true,
            title: palette.title,
            accentColor: palette.accent,
            outgoingAccentColor: nil,
            backgroundColors: [palette.canvasTop.rgb, palette.canvasBottom.rgb],
            bubbleColors: palette.outgoingBubbleColors,
            animateBubbleColors: false,
            wallpaper: wallpaper,
            serviceBackgroundColor: palette.canvasMid.withAlphaComponent(0.84)
        ).withUpdated(referenceTheme: palette.referenceTheme)
    case .dark:
        theme = customizeDefaultDarkPresentationTheme(
            theme: baseTheme,
            editing: true,
            title: palette.title,
            accentColor: palette.accent,
            backgroundColors: [palette.canvasTop.rgb, palette.canvasBottom.rgb],
            bubbleColors: palette.outgoingBubbleColors,
            animateBubbleColors: false,
            wallpaper: wallpaper,
            baseColor: .gray
        ).withUpdated(referenceTheme: palette.referenceTheme)
    }

    let tabBar = theme.rootController.tabBar.withUpdated(
        backgroundColor: palette.itemBackground,
        separatorColor: palette.separator.withAlphaComponent(0.9),
        iconColor: palette.secondaryText,
        selectedIconColor: palette.accent,
        textColor: palette.secondaryText,
        selectedTextColor: palette.accent,
        badgeBackgroundColor: palette.accent,
        badgeStrokeColor: palette.accent,
        badgeTextColor: palette.itemBackground
    )
    let navigationBar = theme.rootController.navigationBar.withUpdated(
        buttonColor: palette.accent,
        disabledButtonColor: palette.secondaryText.withAlphaComponent(0.65),
        primaryTextColor: palette.primaryText,
        secondaryTextColor: palette.secondaryText,
        controlColor: palette.secondaryText,
        accentTextColor: palette.accent,
        blurredBackgroundColor: palette.itemBackground.withAlphaComponent(0.92),
        opaqueBackgroundColor: palette.itemBackground,
        separatorColor: palette.separator.withAlphaComponent(0.85),
        badgeBackgroundColor: palette.accent,
        badgeStrokeColor: palette.accent,
        badgeTextColor: palette.itemBackground,
        segmentedBackgroundColor: palette.surfaceSecondary,
        segmentedForegroundColor: palette.itemBackground,
        segmentedTextColor: palette.primaryText,
        segmentedDividerColor: palette.separator.withAlphaComponent(0.8),
        clearButtonBackgroundColor: palette.surfaceSecondary,
        clearButtonForegroundColor: palette.primaryText
    )
    let navigationSearchBar = theme.rootController.navigationSearchBar.withUpdated(
        backgroundColor: palette.blocksBackground,
        accentColor: palette.accent,
        inputFillColor: palette.inputBackground,
        inputTextColor: palette.primaryText,
        inputPlaceholderTextColor: palette.secondaryText,
        inputIconColor: palette.secondaryText,
        inputClearButtonColor: palette.secondaryText,
        separatorColor: palette.separator.withAlphaComponent(0.75)
    )
    let rootController = theme.rootController.withUpdated(
        statusBarStyle: variant == .light ? .black : .white,
        tabBar: tabBar,
        navigationBar: navigationBar,
        navigationSearchBar: navigationSearchBar
    )

    let listSwitchColors = theme.list.itemSwitchColors.withUpdated(
        frameColor: palette.separator.withAlphaComponent(0.95),
        handleColor: palette.itemBackground,
        contentColor: palette.itemBackground,
        positiveColor: palette.accent,
        negativeColor: palette.separator.withAlphaComponent(0.7)
    )
    let listCheckColors = theme.list.itemCheckColors.withUpdated(
        fillColor: palette.accent,
        strokeColor: palette.accent,
        foregroundColor: palette.itemBackground
    )
    let listDisclosureActions = theme.list.itemDisclosureActions.withUpdated(
        accent: theme.list.itemDisclosureActions.accent.withUpdated(
            fillColor: palette.accent,
            foregroundColor: palette.itemBackground
        )
    )
    let freeInputField = theme.list.freeInputField.withUpdated(
        backgroundColor: palette.inputBackground,
        strokeColor: palette.separator.withAlphaComponent(0.82),
        placeholderColor: palette.secondaryText,
        primaryColor: palette.primaryText,
        controlColor: palette.secondaryText
    )
    let itemInputField = theme.list.itemInputField.withUpdated(
        backgroundColor: palette.inputBackground,
        strokeColor: palette.separator.withAlphaComponent(0.82),
        placeholderColor: palette.secondaryText,
        primaryColor: palette.primaryText,
        controlColor: palette.secondaryText
    )
    let list = theme.list.withUpdated(
        blocksBackgroundColor: palette.blocksBackground,
        modalBlocksBackgroundColor: palette.blocksBackground,
        plainBackgroundColor: palette.plainBackground,
        modalPlainBackgroundColor: palette.plainBackground,
        itemPrimaryTextColor: palette.primaryText,
        itemSecondaryTextColor: palette.secondaryText,
        itemDisabledTextColor: palette.secondaryText.withAlphaComponent(0.6),
        itemAccentColor: palette.accent,
        itemHighlightedColor: palette.accent,
        itemPlaceholderTextColor: palette.secondaryText.withAlphaComponent(0.85),
        itemBlocksBackgroundColor: palette.itemBackground,
        itemModalBlocksBackgroundColor: palette.itemBackground,
        itemHighlightedBackgroundColor: palette.highlightedBackground,
        itemBlocksSeparatorColor: palette.separator.withAlphaComponent(0.8),
        itemPlainSeparatorColor: palette.separator.withAlphaComponent(0.75),
        disclosureArrowColor: palette.secondaryText,
        sectionHeaderTextColor: palette.secondaryText,
        freeTextColor: palette.secondaryText,
        freeMonoIconColor: palette.secondaryText,
        itemSwitchColors: listSwitchColors,
        itemDisclosureActions: listDisclosureActions,
        itemCheckColors: listCheckColors,
        controlSecondaryColor: palette.secondaryText,
        freeInputField: freeInputField,
        freePlainInputField: freeInputField,
        mediaPlaceholderColor: palette.surfaceSecondary,
        scrollIndicatorColor: palette.secondaryText.withAlphaComponent(0.3),
        pageIndicatorInactiveColor: palette.separator.withAlphaComponent(0.5),
        inputClearButtonColor: palette.secondaryText,
        itemBarChart: theme.list.itemBarChart.withUpdated(
            color1: palette.accent,
            color2: palette.accentSoft,
            color3: palette.secondaryText
        ),
        itemInputField: itemInputField
    )

    let storyGradient = PresentationThemeGradientColors(topColor: palette.accent, bottomColor: palette.accentSoft)
    let chatList = theme.chatList.withUpdated(
        backgroundColor: palette.plainBackground,
        itemSeparatorColor: palette.separator.withAlphaComponent(0.72),
        itemBackgroundColor: palette.itemBackground,
        pinnedItemBackgroundColor: palette.itemBackground,
        itemHighlightedBackgroundColor: palette.highlightedBackground,
        pinnedItemHighlightedBackgroundColor: palette.highlightedBackground,
        itemSelectedBackgroundColor: palette.highlightedBackground,
        titleColor: palette.primaryText,
        dateTextColor: palette.secondaryText,
        authorNameColor: palette.accent,
        messageTextColor: palette.secondaryText,
        messageHighlightedTextColor: palette.primaryText,
        messageDraftTextColor: palette.accent,
        checkmarkColor: palette.accent,
        pendingIndicatorColor: palette.secondaryText,
        muteIconColor: palette.secondaryText,
        unreadBadgeActiveBackgroundColor: palette.accent,
        unreadBadgeActiveTextColor: palette.itemBackground,
        reactionBadgeActiveBackgroundColor: palette.accent,
        pinnedBadgeColor: palette.secondaryText,
        pinnedSearchBarColor: palette.inputBackground,
        regularSearchBarColor: palette.inputBackground,
        sectionHeaderFillColor: palette.surfaceSecondary,
        sectionHeaderTextColor: palette.secondaryText,
        verifiedIconFillColor: palette.accent,
        verifiedIconForegroundColor: palette.itemBackground,
        secretIconColor: palette.accent,
        onlineDotColor: palette.accent,
        storyUnseenColors: storyGradient,
        storyUnseenPrivateColors: storyGradient,
        storySeenColors: PresentationThemeGradientColors(
            topColor: palette.separator.withAlphaComponent(0.95),
            bottomColor: palette.separator.withAlphaComponent(0.75)
        )
    )

    let chatInputPanel = theme.chat.inputPanel.withUpdated(
        panelBackgroundColor: palette.itemBackground,
        panelBackgroundColorNoWallpaper: palette.itemBackground,
        panelSeparatorColor: palette.separator.withAlphaComponent(0.85),
        panelControlAccentColor: palette.accent,
        panelControlColor: palette.secondaryText,
        panelControlDisabledColor: palette.secondaryText.withAlphaComponent(0.6),
        inputBackgroundColor: palette.inputBackground,
        inputStrokeColor: palette.separator.withAlphaComponent(0.82),
        inputPlaceholderColor: palette.secondaryText,
        inputTextColor: palette.primaryText,
        inputControlColor: palette.secondaryText,
        actionControlFillColor: palette.accent,
        actionControlForegroundColor: palette.itemBackground,
        primaryTextColor: palette.primaryText,
        secondaryTextColor: palette.secondaryText,
        mediaRecordingDotColor: palette.accent,
        mediaRecordingControl: theme.chat.inputPanel.mediaRecordingControl.withUpdated(
            buttonColor: palette.accent,
            micLevelColor: palette.accent.withAlphaComponent(0.2),
            activeIconColor: palette.itemBackground
        )
    )
    let chatHistoryNavigation = theme.chat.historyNavigation.withUpdated(
        fillColor: palette.itemBackground,
        strokeColor: palette.separator.withAlphaComponent(0.82),
        foregroundColor: palette.primaryText,
        badgeBackgroundColor: palette.accent,
        badgeStrokeColor: palette.accent,
        badgeTextColor: palette.itemBackground
    )
    let chat = theme.chat.withUpdated(
        defaultWallpaper: wallpaper,
        inputPanel: chatInputPanel,
        historyNavigation: chatHistoryNavigation
    )

    let actionSheet = theme.actionSheet.withUpdated(
        opaqueItemBackgroundColor: palette.itemBackground,
        itemBackgroundColor: palette.itemBackground.withAlphaComponent(0.94),
        opaqueItemHighlightedBackgroundColor: palette.highlightedBackground,
        itemHighlightedBackgroundColor: palette.highlightedBackground.withAlphaComponent(0.9),
        opaqueItemSeparatorColor: palette.separator.withAlphaComponent(0.75),
        standardActionTextColor: palette.accent,
        primaryTextColor: palette.primaryText,
        secondaryTextColor: palette.secondaryText,
        controlAccentColor: palette.accent,
        inputBackgroundColor: palette.inputBackground,
        inputHollowBackgroundColor: palette.itemBackground,
        inputBorderColor: palette.separator.withAlphaComponent(0.82),
        inputPlaceholderColor: palette.secondaryText,
        inputTextColor: palette.primaryText,
        inputClearButtonColor: palette.secondaryText,
        checkContentColor: palette.itemBackground
    )
    let contextMenu = theme.contextMenu.withUpdated(
        backgroundColor: palette.itemBackground.withAlphaComponent(0.96),
        itemSeparatorColor: palette.separator.withAlphaComponent(0.72),
        sectionSeparatorColor: palette.separator.withAlphaComponent(0.82),
        itemHighlightedBackgroundColor: palette.highlightedBackground.withAlphaComponent(0.88),
        primaryColor: palette.primaryText,
        secondaryColor: palette.secondaryText
    )
    let inAppNotification = theme.inAppNotification.withUpdated(
        fillColor: palette.itemBackground,
        primaryTextColor: palette.primaryText,
        expandedNotification: theme.inAppNotification.expandedNotification.withUpdated(
            navigationBar: theme.inAppNotification.expandedNotification.navigationBar.withUpdated(
                backgroundColor: palette.itemBackground,
                primaryTextColor: palette.primaryText,
                controlColor: palette.secondaryText,
                separatorColor: palette.separator.withAlphaComponent(0.78)
            )
        )
    )
    let chart = theme.chart.withUpdated(
        labelsColor: palette.secondaryText.withAlphaComponent(0.72),
        helperLinesColor: palette.separator.withAlphaComponent(0.45),
        strongLinesColor: palette.separator.withAlphaComponent(0.55),
        barStrongLinesColor: palette.separator.withAlphaComponent(0.38),
        detailsTextColor: palette.primaryText,
        detailsArrowColor: palette.secondaryText,
        detailsViewColor: palette.itemBackground,
        rangeViewFrameColor: palette.separator.withAlphaComponent(0.74),
        rangeViewMarkerColor: palette.itemBackground
    )
    let intro = theme.intro.withUpdated(
        primaryTextColor: palette.primaryText,
        accentTextColor: palette.accent,
        disabledTextColor: palette.secondaryText,
        startButtonColor: palette.accent,
        dotColor: palette.accentSoft
    )
    let passcode = theme.passcode.withUpdated(
        backgroundColors: PresentationThemeGradientColors(topColor: palette.canvasTop, bottomColor: palette.canvasBottom),
        buttonColor: palette.accent
    )

    return PresentationTheme(
        name: .custom(palette.title),
        index: theme.index,
        referenceTheme: palette.referenceTheme,
        overallDarkAppearance: theme.overallDarkAppearance,
        intro: intro,
        passcode: passcode,
        rootController: rootController,
        list: list,
        chatList: chatList,
        chat: chat,
        actionSheet: actionSheet,
        contextMenu: contextMenu,
        inAppNotification: inAppNotification,
        chart: chart,
        preview: false
    )
}

private func storeLocalThemeReference(
    context: AccountContext,
    theme: PresentationTheme,
    title: String,
    fileId: Int64
) -> PresentationThemeReference? {
    guard let themeString = encodePresentationTheme(theme), let data = themeString.data(using: .utf8) else {
        return nil
    }

    let resource = LocalFileMediaResource(fileId: fileId)
    context.account.postbox.mediaBox.storeResourceData(resource.id, data: data, synchronous: true)
    context.sharedContext.accountManager.mediaBox.storeResourceData(resource.id, data: data, synchronous: true)

    return .local(PresentationLocalTheme(title: title, resource: resource, resolvedWallpaper: nil))
}

private func paperThemeReferences(context: AccountContext) -> (light: PresentationThemeReference, dark: PresentationThemeReference)? {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings

    guard
        let lightTheme = makePaperPresentationTheme(context: context, variant: .light),
        let darkTheme = makePaperPresentationTheme(context: context, variant: .dark),
        let lightReference = storeLocalThemeReference(
            context: context,
            theme: lightTheme,
            title: localizedAppearancePresetTitle(.paper, strings: strings),
            fileId: appearancePresetLocalThemeFileId(preset: .paper, variant: .light)
        ),
        let darkReference = storeLocalThemeReference(
            context: context,
            theme: darkTheme,
            title: "\(localizedAppearancePresetTitle(.paper, strings: strings)) (Dark)",
            fileId: appearancePresetLocalThemeFileId(preset: .paper, variant: .dark)
        )
    else {
        return nil
    }

    return (lightReference, darkReference)
}

private func themeAccentColorForAppearancePreset(_ preset: TelegramAppearancePreset) -> PresentationThemeAccentColor? {
    switch preset {
    case .default:
        return nil
    case .paper:
        return PresentationThemeAccentColor(index: 501, baseColor: .custom, accentColor: 0x63788f)
    case .blackGold:
        return PresentationThemeAccentColor(index: 502, baseColor: .custom, accentColor: 0xc5a047)
    }
}

private func applyAppearancePreset(context: AccountContext, to settings: PresentationThemeSettings, preset: TelegramAppearancePreset) -> PresentationThemeSettings {
    var updatedTheme = settings.theme
    var updatedAutomaticThemeSwitchSetting = settings.automaticThemeSwitchSetting
    var updatedThemePreferredBaseTheme = settings.themePreferredBaseTheme
    var updatedThemeSpecificAccentColors = settings.themeSpecificAccentColors

    switch preset {
    case .default:
        updatedTheme = PresentationThemeSettings.defaultSettings.theme
        updatedAutomaticThemeSwitchSetting.theme = PresentationThemeSettings.defaultSettings.automaticThemeSwitchSetting.theme
    case .paper:
        if let references = paperThemeReferences(context: context) {
            updatedTheme = references.light
            updatedAutomaticThemeSwitchSetting.theme = references.dark
            updatedThemePreferredBaseTheme[references.light.index] = .classic
            updatedThemePreferredBaseTheme[references.dark.index] = .night
        } else {
            updatedTheme = .builtin(.dayClassic)
            updatedAutomaticThemeSwitchSetting.theme = .builtin(.night)
        }
    case .blackGold:
        let targetTheme: PresentationThemeReference = .builtin(.nightAccent)
        updatedTheme = targetTheme
        updatedAutomaticThemeSwitchSetting.theme = targetTheme
        updatedThemeSpecificAccentColors[targetTheme.index] = themeAccentColorForAppearancePreset(preset)
    }

    return settings
        .withUpdatedTheme(updatedTheme)
        .withUpdatedThemePreferredBaseTheme(updatedThemePreferredBaseTheme)
        .withUpdatedAutomaticThemeSwitchSetting(updatedAutomaticThemeSwitchSetting)
        .withUpdatedThemeSpecificAccentColors(updatedThemeSpecificAccentColors)
}

private func updateAppearancePreset(context: AccountContext, preset: TelegramAppearancePreset, completion: (() -> Void)? = nil) {
    let _ = updateAppearancePresetSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
        return current.withUpdatedPreset(preset)
    }).start()

    let _ = updatePresentationThemeSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
        return applyAppearancePreset(context: context, to: current, preset: preset)
    }).start(completed: {
        Queue.mainQueue().async {
            completion?()
        }
    })
}

private final class AppearancePresetSelectionControllerArguments {
    let selectPreset: (TelegramAppearancePreset) -> Void

    init(selectPreset: @escaping (TelegramAppearancePreset) -> Void) {
        self.selectPreset = selectPreset
    }
}

private enum AppearancePresetSelectionSection: Int32 {
    case presets
}

private enum AppearancePresetSelectionEntry: ItemListNodeEntry {
    case preset(Int, PresentationTheme, TelegramAppearancePreset, String, Bool)

    var section: ItemListSectionId {
        return AppearancePresetSelectionSection.presets.rawValue
    }

    var stableId: Int32 {
        switch self {
        case let .preset(_, _, preset, _, _):
            switch preset {
            case .default:
                return 0
            case .paper:
                return 1
            case .blackGold:
                return 2
            }
        }
    }

    private var sortIndex: Int32 {
        switch self {
        case let .preset(index, _, _, _, _):
            return Int32(index)
        }
    }

    static func == (lhs: AppearancePresetSelectionEntry, rhs: AppearancePresetSelectionEntry) -> Bool {
        switch lhs {
        case let .preset(lhsIndex, lhsTheme, lhsPreset, lhsTitle, lhsSelected):
            if case let .preset(rhsIndex, rhsTheme, rhsPreset, rhsTitle, rhsSelected) = rhs, lhsIndex == rhsIndex, lhsTheme === rhsTheme, lhsPreset == rhsPreset, lhsTitle == rhsTitle, lhsSelected == rhsSelected {
                return true
            } else {
                return false
            }
        }
    }

    static func < (lhs: AppearancePresetSelectionEntry, rhs: AppearancePresetSelectionEntry) -> Bool {
        return lhs.sortIndex < rhs.sortIndex
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! AppearancePresetSelectionControllerArguments

        switch self {
        case let .preset(_, _, preset, title, selected):
            return ItemListCheckboxItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: title,
                style: .right,
                checked: selected,
                zeroSeparatorInsets: false,
                sectionId: self.section,
                action: {
                    arguments.selectPreset(preset)
                }
            )
        }
    }
}

private func appearancePresetSelectionControllerEntries(presentationData: PresentationData, currentPreset: TelegramAppearancePreset) -> [AppearancePresetSelectionEntry] {
    return TelegramAppearancePreset.allCases.enumerated().map { index, preset in
        return .preset(index, presentationData.theme, preset, localizedAppearancePresetTitle(preset, strings: presentationData.strings), currentPreset == preset)
    }
}

func appearancePresetSelectionController(context: AccountContext) -> ViewController {
    var controller: ItemListController?

    let arguments = AppearancePresetSelectionControllerArguments(selectPreset: { preset in
        updateAppearancePreset(context: context, preset: preset, completion: { [weak controller] in
            controller?.navigationController?.popViewController(animated: true)
        })
    })

    let signal = combineLatest(
        queue: .mainQueue(),
        context.sharedContext.presentationData,
        context.sharedContext.accountManager.sharedData(keys: [
            ApplicationSpecificSharedDataKeys.appearancePresetSettings
        ])
    )
    |> map { presentationData, sharedData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let currentPreset = sharedData.entries[ApplicationSpecificSharedDataKeys.appearancePresetSettings]?.get(AppearancePresetSettings.self)?.preset ?? AppearancePresetSettings.defaultSettings.preset

        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: .text(localizedAppearanceStylePresetTitle(strings: presentationData.strings)),
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back)
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: appearancePresetSelectionControllerEntries(presentationData: presentationData, currentPreset: currentPreset),
            style: .blocks
        )

        return (controllerState, (listState, arguments))
    }

    let controllerValue = ItemListController(context: context, state: signal)
    controller = controllerValue
    return controllerValue
}

public func themeSettingsController(context: AccountContext, focusOnItemTag: ThemeSettingsEntryTag? = nil) -> ViewController {
    #if DEBUG
    BuiltinWallpaperData.generate(account: context.account)
    #endif

    var pushControllerImpl: ((ViewController) -> Void)?
    var presentControllerImpl: ((ViewController, Any?) -> Void)?
    var updateControllersImpl: ((([UIViewController]) -> [UIViewController]) -> Void)?
    var presentInGlobalOverlayImpl: ((ViewController, Any?) -> Void)?
    var getNavigationControllerImpl: (() -> NavigationController?)?
    var presentCrossfadeControllerImpl: ((Bool) -> Void)?
    
    var selectThemeImpl: ((PresentationThemeReference) -> Void)?
    var selectAccentColorImpl: ((PresentationThemeAccentColor?) -> Void)?
    var openAccentColorPickerImpl: ((PresentationThemeReference, Bool) -> Void)?
    
    let _ = telegramWallpapers(postbox: context.account.postbox, network: context.account.network).start()
    
    let currentAppIcon: PresentationAppIcon?
    var appIcons = context.sharedContext.applicationBindings.getAvailableAlternateIcons()
    if let alternateIconName = context.sharedContext.applicationBindings.getAlternateIconName() {
        currentAppIcon = appIcons.filter { $0.name == alternateIconName }.first
    } else {
        currentAppIcon = appIcons.filter { $0.isDefault }.first
    }
    
    let premiumConfiguration = PremiumConfiguration.with(appConfiguration: context.currentAppConfiguration.with { $0 })
    if premiumConfiguration.isPremiumDisabled || context.account.testingEnvironment {
        appIcons = appIcons.filter { !$0.isPremium } 
    }
    
    let availableAppIcons: Signal<[PresentationAppIcon], NoError> = .single(appIcons)
    let currentAppIconName = ValuePromise<String?>()
    currentAppIconName.set(currentAppIcon?.name ?? "Blue")
    
    let cloudThemes = Promise<[TelegramTheme]>()
    let updatedCloudThemes = telegramThemes(postbox: context.account.postbox, network: context.account.network, accountManager: context.sharedContext.accountManager)
    cloudThemes.set(updatedCloudThemes)
    
    let removedThemeIndexesPromise = Promise<Set<Int64>>(Set())
    let removedThemeIndexes = Atomic<Set<Int64>>(value: Set())
    
    let archivedPacks = Promise<[ArchivedStickerPackItem]?>()
    archivedPacks.set(.single(nil) |> then(context.engine.stickers.archivedStickerPacks() |> map(Optional.init)))
    
    let animatedEmojiStickers = context.engine.stickers.loadedStickerPack(reference: .animatedEmoji, forceActualized: false)
    |> map { animatedEmoji -> [String: [StickerPackItem]] in
        var animatedEmojiStickers: [String: [StickerPackItem]] = [:]
        switch animatedEmoji {
            case let .result(_, items, _):
                for item in items {
                    if let emoji = item.getStringRepresentationsOfIndexKeys().first {
                        animatedEmojiStickers[emoji.basicEmoji.0] = [item]
                        let strippedEmoji = emoji.basicEmoji.0.strippedEmoji
                        if animatedEmojiStickers[strippedEmoji] == nil {
                            animatedEmojiStickers[strippedEmoji] = [item]
                        }
                    }
                }
            default:
                break
        }
        return animatedEmojiStickers
    }
    
    let arguments = ThemeSettingsControllerArguments(context: context, selectTheme: { theme in
        selectThemeImpl?(theme)
    }, openStylePresetOptions: {
        pushControllerImpl?(appearancePresetSelectionController(context: context))
    }, openTabsSettings: {
        pushControllerImpl?(rootTabSettingsController(context: context))
    }, openThemeSettings: {
        pushControllerImpl?(themePickerController(context: context))
    }, openWallpaperSettings: {
        pushControllerImpl?(ThemeGridController(context: context))
    }, openNameColorSettings: {
        pushControllerImpl?(UserAppearanceScreen(context: context))
    }, selectAccentColor: { accentColor in
        selectAccentColorImpl?(accentColor)
    }, openAccentColorPicker: { themeReference, create in
        openAccentColorPickerImpl?(themeReference, create)
    }, toggleNightTheme: { value in
        let _ = updatePresentationThemeSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
            var current = current
            current.automaticThemeSwitchSetting.force = value
            return current
        }).start()
        presentCrossfadeControllerImpl?(true)
    }, openAutoNightTheme: {
        pushControllerImpl?(themeAutoNightSettingsController(context: context))
    }, openTextSize: {
        let _ = (context.sharedContext.accountManager.sharedData(keys: Set([ApplicationSpecificSharedDataKeys.presentationThemeSettings]))
        |> take(1)
        |> deliverOnMainQueue).start(next: { view in
            let settings = view.entries[ApplicationSpecificSharedDataKeys.presentationThemeSettings]?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
            pushControllerImpl?(TextSizeSelectionController(context: context, presentationThemeSettings: settings))
        })
    }, openBubbleSettings: {
        let _ = (context.sharedContext.accountManager.sharedData(keys: Set([ApplicationSpecificSharedDataKeys.presentationThemeSettings]))
        |> take(1)
        |> deliverOnMainQueue).start(next: { view in
            let settings = view.entries[ApplicationSpecificSharedDataKeys.presentationThemeSettings]?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
            pushControllerImpl?(BubbleSettingsController(context: context, presentationThemeSettings: settings))
        })
    }, openPowerSavingSettings: {
        pushControllerImpl?(energySavingSettingsScreen(context: context))
    }, openStickersAndEmoji: {
        let _ = (archivedPacks.get() |> take(1) |> deliverOnMainQueue).start(next: { archivedStickerPacks in
            pushControllerImpl?(installedStickerPacksController(context: context, mode: .general, archivedPacks: archivedStickerPacks, updatedPacks: { _ in
            }))
        })
    }, toggleSendWithCmdEnter: { value in
        let _ = updateChatSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
            return current.withUpdatedSendWithCmdEnter(value)
        }).start()
    }, toggleShowNextMediaOnTap: { value in
        let _ = updateMediaDisplaySettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
            return current.withUpdatedShowNextMediaOnTap(value)
        }).start()
    }, selectAppIcon: { icon in
        let _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: context.account.peerId))
        |> deliverOnMainQueue).start(next: { peer in
            let isPremium = peer?.isPremium ?? false
            if icon.isPremium && !isPremium {
                var replaceImpl: ((ViewController) -> Void)?
                let controller = PremiumDemoScreen(context: context, subject: .appIcons, source: .other, action: {
                    let controller = PremiumIntroScreen(context: context, source: .appIcons)
                    replaceImpl?(controller)
                })
                replaceImpl = { [weak controller] c in
                    controller?.replace(with: c)
                }
                pushControllerImpl?(controller)
            } else {
                currentAppIconName.set(icon.name)
                context.sharedContext.applicationBindings.requestSetAlternateIconName(icon.isDefault ? nil : icon.name, { _ in
                })
            }
        })
    }, editTheme: { theme in
        let controller = editThemeController(context: context, mode: .edit(theme), navigateToChat: { peerId in
            let _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: peerId))
            |> deliverOnMainQueue).start(next: { peer in
                guard let peer = peer else {
                    return
                }
                if let navigationController = getNavigationControllerImpl?() {
                    context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
                }
            })
        })
        pushControllerImpl?(controller)
    }, themeContextAction: { isCurrent, reference, node, gesture in
        let _ = (context.sharedContext.accountManager.transaction { transaction -> (PresentationThemeAccentColor?, TelegramWallpaper?) in
            let settings = transaction.getSharedData(ApplicationSpecificSharedDataKeys.presentationThemeSettings)?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
            let accentColor = settings.themeSpecificAccentColors[reference.index]
            var wallpaper: TelegramWallpaper?
            if let accentColor = accentColor {
                wallpaper = settings.themeSpecificChatWallpapers[coloredThemeIndex(reference: reference, accentColor: accentColor)]
            }
            if wallpaper == nil {
                wallpaper = settings.themeSpecificChatWallpapers[reference.index]
            }
            return (accentColor, wallpaper)
        }
        |> map { accentColor, wallpaper -> (PresentationThemeAccentColor?, TelegramWallpaper) in
            let effectiveWallpaper: TelegramWallpaper
            if let wallpaper = wallpaper {
                effectiveWallpaper = wallpaper
            } else {
                let theme = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: reference, accentColor: accentColor?.color, bubbleColors: accentColor?.customBubbleColors ?? [], wallpaper: accentColor?.wallpaper)
                effectiveWallpaper = theme?.chat.defaultWallpaper ?? .builtin(WallpaperSettings())
            }
            return (accentColor, effectiveWallpaper)
        }
        |> mapToSignal { accentColor, wallpaper -> Signal<(PresentationThemeAccentColor?, TelegramWallpaper), NoError> in
            if case let .file(file) = wallpaper, file.id == 0 {
                return cachedWallpaper(account: context.account, slug: file.slug, settings: file.settings)
                |> map { cachedWallpaper in
                    if let wallpaper = cachedWallpaper?.wallpaper, case .file = wallpaper {
                        return (accentColor, wallpaper)
                    } else {
                        return (accentColor, .builtin(WallpaperSettings()))
                    }
                }
            } else {
                return .single((accentColor, wallpaper))
            }
        }
        |> mapToSignal { accentColor, wallpaper -> Signal<(PresentationTheme?, TelegramWallpaper?), NoError> in
            return chatServiceBackgroundColor(wallpaper: wallpaper, mediaBox: context.sharedContext.accountManager.mediaBox)
            |> map { serviceBackgroundColor in
                return (makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: reference, accentColor: accentColor?.color, bubbleColors: accentColor?.customBubbleColors ?? [], serviceBackgroundColor: serviceBackgroundColor), wallpaper)
            }
        }
        |> deliverOnMainQueue).start(next: { theme, wallpaper in
            guard let theme = theme else {
                return
            }
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            let strings = presentationData.strings
            let themeController = ThemePreviewController(context: context, previewTheme: theme, source: .settings(reference, wallpaper, true))
            var items: [ContextMenuItem] = []
            
            if case let .cloud(theme) = reference {
                if theme.theme.isCreator {
                    items.append(.action(ContextMenuActionItem(text: presentationData.strings.Appearance_EditTheme, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/ApplyTheme"), color: theme.contextMenu.primaryColor) }, action: { c, f in
                        let controller = editThemeController(context: context, mode: .edit(theme), navigateToChat: { peerId in
                            let _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: peerId))
                            |> deliverOnMainQueue).start(next: { peer in
                                guard let peer = peer else {
                                    return
                                }
                                if let navigationController = getNavigationControllerImpl?() {
                                    context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
                                }
                            })
                        })
                        
                        c?.dismiss(completion: {
                            pushControllerImpl?(controller)
                        })
                    })))
                } else {
                    items.append(.action(ContextMenuActionItem(text: strings.Theme_Context_ChangeColors, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/ApplyTheme"), color: theme.contextMenu.primaryColor) }, action: { c, f in
                        guard let theme = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: reference, preview: false) else {
                            return
                        }
                        
                        let resolvedWallpaper: Signal<TelegramWallpaper, NoError>
                        if case let .file(file) = theme.chat.defaultWallpaper, file.id == 0 {
                            resolvedWallpaper = cachedWallpaper(account: context.account, slug: file.slug, settings: file.settings)
                            |> map { cachedWallpaper -> TelegramWallpaper in
                                return cachedWallpaper?.wallpaper ?? theme.chat.defaultWallpaper
                            }
                        } else {
                            resolvedWallpaper = .single(theme.chat.defaultWallpaper)
                        }
                        
                        let _ = (resolvedWallpaper
                        |> deliverOnMainQueue).start(next: { wallpaper in
                            let controller = ThemeAccentColorController(context: context, mode: .edit(settings: nil, theme: theme, wallpaper: wallpaper, generalThemeReference: reference.generalThemeReference, defaultThemeReference: nil, create: true, completion: { result, settings in
                                let controller = editThemeController(context: context, mode: .create(result, settings
                                ), navigateToChat: { peerId in
                                    let _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: peerId))
                                    |> deliverOnMainQueue).start(next: { peer in
                                        guard let peer = peer else {
                                            return
                                        }
                                        if let navigationController = getNavigationControllerImpl?() {
                                            context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
                                        }
                                    })
                                })
                                updateControllersImpl?({ controllers in
                                    var controllers = controllers
                                    controllers = controllers.filter { controller in
                                        if controller is ThemeAccentColorController {
                                            return false
                                        }
                                        return true
                                    }
                                    controllers.append(controller)
                                    return controllers
                                })
                            }))
                            
                            c?.dismiss(completion: {
                                pushControllerImpl?(controller)
                            })
                        })
                    })))
                }
                items.append(.action(ContextMenuActionItem(text: presentationData.strings.Appearance_ShareTheme, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Share"), color: theme.contextMenu.primaryColor) }, action: { c, f in
                    c?.dismiss(completion: {
                        let shareController = context.sharedContext.makeShareController(context: context, params: ShareControllerParams(subject: .url("https://t.me/addtheme/\(theme.theme.slug)"), preferredAction: .default, actionCompleted: {
                            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                            presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .linkCopied(title: nil, text: presentationData.strings.Conversation_LinkCopied), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), nil)
                        }))
                        presentControllerImpl?(shareController, nil)
                    })
                })))
                items.append(.action(ContextMenuActionItem(text: presentationData.strings.Appearance_RemoveTheme, textColor: .destructive, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Delete"), color: theme.contextMenu.destructiveColor) }, action: { c, f in
                    c?.dismiss(completion: {
                        let actionSheet = ActionSheetController(presentationData: presentationData)
                        var items: [ActionSheetItem] = []
                        items.append(ActionSheetButtonItem(title: presentationData.strings.Appearance_RemoveThemeConfirmation, color: .destructive, action: { [weak actionSheet] in
                            actionSheet?.dismissAnimated()
                            let _ = (cloudThemes.get()
                            |> take(1)
                            |> deliverOnMainQueue).start(next: { themes in
                                removedThemeIndexesPromise.set(.single(removedThemeIndexes.modify({ value in
                                    var updated = value
                                    updated.insert(theme.theme.id)
                                    return updated
                                })))
                                
                                if isCurrent, let currentThemeIndex = themes.firstIndex(where: { $0.id == theme.theme.id }) {
                                    if let settings = theme.theme.settings?.first {
                                        if settings.baseTheme == .night {
                                            selectAccentColorImpl?(PresentationThemeAccentColor(baseColor: .blue))
                                        } else {
                                            selectAccentColorImpl?(nil)
                                        }
                                    } else {
                                        let previousThemeIndex = themes.prefix(upTo: currentThemeIndex).reversed().firstIndex(where: { $0.file != nil })
                                        let newTheme: PresentationThemeReference
                                        if let previousThemeIndex = previousThemeIndex {
                                            let theme = themes[themes.index(before: previousThemeIndex.base)]
                                            newTheme = .cloud(PresentationCloudTheme(theme: theme, resolvedWallpaper: nil, creatorAccountId: theme.isCreator ? context.account.id : nil))
                                        } else {
                                            newTheme = .builtin(.nightAccent)
                                        }
                                        selectThemeImpl?(newTheme)
                                    }
                                }
                                
                                let _ = deleteThemeInteractively(account: context.account, accountManager: context.sharedContext.accountManager, theme: theme.theme).start()
                            })
                        }))
                        actionSheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
                            ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                                actionSheet?.dismissAnimated()
                            })
                        ])])
                        presentControllerImpl?(actionSheet, nil)
                    })
                })))
            } else {
                items.append(.action(ContextMenuActionItem(text: strings.Theme_Context_ChangeColors, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/ApplyTheme"), color: theme.contextMenu.primaryColor)
                }, action: { c, f in
                    c?.dismiss(completion: {
                        let controller = ThemeAccentColorController(context: context, mode: .colors(themeReference: reference, create: true))
                        pushControllerImpl?(controller)
                    })
                })))
            }
            
            let contextController = makeContextController(presentationData: presentationData, source: .controller(ContextControllerContentSourceImpl(controller: themeController, sourceNode: node)), items: .single(ContextController.Items(content: .list(items))), gesture: gesture)
            presentInGlobalOverlayImpl?(contextController, nil)
        })
    }, colorContextAction: { isCurrent, reference, accentColor, node, gesture in
        let _ = (context.sharedContext.accountManager.transaction { transaction -> (ThemeSettingsColorOption?, TelegramWallpaper?) in
            let settings = transaction.getSharedData(ApplicationSpecificSharedDataKeys.presentationThemeSettings)?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
            var wallpaper: TelegramWallpaper?
            if let accentColor = accentColor {
                switch accentColor {
                    case let .accentColor(accentColor):
                        wallpaper = settings.themeSpecificChatWallpapers[coloredThemeIndex(reference: reference, accentColor: accentColor)]
                        if wallpaper == nil {
                            wallpaper = settings.themeSpecificChatWallpapers[reference.index]
                        }
                    case let .theme(theme):
                        wallpaper = settings.themeSpecificChatWallpapers[coloredThemeIndex(reference: theme, accentColor: nil)]
                }
            } else if wallpaper == nil {
                wallpaper = settings.themeSpecificChatWallpapers[reference.index]
            }
            return (accentColor, wallpaper)
        } |> mapToSignal { accentColor, wallpaper -> Signal<(PresentationTheme?, PresentationThemeReference, Bool, TelegramWallpaper?), NoError> in
            let generalThemeReference: PresentationThemeReference
            if let _ = accentColor, case let .cloud(theme) = reference, let settings = theme.theme.settings?.first {
                generalThemeReference = .builtin(PresentationBuiltinThemeReference(baseTheme: settings.baseTheme))
            } else {
                generalThemeReference = reference
            }
            
            let effectiveWallpaper: TelegramWallpaper
            let effectiveThemeReference: PresentationThemeReference
            if let accentColor = accentColor, case let .theme(themeReference) = accentColor {
                effectiveThemeReference = themeReference
            } else {
                effectiveThemeReference = reference
            }
            
            if let wallpaper = wallpaper {
                effectiveWallpaper = wallpaper
            } else {
                let theme: PresentationTheme?
                if let accentColor = accentColor, case let .theme(themeReference) = accentColor {
                    theme = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: themeReference)
                } else {
                    var baseColor: PresentationThemeBaseColor?
                    switch accentColor {
                    case let .accentColor(value):
                        baseColor = value.baseColor
                    default:
                        break
                    }
                    theme = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: generalThemeReference, accentColor: accentColor?.accentColor, bubbleColors: accentColor?.customBubbleColors ?? [], wallpaper: accentColor?.wallpaper, baseColor: baseColor)
                }
                effectiveWallpaper = theme?.chat.defaultWallpaper ?? .builtin(WallpaperSettings())
            }
            
            let wallpaperSignal: Signal<TelegramWallpaper, NoError>
            if case let .file(file) = effectiveWallpaper, file.id == 0 {
                wallpaperSignal = cachedWallpaper(account: context.account, slug: file.slug, settings: file.settings)
                |> map { cachedWallpaper in
                    return cachedWallpaper?.wallpaper ?? effectiveWallpaper
                }
            } else {
                wallpaperSignal = .single(effectiveWallpaper)
            }
            
            return wallpaperSignal
            |> mapToSignal { wallpaper in
                return chatServiceBackgroundColor(wallpaper: wallpaper, mediaBox: context.sharedContext.accountManager.mediaBox)
                |> map { serviceBackgroundColor in
                    return (wallpaper, serviceBackgroundColor)
                }
            }
            |> map { wallpaper, serviceBackgroundColor -> (PresentationTheme?, PresentationThemeReference, TelegramWallpaper) in
                if let accentColor = accentColor, case let .theme(themeReference) = accentColor {
                    return (makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: themeReference, serviceBackgroundColor: serviceBackgroundColor), effectiveThemeReference, wallpaper)
                } else {
                    return (makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: generalThemeReference, accentColor: accentColor?.accentColor, bubbleColors: accentColor?.customBubbleColors ?? [], serviceBackgroundColor: serviceBackgroundColor), effectiveThemeReference, wallpaper)
                }
            }
            |> mapToSignal { theme, reference, wallpaper in
                if case let .cloud(info) = reference {
                    return cloudThemes.get()
                    |> take(1)
                    |> map { themes -> Bool in
                        if let _ = themes.first(where: { $0.id == info.theme.id }) {
                            return true
                        } else {
                            return false
                        }
                    }
                    |> map { cloudThemeExists -> (PresentationTheme?, PresentationThemeReference, Bool, TelegramWallpaper) in
                        return (theme, reference, cloudThemeExists, wallpaper)
                    }
                } else {
                    return .single((theme, reference, false, wallpaper))
                }
            }
        }
        |> deliverOnMainQueue).start(next: { theme, effectiveThemeReference, cloudThemeExists, wallpaper in
            guard let theme = theme else {
                return
            }

            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            let strings = presentationData.strings
            let themeController = ThemePreviewController(context: context, previewTheme: theme, source: .settings(effectiveThemeReference, wallpaper, true))
            var items: [ContextMenuItem] = []
            
            if let accentColor = accentColor {
                if case let .accentColor(color) = accentColor, color.baseColor != .custom {
                } else if case let .theme(theme) = accentColor, case let .cloud(cloudTheme) = theme {
                    if cloudTheme.theme.isCreator && cloudThemeExists {
                        items.append(.action(ContextMenuActionItem(text: presentationData.strings.Appearance_EditTheme, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/ApplyTheme"), color: theme.contextMenu.primaryColor) }, action: { c, f in
                            let controller = editThemeController(context: context, mode: .edit(cloudTheme), navigateToChat: { peerId in
                                let _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: peerId))
                                |> deliverOnMainQueue).start(next: { peer in
                                    guard let peer = peer else {
                                        return
                                    }
                                    if let navigationController = getNavigationControllerImpl?() {
                                        context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
                                    }
                                })
                            })
                            
                            c?.dismiss(completion: {
                                pushControllerImpl?(controller)
                            })
                        })))
                    } else {
                        items.append(.action(ContextMenuActionItem(text: strings.Theme_Context_ChangeColors, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/ApplyTheme"), color: theme.contextMenu.primaryColor) }, action: { c, f in
                            guard let theme = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: effectiveThemeReference, preview: false) else {
                                return
                            }
                            
                            let resolvedWallpaper: Signal<TelegramWallpaper, NoError>
                            if case let .file(file) = theme.chat.defaultWallpaper, file.id == 0 {
                                resolvedWallpaper = cachedWallpaper(account: context.account, slug: file.slug, settings: file.settings)
                                |> map { cachedWallpaper -> TelegramWallpaper in
                                    return cachedWallpaper?.wallpaper ?? theme.chat.defaultWallpaper
                                }
                            } else {
                                resolvedWallpaper = .single(theme.chat.defaultWallpaper)
                            }
                            
                            let _ = (resolvedWallpaper
                            |> deliverOnMainQueue).start(next: { wallpaper in
                                var hasSettings = false
                                var settings: TelegramThemeSettings?
                                if case let .cloud(cloudTheme) = effectiveThemeReference, let themeSettings = cloudTheme.theme.settings?.first {
                                    hasSettings = true
                                    settings = themeSettings
                                }
                                let controller = ThemeAccentColorController(context: context, mode: .edit(settings: settings, theme: theme, wallpaper: wallpaper, generalThemeReference: effectiveThemeReference.generalThemeReference, defaultThemeReference: nil, create: true, completion: { result, settings in
                                    let controller = editThemeController(context: context, mode: .create(hasSettings ? nil : result, hasSettings ? settings : nil), navigateToChat: { peerId in
                                        let _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: peerId))
                                        |> deliverOnMainQueue).start(next: { peer in
                                            guard let peer = peer else {
                                                return
                                            }
                                            if let navigationController = getNavigationControllerImpl?() {
                                                context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
                                            }
                                        })
                                    })
                                    updateControllersImpl?({ controllers in
                                        var controllers = controllers
                                        controllers = controllers.filter { controller in
                                            if controller is ThemeAccentColorController {
                                                return false
                                            }
                                            return true
                                        }
                                        controllers.append(controller)
                                        return controllers
                                    })
                                }))
                                
                                c?.dismiss(completion: {
                                    pushControllerImpl?(controller)
                                })
                            })
                        })))
                    }
                    items.append(.action(ContextMenuActionItem(text: presentationData.strings.Appearance_ShareTheme, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Share"), color: theme.contextMenu.primaryColor) }, action: { c, f in
                        c?.dismiss(completion: {
                            let shareController = context.sharedContext.makeShareController(context: context, params: ShareControllerParams(subject: .url("https://t.me/addtheme/\(cloudTheme.theme.slug)"), preferredAction: .default, actionCompleted: {
                                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                                presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .linkCopied(title: nil, text: presentationData.strings.Conversation_LinkCopied), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), nil)
                            }))
                            presentControllerImpl?(shareController, nil)
                        })
                    })))
                    if cloudThemeExists {
                        items.append(.action(ContextMenuActionItem(text: presentationData.strings.Appearance_RemoveTheme, textColor: .destructive, icon: { theme in generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Delete"), color: theme.contextMenu.destructiveColor) }, action: { c, f in
                            c?.dismiss(completion: {
                                let actionSheet = ActionSheetController(presentationData: presentationData)
                                var items: [ActionSheetItem] = []
                                items.append(ActionSheetButtonItem(title: presentationData.strings.Appearance_RemoveThemeConfirmation, color: .destructive, action: { [weak actionSheet] in
                                    actionSheet?.dismissAnimated()
                                    let _ = (cloudThemes.get()
                                    |> take(1)
                                    |> deliverOnMainQueue).start(next: { themes in
                                        removedThemeIndexesPromise.set(.single(removedThemeIndexes.modify({ value in
                                             var updated = value
                                             updated.insert(cloudTheme.theme.id)
                                             return updated
                                         })))
                                        
                                        if isCurrent, let settings = cloudTheme.theme.settings?.first {
                                            let colorThemes = themes.filter { theme in
                                                if let _ = theme.settings {
                                                    return true
                                                } else {
                                                    return false
                                                }
                                            }
                                            
                                            if let currentThemeIndex = colorThemes.firstIndex(where: { $0.id == cloudTheme.theme.id }) {
                                                let previousThemeIndex = themes.prefix(upTo: currentThemeIndex).reversed().firstIndex(where: { $0.file != nil })
                                                if let previousThemeIndex = previousThemeIndex {
                                                    let theme = themes[themes.index(before: previousThemeIndex.base)]
                                                    selectThemeImpl?(.cloud(PresentationCloudTheme(theme: theme, resolvedWallpaper: nil, creatorAccountId: theme.isCreator ? context.account.id : nil)))
                                                } else {
                                                    if settings.baseTheme == .night {
                                                        selectAccentColorImpl?(PresentationThemeAccentColor(baseColor: .blue))
                                                    } else {
                                                        selectAccentColorImpl?(nil)
                                                    }
                                                }
                                            }
                                        }
                                        
                                        let _ = deleteThemeInteractively(account: context.account, accountManager: context.sharedContext.accountManager, theme: cloudTheme.theme).start()
                                    })
                                }))
                                actionSheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
                                    ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                                        actionSheet?.dismissAnimated()
                                    })
                                ])])
                                presentControllerImpl?(actionSheet, nil)
                            })
                        })))
                    }
                }
            }
            let contextController = makeContextController(presentationData: presentationData, source: .controller(ContextControllerContentSourceImpl(controller: themeController, sourceNode: node)), items: .single(ContextController.Items(content: .list(items))), gesture: gesture)
            presentInGlobalOverlayImpl?(contextController, nil)
        })
    })

    let signal = combineLatest(
        queue: .mainQueue(),
        context.sharedContext.presentationData,
        context.sharedContext.accountManager.sharedData(keys: [
            ApplicationSpecificSharedDataKeys.presentationThemeSettings,
            ApplicationSpecificSharedDataKeys.appearancePresetSettings,
            ApplicationSpecificSharedDataKeys.rootTabSettings,
            ApplicationSpecificSharedDataKeys.chatSettings,
            ApplicationSpecificSharedDataKeys.mediaDisplaySettings,
            SharedDataKeys.chatThemes
        ]),
        cloudThemes.get(),
        availableAppIcons,
        currentAppIconName.get(),
        removedThemeIndexesPromise.get(),
        animatedEmojiStickers,
        context.account.postbox.peerView(id: context.account.peerId),
        context.engine.data.subscribe(TelegramEngine.EngineData.Item.Peer.Peer(id: context.account.peerId))
    )
    |> map { presentationData, sharedData, cloudThemes, availableAppIcons, currentAppIconName, removedThemeIndexes, animatedEmojiStickers, peerView, accountPeer -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let settings = sharedData.entries[ApplicationSpecificSharedDataKeys.presentationThemeSettings]?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
        let appearancePreset = sharedData.entries[ApplicationSpecificSharedDataKeys.appearancePresetSettings]?.get(AppearancePresetSettings.self)?.preset ?? AppearancePresetSettings.defaultSettings.preset
        let rootTabSettings = sharedData.entries[ApplicationSpecificSharedDataKeys.rootTabSettings]?.get(TelegramRootTabSettings.self) ?? TelegramRootTabSettings.defaultSettings
        let chatSettings = sharedData.entries[ApplicationSpecificSharedDataKeys.chatSettings]?.get(ChatSettings.self) ?? ChatSettings.defaultSettings
        let mediaSettings = sharedData.entries[ApplicationSpecificSharedDataKeys.mediaDisplaySettings]?.get(MediaDisplaySettings.self) ?? MediaDisplaySettings.defaultSettings
        
        let isPremium = peerView.peers[peerView.peerId]?.isPremium ?? false
        
        let themeReference: PresentationThemeReference
        if presentationData.autoNightModeTriggered {
            if let _ = settings.theme.emoticon {
                themeReference = settings.theme
            } else {
                themeReference = settings.automaticThemeSwitchSetting.theme
            }
        } else {
            themeReference = settings.theme
        }
        
        var defaultThemes: [PresentationThemeReference] = []
        if presentationData.autoNightModeTriggered {
            defaultThemes.append(contentsOf: [.builtin(.nightAccent), .builtin(.night)])
        } else {
            defaultThemes.append(contentsOf: [
                .builtin(.dayClassic),
                .builtin(.nightAccent),
                .builtin(.day),
                .builtin(.night)
            ])
        }
        
        let cloudThemes: [PresentationThemeReference] = cloudThemes.map { .cloud(PresentationCloudTheme(theme: $0, resolvedWallpaper: nil, creatorAccountId: $0.isCreator ? context.account.id : nil)) }.filter { !removedThemeIndexes.contains($0.index) }
        
        var availableThemes = defaultThemes
        if defaultThemes.first(where: { $0.index == themeReference.index }) == nil && cloudThemes.first(where: { $0.index == themeReference.index }) == nil {
            availableThemes.append(themeReference)
        }
        availableThemes.append(contentsOf: cloudThemes)
        
        var chatThemes = cloudThemes.filter { $0.emoticon != nil }
        chatThemes.insert(.builtin(.dayClassic), at: 0)
        
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(presentationData.strings.Appearance_Title), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: themeSettingsControllerEntries(presentationData: presentationData, presentationThemeSettings: settings, appearancePreset: appearancePreset, rootTabSettings: rootTabSettings, chatSettings: chatSettings, mediaSettings: mediaSettings, themeReference: themeReference, availableThemes: availableThemes, availableAppIcons: availableAppIcons, currentAppIconName: currentAppIconName, isPremium: isPremium, chatThemes: chatThemes, animatedEmojiStickers: animatedEmojiStickers, accountPeer: accountPeer, nameColors: context.peerNameColors), style: .blocks, ensureVisibleItemTag: focusOnItemTag, animateChanges: false)
        
        return (controllerState, (listState, arguments))
    }
    
    let controller = ThemeSettingsControllerImpl(context: context, state: signal)
    controller.alwaysSynchronous = true
    pushControllerImpl = { [weak controller] c in
        (controller?.navigationController as? NavigationController)?.pushViewController(c)
    }
    presentControllerImpl = { [weak controller] c, a in
        controller?.present(c, in: .window(.root), with: a, blockInteraction: true)
    }
    updateControllersImpl = { [weak controller] f in
        if let navigationController = controller?.navigationController as? NavigationController {
            navigationController.setViewControllers(f(navigationController.viewControllers), animated: true)
        }
    }
    presentInGlobalOverlayImpl = { [weak controller] c, a in
        controller?.presentInGlobalOverlay(c, with: a)
    }
    getNavigationControllerImpl = { [weak controller] in
        return controller?.navigationController as? NavigationController
    }
    presentCrossfadeControllerImpl = { [weak controller] hasAccentColors in
        if let controller = controller, controller.isNodeLoaded, let navigationController = controller.navigationController as? NavigationController, navigationController.topViewController === controller {
            var topOffset: CGFloat?
            var bottomOffset: CGFloat?
            var leftOffset: CGFloat?
            var themeItemNode: ThemeCarouselThemeItemNode?
            
            var view: UIView?
            if #available(iOS 11.0, *) {
                view = controller.navigationController?.view
            }
            
            let controllerFrame = controller.view.convert(controller.view.bounds, to: controller.navigationController?.view)
            if controllerFrame.minX > 0.0 {
                leftOffset = controllerFrame.minX
            }
            if controllerFrame.minY > 100.0 {
                view = nil
            }
            
            controller.forEachItemNode { node in
                if let itemNode = node as? ItemListItemNode {
                    if let itemTag = itemNode.tag {
                        if itemTag.isEqual(to: ThemeSettingsEntryTag.theme) {
                            let frame = node.view.convert(node.view.bounds, to: controller.navigationController?.view)
                            topOffset = frame.minY
                            bottomOffset = frame.maxY
                            if let itemNode = node as? ThemeCarouselThemeItemNode {
                                themeItemNode = itemNode
                            }
                        }
                    }
                }
            }
            
            if let navigationBar = controller.navigationBar {
                if let offset = topOffset {
                    topOffset = max(offset, navigationBar.frame.maxY)
                } else {
                    topOffset = navigationBar.frame.maxY
                }
            }
            
            if view != nil {
                themeItemNode?.prepareCrossfadeTransition()
            }
            
            let sectionInset = max(16.0, floor((controller.displayNode.frame.width - 674.0) / 2.0))
            
            let crossfadeController = ThemeSettingsCrossfadeController(view: view, topOffset: topOffset, bottomOffset: bottomOffset, leftOffset: leftOffset, sideInset: sectionInset)
            crossfadeController.didAppear = { [weak themeItemNode] in
                if view != nil {
                    themeItemNode?.animateCrossfadeTransition()
                }
            }
            
            context.sharedContext.presentGlobalController(crossfadeController, nil)
        }
    }
    selectThemeImpl = { theme in
        let _ = updateAppearancePresetSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
            return current.withUpdatedPreset(.default)
        }).start()

        guard let presentationTheme = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: theme) else {
            return
        }
        
        let autoNightModeTriggered = context.sharedContext.currentPresentationData.with { $0 }.autoNightModeTriggered
        
        let resolvedWallpaper: Signal<TelegramWallpaper?, NoError>
        if case let .file(file) = presentationTheme.chat.defaultWallpaper, file.id == 0 {
            resolvedWallpaper = cachedWallpaper(account: context.account, slug: file.slug, settings: file.settings)
            |> map { wallpaper -> TelegramWallpaper? in
                return wallpaper?.wallpaper
            }
        } else {
            resolvedWallpaper = .single(nil)
        }
        
        var cloudTheme: TelegramTheme?
        if case let .cloud(theme) = theme {
            cloudTheme = theme.theme
        }
        let _ = applyTheme(accountManager: context.sharedContext.accountManager, account: context.account, theme: cloudTheme).start()
        
        let currentTheme = context.sharedContext.accountManager.transaction { transaction -> (PresentationThemeReference) in
            let settings = transaction.getSharedData(ApplicationSpecificSharedDataKeys.presentationThemeSettings)?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
            if autoNightModeTriggered {
                return settings.automaticThemeSwitchSetting.theme
            } else {
                return settings.theme
            }
        }
        
        let _ = (combineLatest(resolvedWallpaper, currentTheme)
        |> map { resolvedWallpaper, currentTheme -> Bool in
            var updatedTheme = theme
            var currentThemeBaseIndex: Int64?
            if case let .cloud(info) = currentTheme, let settings = info.theme.settings?.first {
                currentThemeBaseIndex = PresentationThemeReference.builtin(PresentationBuiltinThemeReference(baseTheme: settings.baseTheme)).index
            } else {
                currentThemeBaseIndex = currentTheme.index
            }
            
            var baseThemeIndex: Int64?
            var updatedThemeBaseIndex: Int64?
            if case let .cloud(info) = theme {
                updatedTheme = .cloud(PresentationCloudTheme(theme: info.theme, resolvedWallpaper: resolvedWallpaper, creatorAccountId: info.theme.isCreator ? context.account.id : nil))
                if let settings = info.theme.settings?.first {
                    baseThemeIndex = PresentationThemeReference.builtin(PresentationBuiltinThemeReference(baseTheme: settings.baseTheme)).index
                    updatedThemeBaseIndex = baseThemeIndex
                }
            } else {
                updatedThemeBaseIndex = theme.index
            }

            let _ = updatePresentationThemeSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                var updatedAutomaticThemeSwitchSetting = current.automaticThemeSwitchSetting
                if case let .cloud(info) = updatedTheme, info.theme.settings?.contains(where: { $0.baseTheme == .night || $0.baseTheme == .tinted }) ?? false {
                    updatedAutomaticThemeSwitchSetting.theme = updatedTheme
                } else if case let .builtin(theme) = updatedTheme {
                    if [.day, .dayClassic].contains(theme) {
                        if updatedAutomaticThemeSwitchSetting.theme.emoticon != nil || [.builtin(.dayClassic), .builtin(.day)].contains(updatedAutomaticThemeSwitchSetting.theme.generalThemeReference) {
                            updatedAutomaticThemeSwitchSetting.theme = .builtin(.night)
                        }
                    } else {
                        updatedAutomaticThemeSwitchSetting.theme = updatedTheme
                    }
                }
                return current.withUpdatedTheme(updatedTheme).withUpdatedAutomaticThemeSwitchSetting(updatedAutomaticThemeSwitchSetting)

            }).start()
            
            return currentThemeBaseIndex != updatedThemeBaseIndex
        } |> deliverOnMainQueue).start(next: { crossfadeAccentColors in
            presentCrossfadeControllerImpl?((cloudTheme == nil || cloudTheme?.settings != nil) && !crossfadeAccentColors)
        })
    }
    openAccentColorPickerImpl = { [weak controller] themeReference, create in
        if let _ = controller?.navigationController?.viewControllers.first(where: { $0 is ThemeAccentColorController }) {
            return
        }
        let controller = ThemeAccentColorController(context: context, mode: .colors(themeReference: themeReference, create: create))
        pushControllerImpl?(controller)
    }
    selectAccentColorImpl = { accentColor in
        let _ = updateAppearancePresetSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
            return current.withUpdatedPreset(.default)
        }).start()

        var wallpaperSignal: Signal<TelegramWallpaper?, NoError> = .single(nil)
        if let colorWallpaper = accentColor?.wallpaper, case let .file(file) = colorWallpaper {
            wallpaperSignal = cachedWallpaper(account: context.account, slug: file.slug, settings: colorWallpaper.settings)
            |> mapToSignal { cachedWallpaper in
                if let wallpaper = cachedWallpaper?.wallpaper, case let .file(file) = wallpaper {
                    let _ = fetchedMediaResource(mediaBox: context.account.postbox.mediaBox, userLocation: .other, userContentType: .other, reference: .wallpaper(wallpaper: .slug(file.slug), resource: file.file.resource)).start()

                    return .single(wallpaper)
    
                } else {
                    return .single(nil)
                }
            }
        }
        
        let _ = (wallpaperSignal
        |> deliverOnMainQueue).start(next: { presetWallpaper in
            let _ = updatePresentationThemeSettingsInteractively(accountManager: context.sharedContext.accountManager, { current in
                let autoNightModeTriggered = context.sharedContext.currentPresentationData.with { $0 }.autoNightModeTriggered
                var currentTheme = current.theme
                if autoNightModeTriggered {
                    currentTheme = current.automaticThemeSwitchSetting.theme
                }
                
                let generalThemeReference: PresentationThemeReference
                if case let .cloud(theme) = currentTheme, let settings = theme.theme.settings?.first {
                    generalThemeReference = .builtin(PresentationBuiltinThemeReference(baseTheme: settings.baseTheme))
                } else {
                    generalThemeReference = currentTheme
                }
                
                currentTheme = generalThemeReference
                var updatedTheme = current.theme
                var updatedAutomaticThemeSwitchSetting = current.automaticThemeSwitchSetting
                
                if autoNightModeTriggered {
                    updatedAutomaticThemeSwitchSetting.theme = generalThemeReference
                } else {
                    updatedTheme = generalThemeReference
                }
                
                guard let _ = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox, themeReference: generalThemeReference, accentColor: accentColor?.color, wallpaper: presetWallpaper, baseColor: accentColor?.baseColor) else {
                    return current
                }
                
                let themePreferredBaseTheme = current.themePreferredBaseTheme
                var themeSpecificChatWallpapers = current.themeSpecificChatWallpapers
                var themeSpecificAccentColors = current.themeSpecificAccentColors
                themeSpecificAccentColors[generalThemeReference.index] = accentColor?.withUpdatedWallpaper(presetWallpaper)
                
                if case .builtin = generalThemeReference {
                    let index = coloredThemeIndex(reference: currentTheme, accentColor: accentColor)
                    if let wallpaper = current.themeSpecificChatWallpapers[index] {
                        if wallpaper.isColorOrGradient || wallpaper.isPattern || wallpaper.isBuiltin {
                            themeSpecificChatWallpapers[index] = presetWallpaper
                        }
                    } else {
                        themeSpecificChatWallpapers[index] = presetWallpaper
                    }
                }
                
                return PresentationThemeSettings(theme: updatedTheme, themePreferredBaseTheme: themePreferredBaseTheme, themeSpecificAccentColors: themeSpecificAccentColors, themeSpecificChatWallpapers: themeSpecificChatWallpapers, useSystemFont: current.useSystemFont, fontSize: current.fontSize, listsFontSize: current.listsFontSize, chatBubbleSettings: current.chatBubbleSettings, automaticThemeSwitchSetting: updatedAutomaticThemeSwitchSetting, largeEmoji: current.largeEmoji, reduceMotion: current.reduceMotion)
            }).start()
            
            presentCrossfadeControllerImpl?(true)
        })
    }
    
    if let focusOnItemTag {
        var didFocusOnItem = false
        controller.afterTransactionCompleted = { [weak controller] in
            if !didFocusOnItem, let controller {
                controller.forEachItemNode { itemNode in
                    if let itemNode = itemNode as? ItemListItemNode, let tag = itemNode.tag, tag.isEqual(to: focusOnItemTag) {
                        didFocusOnItem = true
                        itemNode.displayHighlight()
                    }
                }
            }
        }
    }
    
    return controller
}

public final class ThemeSettingsCrossfadeController: ViewController {
    private var snapshotView: UIView?
    
    private var topSnapshotView: UIView?
    private var bottomSnapshotView: UIView?
    private var sideSnapshotView: UIView?
    
    private var leftSnapshotView: UIView?
    private var rightSnapshotView: UIView?
    
    var didAppear: (() -> Void)?
    
    public init(view: UIView? = nil, topOffset: CGFloat? = nil, bottomOffset: CGFloat? = nil, leftOffset: CGFloat? = nil, sideInset: CGFloat = 0.0) {
        if let view = view {
            if let leftOffset = leftOffset {
                if let view = view.snapshotView(afterScreenUpdates: false) {
                    let clipView = UIView()
                    clipView.clipsToBounds = true
                    clipView.addSubview(view)
                    
                    view.clipsToBounds = true
                    view.contentMode = .topLeft
                    
                    if let topOffset = topOffset, let bottomOffset = bottomOffset {
                        var frame = view.frame
                        frame.origin.y = topOffset
                        frame.size.width = leftOffset + sideInset
                        frame.size.height = bottomOffset - topOffset
                        clipView.frame = frame
                        
                        frame = view.frame
                        frame.origin.y = -topOffset
                        frame.size.width = leftOffset + sideInset
                        frame.size.height = bottomOffset
                        view.frame = frame
                    }
                
                    self.sideSnapshotView = clipView
                }
            }
            
            if sideInset > 0.0 {
                if let view = view.snapshotView(afterScreenUpdates: false), leftOffset == nil {
                    let clipView = UIView()
                    clipView.clipsToBounds = true
                    clipView.addSubview(view)
                    
                    view.clipsToBounds = true
                    view.contentMode = .topLeft
                    
                    if let topOffset = topOffset, let bottomOffset = bottomOffset {
                        var frame = view.frame
                        frame.origin.y = topOffset
                        frame.size.width = sideInset
                        frame.size.height = bottomOffset - topOffset
                        clipView.frame = frame
                        
                        frame = view.frame
                        frame.origin.y = -topOffset
                        frame.size.width = sideInset
                        frame.size.height = bottomOffset
                        view.frame = frame
                    }
                
                    self.leftSnapshotView = clipView
                }
                if let view = view.snapshotView(afterScreenUpdates: false) {
                    let clipView = UIView()
                    clipView.clipsToBounds = true
                    clipView.addSubview(view)
                    
                    view.clipsToBounds = true
                    view.contentMode = .topRight
                    
                    if let topOffset = topOffset, let bottomOffset = bottomOffset {
                        var frame = view.frame
                        frame.origin.x = frame.width - sideInset
                        frame.origin.y = topOffset
                        frame.size.width = sideInset
                        frame.size.height = bottomOffset - topOffset
                        clipView.frame = frame
                        
                        frame = view.frame
                        frame.origin.y = -topOffset
                        frame.size.width = sideInset
                        frame.size.height = bottomOffset
                        view.frame = frame
                    }
                
                    self.rightSnapshotView = clipView
                }
            }
            
            if let view = view.snapshotView(afterScreenUpdates: false) {
                view.clipsToBounds = true
                view.contentMode = .top
                if let topOffset = topOffset {
                    var frame = view.frame
                    frame.size.height = topOffset
                    view.frame = frame
                }
                self.topSnapshotView = view
            }
            
            if let view = view.snapshotView(afterScreenUpdates: false) {
                view.clipsToBounds = true
                view.contentMode = .bottom
                if let bottomOffset = bottomOffset {
                    var frame = view.frame
                    frame.origin.y = bottomOffset
                    frame.size.height -= bottomOffset
                    view.frame = frame
                }
                self.bottomSnapshotView = view
            }
        } else {
            self.snapshotView = UIScreen.main.snapshotView(afterScreenUpdates: false)
        }
        super.init(navigationBarPresentationData: nil)
        
        self.statusBar.statusBarStyle = .Ignore
    }
    
    required public init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override public func loadDisplayNode() {
        self.displayNode = ViewControllerTracingNode()
        
        self.displayNode.backgroundColor = nil
        self.displayNode.isOpaque = false
        self.displayNode.isUserInteractionEnabled = false
        if let snapshotView = self.snapshotView {
            self.displayNode.view.addSubview(snapshotView)
        }
        if let topSnapshotView = self.topSnapshotView {
            self.displayNode.view.addSubview(topSnapshotView)
        }
        if let bottomSnapshotView = self.bottomSnapshotView {
            self.displayNode.view.addSubview(bottomSnapshotView)
        }
        if let sideSnapshotView = self.sideSnapshotView {
             self.displayNode.view.addSubview(sideSnapshotView)
        }
        if let leftSnapshotView = self.leftSnapshotView {
             self.displayNode.view.addSubview(leftSnapshotView)
        }
        if let rightSnapshotView = self.rightSnapshotView {
             self.displayNode.view.addSubview(rightSnapshotView)
        }
    }
    
    override public func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        self.displayNode.layer.animateAlpha(from: 1.0, to: 0.0, duration: 0.3, removeOnCompletion: false, completion: { [weak self] _ in
            self?.presentingViewController?.dismiss(animated: false, completion: nil)
        })
        
        self.didAppear?()
    }
}

private final class ContextControllerContentSourceImpl: ContextControllerContentSource {
    let controller: ViewController
    weak var sourceNode: ASDisplayNode?
    
    let navigationController: NavigationController? = nil
    
    let passthroughTouches: Bool = false
    
    init(controller: ViewController, sourceNode: ASDisplayNode?) {
        self.controller = controller
        self.sourceNode = sourceNode
    }
    
    func transitionInfo() -> ContextControllerTakeControllerInfo? {
        let sourceNode = self.sourceNode
        return ContextControllerTakeControllerInfo(contentAreaInScreenSpace: CGRect(origin: CGPoint(), size: CGSize(width: 10.0, height: 10.0)), sourceNode: { [weak sourceNode] in
            if let sourceNode = sourceNode {
                return (sourceNode.view, sourceNode.bounds)
            } else {
                return nil
            }
        })
    }
    
    func animatedIn() {
    }
}
