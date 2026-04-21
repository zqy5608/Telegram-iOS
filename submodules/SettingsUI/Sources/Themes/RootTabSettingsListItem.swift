import Foundation
import UIKit
import Display
import AsyncDisplayKit
import SwiftSignalKit
import TelegramPresentationData
import ItemListUI

enum RootTabSettingsListItemActionStyle: Equatable {
    case accent
    case tinted
    case subdued
}

final class RootTabSettingsListItem: ListViewItem, ItemListItem {
    let presentationData: ItemListPresentationData
    let title: String
    let actionTitle: String
    let actionStyle: RootTabSettingsListItemActionStyle
    let action: (() -> Void)?
    let reorderable: Bool
    let sectionId: ItemListSectionId

    init(
        presentationData: ItemListPresentationData,
        title: String,
        actionTitle: String,
        actionStyle: RootTabSettingsListItemActionStyle,
        action: (() -> Void)?,
        reorderable: Bool,
        sectionId: ItemListSectionId
    ) {
        self.presentationData = presentationData
        self.title = title
        self.actionTitle = actionTitle
        self.actionStyle = actionStyle
        self.action = action
        self.reorderable = reorderable
        self.sectionId = sectionId
    }

    func nodeConfiguredForParams(async: @escaping (@escaping () -> Void) -> Void, params: ListViewItemLayoutParams, synchronousLoads: Bool, previousItem: ListViewItem?, nextItem: ListViewItem?, completion: @escaping (ListViewItemNode, @escaping () -> (Signal<Void, NoError>?, (ListViewItemApply) -> Void)) -> Void) {
        async {
            let node = RootTabSettingsListItemNode()
            let (layout, apply) = node.asyncLayout()(self, params, itemListNeighbors(item: self, topItem: previousItem as? ItemListItem, bottomItem: nextItem as? ItemListItem))

            node.contentSize = layout.contentSize
            node.insets = layout.insets

            Queue.mainQueue().async {
                completion(node, {
                    return (nil, { _ in apply() })
                })
            }
        }
    }

    func updateNode(async: @escaping (@escaping () -> Void) -> Void, node: @escaping () -> ListViewItemNode, params: ListViewItemLayoutParams, previousItem: ListViewItem?, nextItem: ListViewItem?, animation: ListViewItemUpdateAnimation, completion: @escaping (ListViewItemNodeLayout, @escaping (ListViewItemApply) -> Void) -> Void) {
        Queue.mainQueue().async {
            if let nodeValue = node() as? RootTabSettingsListItemNode {
                let makeLayout = nodeValue.asyncLayout()

                async {
                    let (layout, apply) = makeLayout(self, params, itemListNeighbors(item: self, topItem: previousItem as? ItemListItem, bottomItem: nextItem as? ItemListItem))
                    Queue.mainQueue().async {
                        completion(layout, { _ in
                            apply()
                        })
                    }
                }
            }
        }
    }

    var selectable: Bool {
        return false
    }
}

final class RootTabSettingsListItemNode: ListViewItemNode, ItemListItemNode {
    private let backgroundNode: ASDisplayNode
    private let topStripeNode: ASDisplayNode
    private let bottomStripeNode: ASDisplayNode
    private let maskNode: ASImageNode

    private let titleNode: TextNode
    private let actionButtonBackgroundNode: ASImageNode
    private let actionButtonTitleNode: TextNode
    private let actionButtonNode: HighlightTrackingButtonNode

    private var reorderControlNode: ItemListEditableReorderControlNode?

    private var item: RootTabSettingsListItem?

    var tag: ItemListItemTag? {
        return nil
    }

    override init(layerBacked: Bool = false, rotated: Bool = false, seeThrough: Bool = false) {
        self.backgroundNode = ASDisplayNode()
        self.backgroundNode.isLayerBacked = true

        self.topStripeNode = ASDisplayNode()
        self.topStripeNode.isLayerBacked = true

        self.bottomStripeNode = ASDisplayNode()
        self.bottomStripeNode.isLayerBacked = true

        self.maskNode = ASImageNode()
        self.maskNode.isUserInteractionEnabled = false

        self.titleNode = TextNode()
        self.titleNode.isUserInteractionEnabled = false

        self.actionButtonBackgroundNode = ASImageNode()
        self.actionButtonBackgroundNode.displaysAsynchronously = false

        self.actionButtonTitleNode = TextNode()
        self.actionButtonTitleNode.isUserInteractionEnabled = false

        self.actionButtonNode = HighlightTrackingButtonNode()

        super.init(layerBacked: layerBacked, rotated: rotated, seeThrough: seeThrough)

        self.actionButtonNode.highligthedChanged = { [weak self] highlighted in
            guard let self else {
                return
            }
            let alpha: CGFloat = highlighted ? 0.4 : 1.0
            if highlighted {
                self.actionButtonTitleNode.layer.removeAnimation(forKey: "opacity")
                self.actionButtonBackgroundNode.layer.removeAnimation(forKey: "opacity")
                self.actionButtonTitleNode.alpha = alpha
                self.actionButtonBackgroundNode.alpha = alpha
            } else {
                self.actionButtonTitleNode.alpha = alpha
                self.actionButtonBackgroundNode.alpha = alpha
                self.actionButtonTitleNode.layer.animateAlpha(from: 0.4, to: 1.0, duration: 0.2)
                self.actionButtonBackgroundNode.layer.animateAlpha(from: 0.4, to: 1.0, duration: 0.2)
            }
        }
        self.actionButtonNode.addTarget(self, action: #selector(self.actionButtonPressed), forControlEvents: .touchUpInside)

        self.addSubnode(self.titleNode)
        self.addSubnode(self.actionButtonBackgroundNode)
        self.addSubnode(self.actionButtonTitleNode)
        self.addSubnode(self.actionButtonNode)
    }

    func asyncLayout() -> (_ item: RootTabSettingsListItem, _ params: ListViewItemLayoutParams, _ neighbors: ItemListNeighbors) -> (ListViewItemNodeLayout, () -> Void) {
        let makeTitleLayout = TextNode.asyncLayout(self.titleNode)
        let makeActionTitleLayout = TextNode.asyncLayout(self.actionButtonTitleNode)
        let reorderControlLayout = ItemListEditableReorderControlNode.asyncLayout(self.reorderControlNode)

        return { item, params, neighbors in
            let titleFont = Font.regular(item.presentationData.fontSize.itemListBaseFontSize)
            let actionFont = Font.semibold(floor(item.presentationData.fontSize.itemListBaseFontSize * 15.0 / 17.0))

            let buttonTextColor: UIColor
            switch item.actionStyle {
            case .accent:
                buttonTextColor = .white
            case .tinted:
                buttonTextColor = item.presentationData.theme.list.itemAccentColor
            case .subdued:
                buttonTextColor = item.presentationData.theme.list.itemSecondaryTextColor
            }

            let (actionTitleLayout, actionTitleApply) = makeActionTitleLayout(TextNodeLayoutArguments(
                attributedString: NSAttributedString(string: item.actionTitle, font: actionFont, textColor: buttonTextColor),
                backgroundColor: nil,
                maximumNumberOfLines: 1,
                truncationType: .end,
                constrainedSize: CGSize(width: params.width, height: CGFloat.greatestFiniteMagnitude),
                alignment: .center,
                cutout: nil,
                insets: UIEdgeInsets()
            ))

            let actionButtonHeight: CGFloat = 28.0
            let actionButtonHorizontalInset: CGFloat = 13.0
            let actionButtonWidth = actionTitleLayout.size.width + actionButtonHorizontalInset * 2.0

            let reorderControlWidth: CGFloat
            let reorderControlSizeAndApply: (CGFloat, (CGFloat, Bool, ContainedViewLayoutTransition) -> ItemListEditableReorderControlNode)?
            if item.reorderable {
                let sizeAndApply = reorderControlLayout(item.presentationData.theme)
                reorderControlWidth = sizeAndApply.0
                reorderControlSizeAndApply = sizeAndApply
            } else {
                reorderControlWidth = 0.0
                reorderControlSizeAndApply = nil
            }

            let leftInset = params.leftInset + 16.0
            let rightInset = params.rightInset + 16.0
            let buttonSpacing: CGFloat = item.reorderable ? 8.0 : 0.0
            let titleRightInset = rightInset + actionButtonWidth + (item.reorderable ? reorderControlWidth + buttonSpacing : 0.0) + 10.0

            let (titleLayout, titleApply) = makeTitleLayout(TextNodeLayoutArguments(
                attributedString: NSAttributedString(string: item.title, font: titleFont, textColor: item.presentationData.theme.list.itemPrimaryTextColor),
                backgroundColor: nil,
                maximumNumberOfLines: 1,
                truncationType: .end,
                constrainedSize: CGSize(width: max(1.0, params.width - leftInset - titleRightInset), height: CGFloat.greatestFiniteMagnitude),
                alignment: .natural,
                cutout: nil,
                insets: UIEdgeInsets()
            ))

            let verticalInset: CGFloat = 14.0
            let height = max(50.0, verticalInset * 2.0 + titleLayout.size.height)
            let contentSize = CGSize(width: params.width, height: height)
            let insets = itemListNeighborsGroupedInsets(neighbors, params)
            let separatorHeight = UIScreenPixel

            return (ListViewItemNodeLayout(contentSize: contentSize, insets: insets), { [weak self] in
                guard let self else {
                    return
                }

                self.item = item

                let _ = titleApply()
                let _ = actionTitleApply()

                let itemBackgroundColor = item.presentationData.theme.list.itemBlocksBackgroundColor
                let itemSeparatorColor = item.presentationData.theme.list.itemBlocksSeparatorColor

                self.topStripeNode.backgroundColor = itemSeparatorColor
                self.bottomStripeNode.backgroundColor = itemSeparatorColor
                self.backgroundNode.backgroundColor = itemBackgroundColor

                if self.backgroundNode.supernode == nil {
                    self.insertSubnode(self.backgroundNode, at: 0)
                }
                if self.topStripeNode.supernode == nil {
                    self.insertSubnode(self.topStripeNode, aboveSubnode: self.backgroundNode)
                }
                if self.bottomStripeNode.supernode == nil {
                    self.insertSubnode(self.bottomStripeNode, aboveSubnode: self.topStripeNode)
                }
                if self.maskNode.supernode == nil {
                    self.insertSubnode(self.maskNode, aboveSubnode: self.bottomStripeNode)
                }

                let hasCorners = itemListHasRoundedBlockLayout(params)
                var hasTopCorners = false
                var hasBottomCorners = false
                switch neighbors.top {
                case .sameSection(false):
                    self.topStripeNode.isHidden = true
                default:
                    hasTopCorners = true
                    self.topStripeNode.isHidden = hasCorners
                }
                let bottomStripeInset: CGFloat
                switch neighbors.bottom {
                case .sameSection(false):
                    bottomStripeInset = leftInset
                    self.bottomStripeNode.isHidden = false
                default:
                    bottomStripeInset = 0.0
                    hasBottomCorners = true
                    self.bottomStripeNode.isHidden = hasCorners
                }

                self.maskNode.image = hasCorners ? PresentationResourcesItemList.cornersImage(item.presentationData.theme, top: hasTopCorners, bottom: hasBottomCorners, glass: true) : nil

                self.backgroundNode.frame = CGRect(origin: CGPoint(x: 0.0, y: -min(insets.top, separatorHeight)), size: CGSize(width: params.width, height: contentSize.height + min(insets.top, separatorHeight) + min(insets.bottom, separatorHeight)))
                self.maskNode.frame = self.backgroundNode.frame.insetBy(dx: params.leftInset, dy: 0.0)
                self.topStripeNode.frame = CGRect(origin: CGPoint(x: 0.0, y: -min(insets.top, separatorHeight)), size: CGSize(width: params.width, height: separatorHeight))
                self.bottomStripeNode.frame = CGRect(origin: CGPoint(x: bottomStripeInset, y: contentSize.height - separatorHeight), size: CGSize(width: params.width - bottomStripeInset - params.rightInset - 16.0, height: separatorHeight))

                let titleFrame = CGRect(origin: CGPoint(x: leftInset, y: floorToScreenPixels((height - titleLayout.size.height) / 2.0)), size: titleLayout.size)
                self.titleNode.frame = titleFrame

                let reorderFrame: CGRect
                if let reorderControlSizeAndApply {
                    let frame = CGRect(origin: CGPoint(x: params.width - params.rightInset - 16.0 - reorderControlWidth, y: floorToScreenPixels((height - height) / 2.0)), size: CGSize(width: reorderControlWidth, height: height))
                    reorderFrame = frame
                    let reorderControlNode: ItemListEditableReorderControlNode
                    if let current = self.reorderControlNode {
                        reorderControlNode = current
                    } else {
                        reorderControlNode = reorderControlSizeAndApply.1(height, false, .immediate)
                        self.reorderControlNode = reorderControlNode
                        self.addSubnode(reorderControlNode)
                    }
                    reorderControlNode.frame = frame
                } else {
                    reorderFrame = .zero
                    if let reorderControlNode = self.reorderControlNode {
                        self.reorderControlNode = nil
                        reorderControlNode.removeFromSupernode()
                    }
                }

                let actionButtonOriginX = item.reorderable ? reorderFrame.minX - buttonSpacing - actionButtonWidth : params.width - params.rightInset - 16.0 - actionButtonWidth
                let actionButtonFrame = CGRect(origin: CGPoint(x: actionButtonOriginX, y: floorToScreenPixels((height - actionButtonHeight) / 2.0)), size: CGSize(width: actionButtonWidth, height: actionButtonHeight))

                let buttonBackgroundColor: UIColor
                switch item.actionStyle {
                case .accent:
                    buttonBackgroundColor = item.presentationData.theme.list.itemAccentColor
                case .tinted:
                    buttonBackgroundColor = item.presentationData.theme.list.itemAccentColor.withAlphaComponent(item.presentationData.theme.overallDarkAppearance ? 0.25 : 0.12)
                case .subdued:
                    buttonBackgroundColor = item.presentationData.theme.list.itemSecondaryTextColor.withAlphaComponent(item.presentationData.theme.overallDarkAppearance ? 0.25 : 0.12)
                }

                self.actionButtonBackgroundNode.image = generateStretchableFilledCircleImage(diameter: actionButtonHeight, color: buttonBackgroundColor)
                self.actionButtonBackgroundNode.frame = actionButtonFrame
                self.actionButtonNode.frame = actionButtonFrame
                self.actionButtonNode.isUserInteractionEnabled = item.action != nil
                self.actionButtonNode.accessibilityLabel = item.actionTitle
                self.actionButtonNode.accessibilityTraits = item.action != nil ? .button : .notEnabled

                self.actionButtonTitleNode.frame = CGRect(origin: CGPoint(x: actionButtonFrame.minX + floorToScreenPixels((actionButtonFrame.width - actionTitleLayout.size.width) / 2.0), y: actionButtonFrame.minY + floorToScreenPixels((actionButtonFrame.height - actionTitleLayout.size.height) / 2.0) + 1.0), size: actionTitleLayout.size)

                let actionAlpha: CGFloat = item.action != nil ? 1.0 : 0.65
                self.actionButtonBackgroundNode.alpha = actionAlpha
                self.actionButtonTitleNode.alpha = actionAlpha
            })
        }
    }

    override func isReorderable(at point: CGPoint) -> Bool {
        if let reorderControlNode = self.reorderControlNode, reorderControlNode.frame.contains(point) {
            return true
        } else {
            return false
        }
    }

    @objc private func actionButtonPressed() {
        self.item?.action?()
    }
}
