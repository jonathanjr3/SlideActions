# EdgeActionsKit

Edge-pan actions for any SwiftUI view. Works inside `ScrollView`. iOS 18+. Uses `UIGestureRecognizerRepresentable` and `sensoryFeedback`. ([Apple Developer][1])

## Requirements

* iOS 18+ · SwiftUI · Swift 6. ([Apple Developer][1])

## Add via Swift Package Manager

* Xcode → Add Package Dependency → repo URL. ([Apple Developer][2])

## API

### `View.swipeToAction(...)`

Attach a horizontal pan to reveal a hint and trigger an action after a threshold.

```swift
public extension View {
    func swipeToAction<Hint: View>(
        edge: HorizontalEdge = .leading,
        trigger: CGFloat = 50,
        maxReveal: CGFloat = 60,
        enabled: Bool = true,
        hapticEffect: SensoryFeedback = .impact,
        @ViewBuilder hint: @escaping () -> Hint,
        onTrigger: @escaping () -> Void
    ) -> some View
}
```

* `edge`: `.leading` or `.trailing`. Direction of the swipe. ([Apple Developer][3])
* `trigger`: points required to fire.
* `maxReveal`: max visual pull.
* `enabled`: gate swipe per row.
* `hapticEffect`: any `SensoryFeedback`. Played on trigger. ([Apple Developer][4])
* `hint`: custom view shown under content. Opacity and scale animate with progress.
* `onTrigger`: callback when threshold crosses (uses velocity-projected end).

### Example: generic view

```swift
import EdgeActionsKit
import SwiftUI

struct DemoRow: View {
    @State private var didReply = false

    var body: some View {
        Text("Swipe me")
            .padding(12)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .swipeToAction(
                edge: .leading,
                trigger: 45,
                maxReveal: 50,
                enabled: true,
                hapticEffect: .impact,
                hint: {
                    Image(systemName: "arrowshape.turn.up.left.fill").font(.headline)
                },
                onTrigger: { didReply = true }
            )
    }
}
```
