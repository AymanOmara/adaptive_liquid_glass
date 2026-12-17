# Promoting adaptive_liquid_glass

Notes for getting the package in front of Flutter developers. Not
published to pub.dev (`/docs/` is in `.pubignore`).

- [where-to-post.md](where-to-post.md): every place worth posting, with
  each one's rules and what to post there.
- [posts/](posts/): drafts ready to edit and post.

## Where things stand (Dec 17, 2026)

From pub.dev's own API on Dec 17, 2026:

| Package | Downloads, 30 days | Likes | Points | Platforms |
|---|---|---|---|---|
| adaptive_liquid_glass | 1,208 | 8 | 150 / 160 | Android, iOS |
| adaptive_platform_ui | 21,226 | 449 | 140 | Android, iOS |
| liquid_glass_renderer | 33,275 | 915 | 140 | 4 |
| liquid_glass_widgets | 183,335 | 411 | 160 | all 6 |

A pub.dev search for "liquid glass" did not show this package in its first
20 results, because search ranks by likes and downloads. Likes come from
people who saw it somewhere else first, so posting is what moves it.

## Before posting

Post after a release that has these, so the first visitors see the best
version:

1. 160 / 160 points (branch `duet/analyzer-fixes` clears the analyzer notes).
2. All six platforms on pub.dev (branch `duet/more-platforms`).
3. A live web demo linked from the top of the README. The example builds
   for the web with `flutter build web -t lib/quick_start.dart` after
   `flutter create --platforms=web .` in `example/`; host it on GitHub Pages
   or Firebase Hosting.
4. A short "why this one" at the top of the README, and frame-time numbers
   measured on a real iPhone.
5. A verified publisher (pub.dev, needs a domain you own), so the badge
   shows next to the name.

## Order to post in

1. Reddit r/FlutterDev (biggest single audience; read its rules first).
2. X and Bluesky, with the side-by-side GIF, the same day.
3. LinkedIn, the same day (good for your job search too).
4. dev.to and Hashnode copies of the Medium article, a few days later.
5. Flutter Gems and the awesome lists (one-off submissions).
6. Newsletters (send the pitch once the Reddit post has some replies).
7. Discord and Slack communities, only in their showcase channels.

Space them out over a week or two rather than all in one hour, reply to
every comment, and post again for each real release (new widgets, iOS 27
support), not more often.
