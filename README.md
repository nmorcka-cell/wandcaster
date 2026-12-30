# Talon

A browser for iPad and iPhone (iOS 26 or later) that searches with Google and blocks ads.

Each push to this branch builds an unsigned `Talon.ipa` and puts it on the `talon-build` branch. Sign it with a sideloading app to install it.

The ad blocker uses [EasyList and EasyPrivacy](https://easylist.to), fetched when the app is built and
turned into WebKit rules by `Rules/`. Both lists are by The EasyList authors and dual licensed under
GPL v3 and CC BY-SA 3.0. The converter uses [adblock-rust](https://github.com/brave/adblock-rust) (MPL 2.0).
