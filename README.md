# LimeChat

LimeChat is an IRC client for Mac OS X.

* One window for multiple servers.
* Rich keyboard shortcuts for your comfortable operations.
* Fast and stable.

## About This Fork

This is an unofficial modernization fork of
[psychs/limechat](https://github.com/psychs/limechat). It is maintained
independently and is not an official LimeChat release.

The current work keeps the original interface and behavior while updating the
application for current 64-bit macOS systems. Major changes include:

* Universal Apple silicon and Intel builds targeting macOS 11 or newer.
* A WKWebView-based chat log and modern macOS notifications.
* Network.framework transports for direct IRC, TLS, DCC listeners, and SOCKS5.
* IRCv3 capability negotiation with server-time support.
* Optional per-channel scrollback restored across launches.
* Optional image uploads to ImgBB from the clipboard or drag and drop.
* Sparkle 2.9.3 integration, ready for future signed update infrastructure.

## Building

LimeChat requires Xcode 16 or newer and targets macOS 11 or newer. The release
build is a Universal Binary for Apple silicon and Intel Macs. The current local
verification uses Xcode 26.6; the GitHub Actions workflow uses a macOS 15
runner.

```sh
rake verify
rake test
```

For local launch testing, `rake sign_ad_hoc` applies an ad-hoc signature with
Hardened Runtime. This build is deliberately unsandboxed: an ad-hoc identity
has no Apple Team ID or application identifier from which macOS can derive a
sandbox Keychain access group. Its test-only entitlement disables Library
Validation because an ad-hoc identity cannot share a Developer Team ID with
Sparkle. Developer ID builds restore the sandbox and keep Library Validation
enabled.
Developer ID signing and notarization require credentials from an Apple
Developer account and are not performed by this task.

### GitHub Beta Releases Without Developer ID

Ad-hoc signed, non-notarized beta packages can be created for community
testing:

```sh
VERSION=v3.0.0-beta.1 rake package_prerelease
```

Beta tags matching `v*-beta.*` trigger a GitHub Actions workflow that creates a
draft pre-release for manual review. These builds show a clear Gatekeeper
warning and must not be presented as notarized production releases. See
[RELEASING.md](RELEASING.md) and
[DISTRIBUTION-NOTICE.md](DISTRIBUTION-NOTICE.md).

On first launch, an unsandboxed beta imports the regular
`net.limechat.LimeChat` preferences, themes, and history from the previous
sandbox container only when no unsandboxed server profile exists. Existing
files are never overwritten. Passwords remain separate Keychain items and may
need to be entered once after changing from a sandboxed build.

### Testing With a Legacy App Store Profile

The normal development build uses the direct-distribution bundle identifier
`net.limechat.LimeChat`. Older LimeChat installations may instead keep their
configuration under `net.limechat.LimeChat-AppStore`.

For local compatibility testing, build a separate app that deliberately uses
the legacy identifier and its existing preferences:

```sh
rake legacy_profile
```

The resulting app is written to `build/LegacyProfile/LimeChat.app`. This
special build is ad-hoc signed and unsandboxed so it can read the legacy
preferences and `Application Support/net.limechat.LimeChat-AppStore` directory.
It is intended only for local testing and must not be distributed.

Quit LimeChat and back up
`~/Library/Preferences/net.limechat.LimeChat-AppStore.plist` before the first
launch. The old and new clients write the same profile. macOS may ask for
permission when the ad-hoc signed app first accesses passwords belonging to
the differently signed original application.

The direct-distribution build embeds the Universal Sparkle 2.9.3 framework.
The updater remains dormant until release infrastructure provides both an
HTTPS `SUFeedURL` and its matching `SUPublicEDKey`. Generating the EdDSA key,
publishing the appcast, and release signing are intentionally deferred to
phase three.

## Privacy and Known Limitations

* Restored channel history is optional and stored locally below
  `~/Library/Application Support/LimeChat/History`. It can be disabled or
  cleared in Preferences. A restored channel remains read-only until the
  client has successfully joined it again.
* Image uploads send the selected image to the configured third-party ImgBB
  service after confirmation. The API key is stored in the macOS Keychain.
  LimeChat inserts the returned URL into the input field but does not send it.
* SOCKS4 is no longer supported. SOCKS5 proxy connections require macOS 14 or
  newer; direct IRC and TLS connections retain the macOS 11 deployment target.
* Traditional DCC transfers expose or connect to peer network addresses and
  may require firewall or router configuration. They are not relayed through
  LimeChat infrastructure.

Please report security issues as described in [SECURITY.md](SECURITY.md).

## Authors and Maintenance

* Satoshi Nakagawa http://github.com/psychs
* ##limechat on chat.freenode.net
* Modernization fork: Thorsten Spaeth <github@conserata.com>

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
You can redistribute it and/or modify it under the terms of
[the GNU General Public License version 2](GPL.txt).

Third-party components retain their own notices. The Sparkle notices are
available in [Frameworks/Sparkle-LICENSE.txt](Frameworks/Sparkle-LICENSE.txt);
the remaining notices are kept with their respective source or resource files.
