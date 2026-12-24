# Αστροναυτιλία: Celestial Nav

**Coming soon to the App Store.** Website: [meltemiapps.co.uk/astranav](https://meltemiapps.co.uk/astranav/)

A native iPhone and iPad app for learning celestial navigation, by Meltemi Apps Ltd.

- **Theory:** turnable celestial sphere, altitude correction calculator (Hs, Ha, Ho), seven lessons
- **Flash Cards:** flip cards with topics, shuffle and progress marks
- **Charts & Sextant:** five-step sight guide, sextant trainer, plotting sheet with a fix, sight reduction
- **Test:** ten random questions with explanations

No accounts, no tracking, no data collection, no network access. See [PRIVACY.md](PRIVACY.md).

## Build

Needs Xcode 27, [XcodeGen](https://github.com/yonaskolb/XcodeGen) and Python 3. Put `DEVELOPMENT_TEAM = <your team>` in `Config/Local.xcconfig` to run on a device.

```sh
python3 tools/strings.py && xcodegen generate
scripts/test.sh <simulator id> iphone
```

Texts live in `tools/strings/*.txt` (English, Greek, Italian, Spanish, Mexican Spanish, Simplified Chinese, Japanese). `tools/strings.py` checks them and builds the string catalog. `tools/make_icon.py` builds the icon from `design/icon-source.jpg`.

## Licence

GPL-3.0-or-later, with an additional permission for app stores. See [LICENSE](LICENSE), [NOTICE](NOTICE) and [COPYING.APPSTORE.md](COPYING.APPSTORE.md).

Αστροναυτιλία is a training aid. Do not use it as your only means of navigation.
