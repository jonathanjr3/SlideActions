//
//  PanGesture.swift
//  SlideActions
//
//  Created by Jonathan Rajya on 09/10/2025.
//


import SwiftUI

struct PanGesture: UIGestureRecognizerRepresentable {
    var handle: (UIPanGestureRecognizer) -> Void

    init(handle: @escaping (UIPanGestureRecognizer) -> Void) {
        self.handle = handle
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { .init() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let gesture = UIPanGestureRecognizer()
        gesture.delegate = context.coordinator
        gesture.isEnabled = true
        return gesture
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        handle(recognizer)
    }

    class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            false
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let panRecognizer = gestureRecognizer as? UIPanGestureRecognizer else { return false }

            let velocity = panRecognizer.velocity(in: gestureRecognizer.view)
            return abs(velocity.y) < abs(velocity.x)
        }
    }
}

extension UIPanGestureRecognizer {
    func predictedEndTranslation(in view: UIView?) -> CGSize {
        let translation = self.translation(in: view)
        let velocity = self.velocity(in: view)
        let decelerationRate = UIScrollView.DecelerationRate.normal.rawValue

        func projectedOffset(for velocity: CGFloat) -> CGFloat {
            velocity * decelerationRate / (1 - decelerationRate)
        }

        let projectedX = translation.x + projectedOffset(for: velocity.x)
        let projectedY = translation.y + projectedOffset(for: velocity.y)

        return CGSize(width: projectedX, height: projectedY)
    }
}
