# Birthday Pulse

A sleek birthday countdown and insights app built in Godot 4.3 for iOS with live days, hours, minutes, and seconds tracking, rich life stats, celebration confetti, and fully customizable settings.

## Features
- **Live Countdown**: Real-time days, hours, minutes, and seconds until your next birthday inside an animated circular year-progress ring.
- **Celebration Mode**: Animated confetti burst on your birthday or anytime via the Celebrate button.
- **Life Insights**: Exact age (years, months, days), total days/weeks/hours/minutes lived, day of week born, Western zodiac, Chinese zodiac & element, birthstone, generation, season, half-birthday, upcoming 1,000/10,000-day and landmark milestones, lifetime body estimates, and planetary ages.
- **Full Settings**: Edit name, date and time of birth, leap-year birthday rule, custom greeting note, seconds toggle, 12h/24h clock, section toggles, appearance theme (Midnight, Slate, Light), and accent color.
- **Persistent Storage**: Saves automatically to `user://birthday_pulse_settings.cfg`.

## Build Target
- Engine: Godot 4.3 (Mobile renderer, ETC2/ASTC compression enabled)
- Bundle ID: `com.autoipa.birthdaypulse`
- Export Pipeline: GitHub Actions `macos-latest` unsigned `.ipa` build
