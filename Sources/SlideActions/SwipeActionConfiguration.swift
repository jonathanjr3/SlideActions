//
//  SwipeActionConfiguration.swift
//  SlideActions
//

import SwiftUI

/// How a swipe action behaves and looks. Make one and reuse it for every row that swipes the same way.
public struct SwipeActionConfiguration: Sendable {
    /// The edge the swipe starts from: `.leading` swipes towards the trailing edge.
    public var edge: HorizontalEdge
    /// How far the content must be dragged, in points, for releasing it to trigger the action.
    public var triggerDistance: CGFloat
    /// How far the content slides, in points, before it starts resisting.
    public var maxReveal: CGFloat
    /// Whether the hint is blurred until the swipe reaches `triggerDistance`.
    public var blursHint: Bool
    /// The feedback played when the swipe reaches or leaves `triggerDistance`, or `nil` for none.
    public var haptic: SensoryFeedback?

    public init(
        edge: HorizontalEdge = .leading,
        triggerDistance: CGFloat = 50,
        maxReveal: CGFloat = 60,
        blursHint: Bool = true,
        haptic: SensoryFeedback? = .impact
    ) {
        self.edge = edge
        self.triggerDistance = triggerDistance
        self.maxReveal = maxReveal
        self.blursHint = blursHint
        self.haptic = haptic
    }

    /// A swipe from the leading edge, like swipe to reply in a messaging app.
    public static let `default` = SwipeActionConfiguration()
}
