# SlideActions

Edge-pan actions for any SwiftUI view. Works inside `ScrollView`. Requires iOS
18+. Uses `UIGestureRecognizerRepresentable` and `sensoryFeedback`.

This package is used to mimick 'swipe to reply' feature found in messaging apps
like iMessage and is **NOT** an alternative for
[`swipeActions`](https://developer.apple.com/documentation/SwiftUI/View/swipeActions(edge:allowsFullSwipe:content:)) provided by SwiftUI.

## Requirements

- iOS 18+
- SwiftUI

## Add via Swift Package Manager

- Xcode → Add Package Dependency → Add this URL:

```
https://github.com/jonathanjr3/SlideActions
```

## API

### `View.swipeToAction(...)`

Attach a horizontal pan to reveal a hint and trigger an action after a
threshold.

```swift
func swipeToAction<Hint: View>(
    edge: HorizontalEdge = .leading,
    trigger: CGFloat = 50,
    maxReveal: CGFloat = 60,
    enabled: Bool = true,
    shouldBlurHint: Bool = true,
    hapticEffect: SensoryFeedback = .impact,
    @ViewBuilder hint: @escaping () -> Hint,
    onTrigger: @escaping () -> Void
) -> some View
```

- `edge`: `.leading` or `.trailing`. Direction of the swipe.
- `trigger`: Points required to fire. Uses `50` by default.
- `maxReveal`: Max visual pull. Uses `60` by default.
- `enabled`: Enable/Disable swipe per row. `true` by default.
- `shouldBlurHint`: Blurs the view provided in `hint` based on slide progress. `true` by default
- `hapticEffect`: any `SensoryFeedback`. Played on trigger. Uses `.impact` by
  default.
- `hint`: custom view shown under content. Opacity and scale animate with
  progress.
- `onTrigger`: callback when threshold crosses.

### Example:

```swift
import SlideActions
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
