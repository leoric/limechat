# LimeChat Community Beta

This is an unofficial community test build of the LimeChat modernization fork.
It is provided for evaluation and is not an official LimeChat release.

## Important macOS Notice

This build is ad-hoc signed but is **not notarized by Apple**. macOS may prevent
the first launch because the application was downloaded from the internet.
The ad-hoc signature also uses a test-only entitlement that disables Library
Validation so the embedded Sparkle framework can load without a shared Apple
Developer Team identity. A future Developer ID release will not use this
exception.

To review and open it without disabling Gatekeeper globally, use Finder:

1. Move `LimeChat.app` to the Applications folder.
2. Control-click the app and choose **Open**.
3. Confirm **Open** in the macOS dialog.

Do not use scripts or commands that disable Gatekeeper system-wide.

## Configuration

The beta uses the regular direct-distribution identifier
`net.limechat.LimeChat`. It does not automatically import the legacy
`net.limechat.LimeChat-AppStore` profile. Back up existing LimeChat
configuration before testing, and do not run two LimeChat versions
simultaneously.

The separately documented `legacy_profile` build is for local migration
testing only and is never used as a GitHub release asset.

## Integrity and Source

The release includes a SHA-256 checksum for the downloadable ZIP. Complete
corresponding source code is available from the Git tag associated with the
GitHub release. LimeChat is distributed under the GNU General Public License
version 2; third-party notices are included in the archive.
