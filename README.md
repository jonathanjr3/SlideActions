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
    _ configuration: SwipeActionConfiguration = .default,
    progress: Binding<CGFloat>? = nil,
    accessibilityName: Text? = nil,
    @ViewBuilder hint: () -> Hint,
    @ViewBuilder background: () -> Background,   // optional: there's an overload without it
    onTrigger: @escaping () -> Void
) -> some View
```

- `configuration`: How the swipe behaves and looks. See below.
- `progress`: Receives how far the swipe has got, from 0 to 1. It's 0 when the view isn't being swiped.
- `accessibilityName`: The name of an action that lets VoiceOver users trigger this without swiping. Default is `nil`, which adds no action.
- `hint`: A view shown in the space the content slides out of. Its opacity and scale animate with the swipe progress.
- `background`: A view shown behind the hint during the swipe.
- `onTrigger`: Called when the user drags past the trigger distance and releases.

To turn the swipe off, use `.disabled(_:)`. That also disables any controls inside the view.

### `SwipeActionConfiguration`

The settings that tend to be shared by every row that swipes the same way. Make one and reuse it.

- `edge`: The edge the swipe starts from, `.leading` or `.trailing`. Default is `.leading`.
- `triggerDistance`: The drag distance (in points) required to trigger the action. Default is `50`.
- `maxReveal`: The distance (in points) the content slides before it starts resisting. Default is `60`.
- `blursHint`: Whether the hint is blurred until the swipe reaches the trigger distance. Default is `true`.
- `haptic`: The `SensoryFeedback` played when the swipe reaches or leaves the trigger distance, or `nil` for none. Default is `.impact`.

### Example:

```swift
import SlideActions
import SwiftUI

extension SwipeActionConfiguration {
    static let reply = SwipeActionConfiguration(triggerDistance: 45, maxReveal: 50)
}

struct DemoRow: View {
    @State private var didReply = false

    var body: some View {
        Text("Swipe me")
            .padding(12)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .swipeToAction(.reply, accessibilityName: Text("Reply")) {
                Image(systemName: "arrowshape.turn.up.left.fill").font(.headline)
            } onTrigger: {
                didReply = true
            }
    }
}
```

## Migrating from 1.x

- Move `edge`, `trigger`, `maxReveal`, `shouldBlurHint` and `hapticEffect` into a `SwipeActionConfiguration`. `trigger` is now `triggerDistance`, `shouldBlurHint` is `blursHint`, and `hapticEffect` is `haptic`.
- Replace `enabled: false` with `.disabled(true)`.
- Replace `isSwiping` with `progress`: the view is being swiped while it's above 0.
- Replace `backgroundView:` with the `background` view builder.
- `accessibilityActionName` is now `accessibilityName`.
