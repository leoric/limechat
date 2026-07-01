# LimeChat

LimeChat is an IRC client for Mac OS X.

* One window for multiple servers.
* Rich keyboard shortcuts for your comfortable operations.
* Fast and stable.

## Building

LimeChat requires Xcode 12.2 or newer and targets macOS 11 or newer.
The release build is a Universal Binary for Apple silicon and Intel Macs.

```sh
rake verify
```

For local launch testing, `rake sign_ad_hoc` applies an ad-hoc signature with
Hardened Runtime and the app's sandbox entitlements. Developer ID signing and
notarization require credentials from an Apple Developer account and are not
performed by this task.

The phase-one direct-distribution build intentionally disables the legacy
Sparkle 1.5 updater because the bundled framework is Intel-only. Updates must
be installed manually until the project migrates to Sparkle 2.

## Author

* Satoshi Nakagawa http://github.com/psychs
* ##limechat on chat.freenode.net

## Thanks To

* Allan Odgaard  (WebViewAutoScroll and TextMate logo)
* Atsuhisa Shimazawa  (Badge images)
* Dustin Voss  (AsyncSocket)
* Eloy Duran  (RubyCocoa, crash reporter, Growl notifier, preferences patches)
* Evan Phoenix  (Inline images support)
* Fujimoto Hisa  (RubyCocoa)
* Josh Goebel  (CocoaSheet, many improvements on code and UIs)
* Jun Morimoto  (Bug fixes)
* Keiji Yoshimi  (Growl notifier patches, hot key patches)
* Kevin Ballard  (Theme support patches)
* Laurent Sansonetti  (RubyCocoa, many requests and suggestions)
* Peter Haza  (Channel name context menu patch)
* Python Software Foundation  (Python logo)
* Rails team  (Ruby on Rails logo)
* Shingo Morita  (Badge images)
* Stanley Rost  (Limelight theme)
* Stefan Rusterholz  (Many suggestions and patches)
* Takashi Tsugo  (Deep Ocean theme)
* The Growl Project  (Growl framework and logo)
* why the lucky stiff  (Syck)
* William Thimbleby  (Syck Cocoa)
* Yohei Endo  (Application icons)
* Yukihiro Matsumoto  (Ruby logo)

## License

LimeChat is copyrighted free software by Satoshi Nakagawa (psychs AT limechat DOT net).
You can redistribute it and/or modify it under the terms of [the GPL version 2](https://github.com/psychs/limechat/blob/master/GPL.txt).
