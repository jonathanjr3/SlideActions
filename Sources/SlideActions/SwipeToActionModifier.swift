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
    
    // State
    @State private var offset: CGFloat = 0
    @State private var didTrigger = false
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
        self.hapticEffect = hapticEffect
        self.hint = hint
        self.onTrigger = onTrigger
    }
    
    public func body(content: Content) -> some View {
        let sign: CGFloat = edge == .leading ? 1 : -1
        
        ZStack(alignment: edge == .leading ? .leading : .trailing) {
            hint()
                .opacity(progress == 0 ? 0 : hintOpacity)
                .scaleEffect(hintScale)
                .blur(radius: blurRadius)
                .keyframeAnimator(
                    initialValue: 1.0,
                    trigger: scalePopAnimationTrigger,
                    content: { content, value in
                        content
                            .scaleEffect(value)
                    },
                    keyframes: { _ in
                        KeyframeTrack(\.self) {
                            SpringKeyframe(1.3, duration: 0.18) // up
                            SpringKeyframe(0.98,  duration: 0.12) // slight undershoot
                            SpringKeyframe(1.00,  duration: 0.10) // settle
                        }
                    }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: edge == .leading ? .leading : .trailing)
                .background { backgroundView }
            
            content
                .offset(x: offset)
                .animation(.interactiveSpring(), value: offset)
        }
        .contentShape(Rectangle())
        .gesture(
            PanGesture { pan in
                guard enabled, let view = pan.view else { return }
                
                switch pan.state {
                case .changed:
                    isSwiping.wrappedValue = true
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
                    swipeProgress.wrappedValue = p
                    
                case .ended, .cancelled, .failed:
                    let projected = max(0, sign * pan.predictedEndTranslation(in: view).width)
                    let capped = min(projected, maxReveal + elasticCap)
                    if capped > trigger { didTrigger.toggle(); onTrigger() }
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
                                       hapticEffect: hapticEffect,
                                       hint: hint,
                                       onTrigger: onTrigger))
    }
}
