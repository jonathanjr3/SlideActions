//
//  SwipeToActionModifier.swift
//  SlideActions
//
//  Created by Jonathan Rajya on 09/10/2025.
//

import SwiftUI

struct SwipeToActionModifier<Hint: View, Background: View>: ViewModifier {
    let configuration: SwipeActionConfiguration
    /// Where to report how far the swipe has got, from 0 to 1.
    let progressBinding: Binding<CGFloat>?
    let accessibilityName: Text?
    let hint: Hint
    let background: Background
    let onTrigger: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var layoutDirection

    // State
    @State private var offset: CGFloat = 0
    @State private var heldPulled: CGFloat = 0 // persist peak while finger rests
    @State private var hapticTrigger: Bool = false
    @State private var scalePopAnimationTrigger: Bool = false

    private var edge: HorizontalEdge { configuration.edge }
    private var trigger: CGFloat { configuration.triggerDistance }
    private var maxReveal: CGFloat { configuration.maxReveal }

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
        guard configuration.blursHint else { return 0 }
        return progress == 1 ? 0 : progress
    }

    func body(content: Content) -> some View {
        // Touches are measured from the left whatever the layout direction, but `offset(x:)` follows it.
        let sign: CGFloat = (edge == .leading) == (layoutDirection == .leftToRight) ? 1 : -1

        ZStack(alignment: edge == .leading ? .leading : .trailing) {
            hint
                .opacity(progress == 0 ? 0 : hintOpacity)
                .scaleEffect(hintScale)
                .blur(radius: blurRadius)
                .modifier(PopEffect(trigger: scalePopAnimationTrigger))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: edge == .leading ? .leading : .trailing)
                .background { background }

            content
                .offset(x: offset)
                .animation(.interactiveSpring(), value: offset)
        }
        .contentShape(Rectangle())
        .gesture(
            PanGesture(isEnabled: isEnabled, direction: sign) { pan in
                guard let view = pan.view else { return }

                switch pan.state {
                case .changed:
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
                    if let progressBinding, progressBinding.wrappedValue != p { progressBinding.wrappedValue = p }

                case .ended, .cancelled, .failed:
                    // The system cancels a swipe for its own reasons, such as an incoming call.
                    if pan.state == .ended, abs(offset) >= trigger { onTrigger() }
                    offset = 0
                    heldPulled = 0
                    progressBinding?.wrappedValue = 0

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
        .sensoryFeedback(trigger: hapticTrigger) { _, _ in configuration.haptic }
        .accessibilityActions {
            if isEnabled, let accessibilityName {
                Button(action: onTrigger) { accessibilityName }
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
    /// Slides the view when it's swiped from `configuration.edge`, revealing `hint`, and calls `onTrigger` if it's
    /// released past `configuration.triggerDistance`. Turn it off with `.disabled(_:)`.
    ///
    /// - Parameters:
    ///   - configuration: How the swipe behaves and looks.
    ///   - progress: Receives how far the swipe has got, from 0 to 1. It's 0 when the view isn't being swiped.
    ///   - accessibilityName: The name of an action that lets VoiceOver users trigger it without swiping,
    ///     or `nil` for none.
    ///   - hint: Shown in the space the view slides out of. It fades and grows in as the swipe nears the trigger.
    ///   - background: Shown behind the hint.
    ///   - onTrigger: Called when the view is released past the trigger.
    func swipeToAction<Hint: View, Background: View>(
        _ configuration: SwipeActionConfiguration = .default,
        progress: Binding<CGFloat>? = nil,
        accessibilityName: Text? = nil,
        @ViewBuilder hint: () -> Hint,
        @ViewBuilder background: () -> Background,
        onTrigger: @escaping () -> Void
    ) -> some View {
        modifier(SwipeToActionModifier(
            configuration: configuration,
            progressBinding: progress,
            accessibilityName: accessibilityName,
            hint: hint(),
            background: background(),
            onTrigger: onTrigger
        ))
    }

    /// Slides the view when it's swiped from `configuration.edge`, revealing `hint`, and calls `onTrigger` if it's
    /// released past `configuration.triggerDistance`. Turn it off with `.disabled(_:)`.
    ///
    /// - Parameters:
    ///   - configuration: How the swipe behaves and looks.
    ///   - progress: Receives how far the swipe has got, from 0 to 1. It's 0 when the view isn't being swiped.
    ///   - accessibilityName: The name of an action that lets VoiceOver users trigger it without swiping,
    ///     or `nil` for none.
    ///   - hint: Shown in the space the view slides out of. It fades and grows in as the swipe nears the trigger.
    ///   - onTrigger: Called when the view is released past the trigger.
    func swipeToAction<Hint: View>(
        _ configuration: SwipeActionConfiguration = .default,
        progress: Binding<CGFloat>? = nil,
        accessibilityName: Text? = nil,
        @ViewBuilder hint: () -> Hint,
        onTrigger: @escaping () -> Void
    ) -> some View {
        swipeToAction(
            configuration,
            progress: progress,
            accessibilityName: accessibilityName,
            hint: hint,
            background: { EmptyView() },
            onTrigger: onTrigger
        )
    }
}
