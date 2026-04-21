import Foundation
import TelegramPresentationData
import TelegramUIPreferences

private func localizedThemeSettingsFallback(strings: PresentationStrings, zhHans: String, zhHant: String? = nil, fallback: String) -> String {
    let languageCode = strings.baseLanguageCode.lowercased()
    if languageCode == "zh" || languageCode.hasPrefix("zh-hans") || languageCode.hasPrefix("zh-cn") || languageCode.hasPrefix("zh-sg") {
        return zhHans
    } else if languageCode.hasPrefix("zh-hant") || languageCode.hasPrefix("zh-tw") || languageCode.hasPrefix("zh-hk") || languageCode.hasPrefix("zh-mo") {
        return zhHant ?? zhHans
    } else {
        return fallback
    }
}

func localizedAppearanceStylePresetTitle(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "风格预设", zhHant: "風格預設", fallback: "Style Preset")
}

func localizedAppearancePresetTitle(_ preset: TelegramAppearancePreset, strings: PresentationStrings) -> String {
    switch preset {
    case .default:
        return strings.Appearance_AppIconDefault
    case .paper:
        return localizedThemeSettingsFallback(strings: strings, zhHans: "纸感", zhHant: "紙感", fallback: "Paper")
    case .blackGold:
        return localizedThemeSettingsFallback(strings: strings, zhHans: "黑金", zhHant: "黑金", fallback: "Black Gold")
    }
}

func localizedAppearanceAppIconTitle(_ iconName: String, strings: PresentationStrings) -> String {
    switch iconName {
    case "PaperIcon":
        return localizedThemeSettingsFallback(strings: strings, zhHans: "纸感", zhHant: "紙感", fallback: "Paper")
    case "BlackGoldIcon":
        return localizedThemeSettingsFallback(strings: strings, zhHans: "黑金", zhHant: "黑金", fallback: "Black Gold")
    case "MinimalIcon":
        return localizedThemeSettingsFallback(strings: strings, zhHans: "极简", zhHant: "極簡", fallback: "Minimal")
    case "RetroIcon":
        return localizedThemeSettingsFallback(strings: strings, zhHans: "复古", zhHant: "復古", fallback: "Retro")
    default:
        return iconName
    }
}

func localizedRootTabsSummary(visibleCount: Int, strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "\(visibleCount) 个标签页", zhHant: "\(visibleCount) 個標籤頁", fallback: "\(visibleCount) \(strings.PeerInfo_Topics_Tabs)")
}

func localizedRootTabTitle(_ tab: TelegramRootTab, strings: PresentationStrings) -> String {
    switch tab {
    case .contacts:
        return strings.Contacts_TabTitle
    case .calls:
        return strings.Calls_TabTitle
    case .chats:
        return strings.DialogList_TabTitle
    case .settings:
        return strings.Settings_Title
    }
}

func localizedRootTabsVisibleHeader(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "显示中的标签页", zhHant: "顯示中的標籤頁", fallback: "VISIBLE TABS")
}

func localizedRootTabsHiddenHeader(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "隐藏的标签页", zhHant: "隱藏的標籤頁", fallback: "HIDDEN TABS")
}

func localizedRootTabsRequiredLabel(index: Int, strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "\(index) - 必需", zhHant: "\(index) - 必需", fallback: "\(index) - Required")
}

func localizedRootTabsVisibleInfo(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "拖动右侧排序柄可以调整显示顺序，点按右侧按钮可以隐藏标签页。设置页会始终保持显示，方便你返回这里。", zhHant: "拖動右側排序柄可以調整顯示順序，點按右側按鈕可以隱藏標籤頁。設定頁會始終保持顯示，方便你返回這裡。", fallback: "Drag the handle on the right to reorder visible tabs, and use the button on the right to hide tabs. Settings always stays visible so you can get back here.")
}

func localizedRootTabsHiddenEmptyInfo(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "目前所有可用标签页都已显示。", zhHant: "目前所有可用標籤頁都已顯示。", fallback: "All available tabs are currently visible.")
}

func localizedRootTabsHiddenInfo(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "点按右侧显示按钮，可以把它重新显示到标签栏末尾。", zhHant: "點按右側顯示按鈕，可以把它重新顯示到標籤列末尾。", fallback: "Use the Show button on the right to add a hidden tab back to the end of the tab bar.")
}

func localizedRootTabsRestoreDefaultTitle(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "恢复默认标签页", zhHant: "恢復預設標籤頁", fallback: "Restore Default Tabs")
}

func localizedRootTabsShowAction(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "显示", zhHant: "顯示", fallback: "Show")
}

func localizedRootTabsHideAction(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "隐藏", zhHant: "隱藏", fallback: "Hide")
}

func localizedRootTabsPinnedAction(strings: PresentationStrings) -> String {
    return localizedThemeSettingsFallback(strings: strings, zhHans: "固定", zhHant: "固定", fallback: "Pinned")
}
