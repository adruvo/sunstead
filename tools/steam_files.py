"""Writes the two Steamworks files that come from the game's own data:

ci/steam/rich_presence.vdf   Rich presence localization (Steamworks > Community > Rich
                             Presence), English and Slovak, from locale/strings.csv.
ci/steam/game_actions.vdf    Steam Input in-game actions (the action manifest): the pad
                             actions of project.godot with their English and Slovak names.

Usage: python tools/steam_files.py [--check]   (--check fails when a file is out of date)
"""

import csv
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANGUAGES = {"en": "english", "sk": "slovak"}
CAMPAIGN = ["firstlight_skerry", "willow_holm", "bellrock", "saltmeadow", "hightide_isle",
            "lark_fell", "emberhollow", "cider_point", "rookstack", "frostmere", "lantern_key",
            "longnight"]
SEASONS = ["spring", "summer", "autumn", "winter"]
STATUS = {
    "Status_Menu": "STEAM_STATUS_MENU",
    "Status_Campaign": "STEAM_STATUS_CAMPAIGN",
    "Status_Endless": "STEAM_STATUS_ENDLESS",
    "Status_Daily": "STEAM_STATUS_DAILY",
}
# Steam Input: action sets and their actions (Godot action names). Buttons are digital;
# the island set moves the cursor and the view with sticks read as a joystick.
ACTION_SETS = {
    "Menu": {
        "title": "STEAM_SET_MENU",
        "buttons": ["ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right",
                    "next_card", "prev_card"],
        "sticks": {},
    },
    "Island": {
        "title": "STEAM_SET_ISLAND",
        "buttons": ["place", "rotate", "next_card", "prev_card", "hour_back", "hour_forward",
                    "timelapse", "undo", "pause", "zoom_in", "zoom_out", "orbit_left",
                    "orbit_right"],
        "sticks": {"cursor": "STEAM_ACTION_CURSOR"},
    },
}


def strings():
    with open(os.path.join(ROOT, "locale", "strings.csv"), encoding="utf-8", newline="") as f:
        return {row["keys"]: row for row in csv.DictReader(f)}


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def rich_presence(table):
    lines = ['"lang"', "{"]
    for code, language in LANGUAGES.items():
        lines += ["\t" + quote(language), "\t{", '\t\t"tokens"', "\t\t{"]
        tokens = {"#" + token: table[key][code] for token, key in STATUS.items()}
        for island in CAMPAIGN:
            tokens["#Island_" + island] = table["ISLAND_" + island.upper()][code]
        for season in SEASONS:
            tokens["#Season_" + season] = table["SEASON_" + season.upper()][code].lower()
        for token, text in tokens.items():
            lines.append("\t\t\t%s %s" % (quote(token), quote(text)))
        lines += ["\t\t}", "\t}"]
    lines.append("}")
    return "\n".join(lines) + "\n"


def game_actions(table):
    lines = ['"In Game Actions"', "{", '\t"actions"', "\t{"]
    tokens = {}
    for name, action_set in ACTION_SETS.items():
        lines += ["\t\t" + quote(name), "\t\t{", "\t\t\t\"title\" " + quote("#Set_" + name)]
        tokens["Set_" + name] = action_set["title"]
        if action_set["sticks"]:
            lines += ['\t\t\t"StickPadGyro"', "\t\t\t{"]
            for action, key in action_set["sticks"].items():
                lines += ["\t\t\t\t" + quote(action), "\t\t\t\t{",
                          "\t\t\t\t\t\"title\" " + quote("#Action_" + action),
                          '\t\t\t\t\t"input_mode" "joystick_move"', "\t\t\t\t}"]
                tokens["Action_" + action] = key
            lines.append("\t\t\t}")
        lines += ['\t\t\t"Button"', "\t\t\t{"]
        for action in action_set["buttons"]:
            lines.append("\t\t\t\t%s %s" % (quote(action), quote("#Action_" + action)))
            tokens["Action_" + action] = "STEAM_ACTION_" + action.upper()
        lines += ["\t\t\t}", "\t\t}"]
    lines += ["\t}", '\t"localization"', "\t{"]
    for code, language in LANGUAGES.items():
        lines += ["\t\t" + quote(language), "\t\t{"]
        for token, key in tokens.items():
            lines.append("\t\t\t%s %s" % (quote(token), quote(table[key][code])))
        lines.append("\t\t}")
    lines += ["\t}", "}"]
    return "\n".join(lines) + "\n"


def main():
    check = "--check" in sys.argv
    table = strings()
    stale = []
    for name, text in (("rich_presence.vdf", rich_presence(table)),
                       ("game_actions.vdf", game_actions(table))):
        path = os.path.join(ROOT, "ci", "steam", name)
        old = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
        if old == text:
            continue
        if check:
            stale.append(name)
        else:
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(text)
            print("wrote", path)
    if stale:
        raise SystemExit("out of date, run python tools/steam_files.py: " + ", ".join(stale))


if __name__ == "__main__":
    main()
