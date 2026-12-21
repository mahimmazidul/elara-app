#!/usr/bin/env python3
"""Keep the README's Screens gallery in step with what the renderer draws.

The gallery between the `screens:start` and `screens:end` markers in
README.md is generated, not hand-maintained. This file holds the manifest:
which render goes in which order, and the human sentence that explains it.
The renderer (tool/screenshots/screenshots_test.dart) owns the pixels; the
README owns the words; this script owns the join.

Run it after regenerating docs/screenshots:

    python3 tool/screenshots/readme_screens.py

It writes README.md in place and exits non-zero when the manifest and the
screenshots folder disagree, so the same run that refreshes the pictures
refreshes or fails the page that shows them. One pathway, one truth.
"""

from __future__ import annotations

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SHOTS = ROOT / "docs" / "screenshots"
README = ROOT / "README.md"

START = "<!-- screens:start -->"
END = "<!-- screens:end -->"

# The manifest. `section` groups the gallery; `file` is the renderer's output
# name under docs/screenshots/; `caption` is what a reader sees; `width` is
# the display width in the README's centered rows.
#
# Writing guidance for captions: say what the screen is and what it does for
# the person looking. Name the feature the way a user would. One sentence,
# no build vocabulary, no telling the reader what the picture is not.
SCREENS: list[dict[str, object]] = [
    # -- Today, in the cycle states it lives in -----------------------------
    {"section": "Today", "file": "today.png", "width": 200,
     "caption": "The home screen. Where she is in the cycle, how long until "
                "the next period, and what to do today."},
    {"section": "Today", "file": "today-menstrual.png", "width": 200,
     "caption": "During her period: pacing, warmth, and the evening taken "
                "off her hands."},
    {"section": "Today", "file": "today-follicular.png", "width": 200,
     "caption": "The steady week after bleeding, when the plan gets made."},
    {"section": "Today", "file": "today-ovulatory.png", "width": 200,
     "caption": "Around ovulation, with the fertile window shown as a "
                "guess with a margin."},
    {"section": "Today", "file": "today-luteal.png", "width": 200,
     "caption": "The days before the next period, when the dip arrives on "
                "schedule."},
    # -- Bodies on their own terms ------------------------------------------
    {"section": "Bodies that follow their own calendar", "file":
     "today-hormonal-contraception.png", "width": 200,
     "caption": "On hormonal contraception: the home screen explains the "
                "cycle mode and keeps daily guidance in view."},
    {"section": "Bodies that follow their own calendar", "file":
     "today-paused-after-birth.png", "width": 200,
     "caption": "After a birth: the home screen keeps the day's guidance "
                "and records in view."},
    {"section": "Bodies that follow their own calendar", "file":
     "today-paused-after-loss.png", "width": 200,
     "caption": "After a loss: a quiet home screen with the day's guidance "
                "and records."},
    # -- Guidance ------------------------------------------------------------
    {"section": "Guidance", "file": "today-action.png", "width": 200,
     "caption": "Ways to help: what she asked for leads, the general "
                "guidance for the phase follows with its sources."},
    {"section": "Guidance", "file": "today-avoid-row.png", "width": 200,
     "caption": "Ways to avoid: the rows that keep a caring gesture from "
                "landing wrong."},
    {"section": "Guidance", "file": "ways-sheet-dark.png", "width": 200,
     "caption": "The full list for the day, opened."},
    # -- Calendar -------------------------------------------------------------
    {"section": "Calendar", "file": "calendar.png", "width": 200,
     "caption": "Filled days are recorded, dashed days are projections. "
                "Colour shows the estimated phase."},
    {"section": "Calendar", "file": "calendar-detail.png", "width": 200,
     "caption": "A day opened: what is recorded for it, and what to do "
                "with it."},
    {"section": "Calendar", "file": "date-sheet.png", "width": 200,
     "caption": "Picking a date. Any date in any year; the calendar goes "
                "there."},
    # -- Knowing how sure ------------------------------------------------------
    {"section": "Knowing how sure", "file": "how-sure.png", "width": 200,
     "caption": "\"How sure is this?\" Every prediction carries its window, "
                "and this sheet explains the window."},
    {"section": "Knowing how sure", "file": "insights.png", "width": 200,
     "caption": "Insights: how long her cycles run, how steady they are, "
                "and how the estimate was made."},
    # -- Settings and privacy ---------------------------------------------------
    {"section": "Settings and privacy", "file": "settings.png", "width": 200,
     "caption": "Settings, grouped by subject. Every row says what it "
                "holds before it is opened."},
    {"section": "Settings and privacy", "file": "settings-cycle-mode.png",
     "width": 200,
     "caption": "Choosing how the app reads the cycle: estimate from "
                "recorded history, or pause."},
    {"section": "Settings and privacy", "file": "settings-privacy.png",
     "width": 200,
     "caption": "Privacy and data: what is stored, where it lives, and the "
                "one control that deletes everything."},
    {"section": "Settings and privacy", "file": "preferences.png", "width": 200,
     "caption": "Preferences: what she likes and how she would rather be "
                "supported."},
    {"section": "Settings and privacy", "file": "about.png", "width": 200,
     "caption": "About: the version, the moon tonight, and the credits."},
    # -- Dark, wide, and the vocabulary -----------------------------------------
    {"section": "Dark, wide, and the vocabulary", "file": "today-dark.png",
     "width": 200, "caption": "Today after dark."},
    {"section": "Dark, wide, and the vocabulary", "file":
     "today-action-dark.png", "width": 200,
     "caption": "Guidance after dark."},
    {"section": "Dark, wide, and the vocabulary", "file": "calendar-dark.png",
     "width": 200, "caption": "Calendar after dark."},
    {"section": "Dark, wide, and the vocabulary", "file": "settings-dark.png",
     "width": 200, "caption": "Settings after dark."},
    {"section": "Dark, wide, and the vocabulary", "file": "how-sure-dark.png",
     "width": 200, "caption": "The certainty sheet after dark."},
    {"section": "Dark, wide, and the vocabulary", "file": "tablet.png",
     "width": 520,
     "caption": "A tablet or a folded-open screen: the dial sits beside "
                "the words, and the tabs move to a side rail."},
    {"section": "Dark, wide, and the vocabulary", "file":
     "phase-0-primitives.png", "width": 240,
     "caption": "The shared parts every screen is built from."},
]


def build_block() -> str:
    lines: list[str] = []
    current: str | None = None
    row: list[dict[str, object]] = []

    def flush() -> None:
        if not row:
            return
        lines.append('<p align="center">')
        for item in row:
            alt = str(item["caption"]).replace('"', "&quot;")
            lines.append(
                f'<img src="docs/screenshots/{item["file"]}" '
                f'width="{item["width"]}" alt="{alt}">'
            )
        lines.append("</p>")
        lines.append("")
        row.clear()

    for item in SCREENS:
        section = str(item["section"])
        if section != current:
            flush()
            current = section
            lines.append(f"### {section}")
            lines.append("")
        row.append(item)
        if len(row) == 3:
            flush()
    flush()
    return "\n".join(lines).rstrip() + "\n"


def main() -> int:
    missing = [str(i["file"]) for i in SCREENS
               if not (SHOTS / str(i["file"])).exists()]
    have = {p.name for p in SHOTS.glob("*.png")} - {"contact-sheet.png"}
    named = {str(i["file"]) for i in SCREENS}

    if missing:
        for name in missing:
            print(f"manifest names a render that does not exist: {name}")
        print("regenerate docs/screenshots first, or fix the manifest")
        return 1

    orphaned = sorted(have - named)
    if orphaned:
        for name in orphaned:
            print(f"rendered but not in the README manifest: {name}")
        print("add it to SCREENS in this file (with a caption), or stop "
              "rendering it")
        return 1

    text = README.read_text(encoding="utf-8")
    start = text.index(START) + len(START)
    end = text.index(END)
    new = text[:start] + "\n\n" + build_block() + "\n" + text[end:]
    if new != text:
        README.write_text(new, encoding="utf-8")
        print("README screens gallery updated")
    else:
        print("README screens gallery already current")
    print(f"{len(SCREENS)} renders in the gallery")
    return 0


if __name__ == "__main__":
    sys.exit(main())
