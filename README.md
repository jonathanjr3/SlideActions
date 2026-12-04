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

## Demo
![Slide Action](Media/SlideActions.gif)

## API

### `View.swipeToAction(...)`

Attach a horizontal pan to reveal a hint and trigger an action after a
threshold.

```swift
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
    ) -> some View
```

- `edge`: Specifies the edge for the swipe gesture, either `.leading` or `.trailing`. Default is `.leading`.
- `trigger`: The drag distance (in points) required to trigger the action. Default is `50`.
- `maxReveal`: The maximum distance (in points) the content view will visually slide. Default is `60`.
- `enabled`: Enables or disables the swipe action for this view. Default is `true`.
- `shouldBlurHint`: If `true`, blurs the `hint` view as the user swipes, based on the progress. Default is `true`.
- `isSwiping`: A `Binding<Bool>` that indicates whether the view is currently being swiped.
- `swipeProgress`: A `Binding<CGFloat>` representing the current swipe progress (0...1).
- `backgroundView`: An optional background view shown behind the content during the swipe. Default is `Color.clear`.
- `accessibilityActionName`: The name of an action that lets VoiceOver users trigger this without swiping. Default is `nil`, which adds no action.
- `hapticEffect`: Specifies the `SensoryFeedback` to play when fully swiped. Default is `.impact`.
- `hint`: A closure returning a custom view that appears beneath the content during the swipe. Its opacity and scale animate with the swipe progress.
- `onTrigger`: Closure called when the user drags past the trigger threshold and releases.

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