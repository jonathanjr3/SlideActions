//
//  SwipeToActionModifier.swift
//  SlideActions
//
//  Created by Jonathan Rajya on 09/10/2025.
//

import SwiftUI

public struct SwipeToActionModifier<Hint: View, Background: View>: ViewModifier {
    // Config
    private let edge: HorizontalEdge
    private let trigger: CGFloat
    private let maxReveal: CGFloat
    private let enabled: Bool
    private let hint: () -> Hint
    private let onTrigger: () -> Void
    private let hapticEffect: SensoryFeedback
    private let shouldBlurHint: Bool
    private let backgroundView: Background

    private let accessibilityActionName: Text?

    @Environment(\.layoutDirection) private var layoutDirection

    // State
    @State private var offset: CGFloat = 0
    @State private var heldPulled: CGFloat = 0 // persist peak while finger rests
    @State private var hapticTrigger: Bool = false
    @State private var scalePopAnimationTrigger: Bool = false

    // Hard ceiling for elastic tail beyond maxReveal
    private let elasticCap: CGFloat = 36

    // Rubber-band mapping similar to UIScrollView.
    // f(x, d, c) = (x * d * c) / (d + c * x)
    private func rubberBand(_ extra: CGFloat, dim: CGFloat, c: CGFloat = 0.55) -> CGFloat {
        guard extra > 0 else { return 0 }
        return (extra * dim * c) / (dim + c * extra)
    }

    private func remap01(_ x: CGFloat, start: CGFloat) -> CGFloat {
        let t = (x - start) / (1 - start)
        return min(max(t, 0), 1) // clamp
    }

    private func smoothstep(_ t: CGFloat) -> CGFloat { // 3t^2 - 2t^3
        t * t * (3 - 2 * t)
    }

    // choose when visuals begin, e.g. 0.25
    private let start: CGFloat = 0.65
    private var progress: CGFloat { min(max(0, abs(offset) / trigger), 1) }
    private var eased: CGFloat { smoothstep(remap01(progress, start: start)) }
    private var hintOpacity: CGFloat { 0.2 + 0.8 * eased }
    private var hintScale: CGFloat { 0.2 + 0.8 * eased }
    private var blurRadius: CGFloat {
        guard shouldBlurHint else { return 0 }
        return progress == 1 ? 0 : progress
    }
    private let isSwiping: Binding<Bool>
    private let swipeProgress: Binding<CGFloat> // 0...1

    public init(
        edge: HorizontalEdge = .leading,
        trigger: CGFloat = 50,
        maxReveal: CGFloat = 60,
        enabled: Bool = true,
        shouldBlurHint: Bool = true,
        isSwiping: Binding<Bool> = .constant(false),
        swipeProgress: Binding<CGFloat> = .constant(0),
        backgroundView: Background = Color.clear,
        accessibilityActionName: Text? = nil,
        hapticEffect: SensoryFeedback,
        @ViewBuilder hint: @escaping () -> Hint,
        onTrigger: @escaping () -> Void
    ) {
        self.edge = edge
        self.trigger = trigger
        self.maxReveal = maxReveal
        self.enabled = enabled
        self.shouldBlurHint = shouldBlurHint
        self.isSwiping = isSwiping
        self.swipeProgress = swipeProgress
        self.backgroundView = backgroundView
        self.accessibilityActionName = accessibilityActionName
        self.hapticEffect = hapticEffect
        self.hint = hint
        self.onTrigger = onTrigger
    }

    public func body(content: Content) -> some View {
        // Touches are measured from the left whatever the layout direction, but `offset(x:)` follows it.
        let sign: CGFloat = (edge == .leading) == (layoutDirection == .leftToRight) ? 1 : -1

        ZStack(alignment: edge == .leading ? .leading : .trailing) {
            hint()
                .opacity(progress == 0 ? 0 : hintOpacity)
                .scaleEffect(hintScale)
                .blur(radius: blurRadius)
                .modifier(PopEffect(trigger: scalePopAnimationTrigger))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: edge == .leading ? .leading : .trailing)
                .background { backgroundView }

            content
                .offset(x: offset)
                .animation(.interactiveSpring(), value: offset)
        }
        .contentShape(Rectangle())
        .gesture(
            PanGesture(isEnabled: enabled, direction: sign) { pan in
                guard let view = pan.view else { return }

                switch pan.state {
                case .changed:
                    if !isSwiping.wrappedValue { isSwiping.wrappedValue = true }
                    let vx = sign * pan.velocity(in: view).x
                    let resting = abs(vx) < 5 // finger down, nearly idle

                    // Signed drag toward the edge.
                    let dx = sign * pan.translation(in: view).x

                    // Tight rubber-band: small dimension, hard cap.
                    let tightDim: CGFloat = 20 // lower => stiffer
                    let base = min(max(dx, 0), maxReveal)
                    let extra = max(0, dx - maxReveal)
                    let elastic = min(rubberBand(extra, dim: tightDim), elasticCap)

                    var pulled = base + elastic

                    // Hold peak when resting beyond the threshold.
                    if resting && dx > maxReveal {
                        pulled = max(heldPulled, pulled)
                    }
                    heldPulled = pulled

                    offset = (edge == .leading) ?  pulled : -pulled
                    let p = min(max(abs(offset) / trigger, 0), 1)
                    if swipeProgress.wrappedValue != p { swipeProgress.wrappedValue = p }

                case .ended, .cancelled, .failed:
                    // The system cancels a swipe for its own reasons, such as an incoming call.
                    if pan.state == .ended, abs(offset) >= trigger { onTrigger() }
                    offset = 0
                    heldPulled = 0
                    isSwiping.wrappedValue = false
                    swipeProgress.wrappedValue = 0

                default:
                    break
                }
            }
        )
        .onChange(of: progress, { oldValue, newValue in
            if (oldValue == 1 && newValue != 1) || (newValue == 1 && oldValue != 1) {
                hapticTrigger.toggle()
                if newValue == 1 { scalePopAnimationTrigger.toggle() }
            }
        })
        .sensoryFeedback(hapticEffect, trigger: hapticTrigger)
        .accessibilityActions {
            if enabled, let accessibilityActionName {
                Button(action: onTrigger) { accessibilityActionName }
            }
        }
    }
}

/// Briefly scales the content up each time `trigger` changes.
private struct PopEffect: ViewModifier {
    let trigger: Bool

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 1.0, trigger: trigger) { content, scale in
            content.scaleEffect(scale)
        } keyframes: { _ in
            SpringKeyframe(1.3, duration: 0.18) // up
            SpringKeyframe(0.98, duration: 0.12) // slight undershoot
            SpringKeyframe(1.00, duration: 0.10) // settle
        }
    }
}

public extension View {
    func swipeToAction<Hint: View, Background: View>(
        edge: HorizontalEdge = .leading,
        trigger: CGFloat = 50,
        maxReveal: CGFloat = 60,
        enabled: Bool = true,
        shouldBlurHint: Bool = true,
        isSwiping: Binding<Bool> = .constant(false),
        swipeProgress: Binding<CGFloat> = .constant(0),
        backgroundView: Background = Color.clear,
        accessibilityActionName: Text? = nil,
        hapticEffect: SensoryFeedback = .impact,
        @ViewBuilder hint: @escaping () -> Hint,
        onTrigger: @escaping () -> Void
    ) -> some View {
        modifier(SwipeToActionModifier(edge: edge,
                                       trigger: trigger,
                                       maxReveal: maxReveal,
                                       enabled: enabled,
                                       shouldBlurHint: shouldBlurHint,
                                       isSwiping: isSwiping,
                                       swipeProgress: swipeProgress,
                                       backgroundView: backgroundView,
                                       accessibilityActionName: accessibilityActionName,
                                       hapticEffect: hapticEffect,
                                       hint: hint,
                                       onTrigger: onTrigger))
    }
}
