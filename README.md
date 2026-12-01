# iOS apps

This repository holds two independent Xcode projects:

- [**Atsu**](#atsu-atsumoe-app): an app for https://atsu.moe (`AtsuMoe.xcodeproj`)
- [**Flappy Bird**](#flappy-bird-for-ios-27): a SpriteKit game (`FlappyBird.xcodeproj`)

## Atsu (atsu.moe app)

A native SwiftUI shell around https://atsu.moe built on WebKit.

### Features

- Full-screen site with a native loading bar and pull-to-refresh
- Swipe from the screen edge to go back or forward; floating Back and Home buttons appear once you've navigated
- Sign-ins and cookies persist between launches
- Reopens the last atsu.moe page you were on
- Links to other websites open in Safari. Redirects and sign-in flows stay in the app so they can return to atsu.moe
- `target="_blank"` links, JavaScript alerts and confirms, file uploads and inline video work
- Shows an offline screen with **Try Again** instead of a blank page
- Rotates to landscape for reading, and runs on iPad
- Recovers automatically if iOS kills the web process in the background

### Running

1. Open `AtsuMoe.xcodeproj` in Xcode 27.
2. Select the **AtsuMoe** scheme and an iOS 27 simulator or device.
3. Press **Run**.

For a physical device, set your team under *Signing & Capabilities* and
change the bundle identifier `com.example.AtsuMoe` to one you own.

### Customising

- Site URL, hosts that stay in the app and user agent: `AtsuMoe/AppConfig.swift`
- App icon: drop a 1024x1024 PNG into `AtsuMoe/Assets.xcassets/AppIcon.appiconset`
- Tint colour: `AtsuMoe/Assets.xcassets/AccentColor.colorset`

| File | Purpose |
| --- | --- |
| `AtsuMoe/AtsuMoeApp.swift` | App entry point |
| `AtsuMoe/AppConfig.swift` | Home URL and in-app host list |
| `AtsuMoe/Browser.swift` | Owns the `WKWebView`: navigation policy, state, dialogs, refresh |
| `AtsuMoe/WebView.swift` | SwiftUI wrapper for the web view |
| `AtsuMoe/ContentView.swift` | Progress bar, floating controls and offline screen |

## Flappy Bird for iOS 27

A from-scratch Flappy Bird remake built with SwiftUI and SpriteKit.
Every sprite is drawn in code, so there are no image assets to manage.

### Requirements

- Xcode 27 (or any Xcode that ships the iOS 27 SDK)
- An iPhone or simulator running iOS 27

### Running

1. Open `FlappyBird.xcodeproj` in Xcode.
2. Select the **FlappyBird** scheme and an iOS 27 simulator or device.
3. Press **Run**.

For a physical device, set your own team under *Signing & Capabilities*
and change the bundle identifier if `com.example.FlappyBird` is taken.

### How to play

- Tap anywhere to start, then tap to flap.
- Pass between the pipes to score. The game speeds up slightly as you go.
- Hitting a pipe or the ground ends the round. Tap **Play Again** or anywhere on the screen to retry.
- Your best score is saved between launches, and medals unlock at 10, 20, 30 and 40 points.

### Project layout

| File | Purpose |
| --- | --- |
| `FlappyBird/FlappyBirdApp.swift` | App entry point |
| `FlappyBird/ContentView.swift` | SwiftUI shell: hosts the SpriteKit scene and draws the score, tap hint and game-over card |
| `FlappyBird/GameScene.swift` | SpriteKit scene: bird, pipes, ground, physics, scoring and haptics |
| `FlappyBird/GameState.swift` | Observable model shared between the scene and the SwiftUI overlay |
