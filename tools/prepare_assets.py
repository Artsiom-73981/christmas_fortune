#!/usr/bin/env python3
"""Builds ChristmasFortune/App/Media.xcassets from Christmas_Fortune_assets.

The catalog is split into four folders:
  Interface/  screens, frames, buttons, banners and level badges (cf_*)
  Icons/      interface icons for dialogs, tiles and rewards (cf_icon_*)
  Reels/      reel symbols, one per engine symbol id 0..23 (cf_reel_*)
  Levels/     10 festive stage medallions from lvls_buttons.webp (cf_lvl_*)
Opaque art is stored as JPEG to keep cold start well under 10 seconds.
"""
import json
import os
import shutil

from PIL import Image

from make_custom_buttons import make_auto, make_home, make_sound, make_turbo

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "Christmas_Fortune_assets")
EXTRA = os.path.join(SRC, "Christmas_Fortune_additional_assets")
PLAY = os.path.join(SRC, "Christmas_Fortune_gameplay_assets")
OUT = os.path.join(ROOT, "ChristmasFortune", "App", "Media.xcassets")
REEL_TILE = 220
REEL_FILL = 0.92


def write_json(path, data):
    with open(path, "w") as handle:
        json.dump(data, handle, indent=2)


def group(name):
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    write_json(os.path.join(folder, "Contents.json"), {"info": {"version": 1, "author": "xcode"}})
    return folder


def imageset(parent, name, image, opaque=False, max_side=None):
    folder = os.path.join(parent, name + ".imageset")
    os.makedirs(folder, exist_ok=True)
    if max_side and max(image.size) > max_side:
        ratio = max_side / max(image.size)
        image = image.resize((round(image.width * ratio), round(image.height * ratio)), Image.LANCZOS)
    if opaque:
        leaf = name + ".jpg"
        image.convert("RGB").save(os.path.join(folder, leaf), "JPEG", quality=88, optimize=True)
    else:
        leaf = name + ".png"
        image.convert("RGBA").save(os.path.join(folder, leaf), "PNG", optimize=True)
    write_json(
        os.path.join(folder, "Contents.json"),
        {"images": [{"idiom": "universal", "filename": leaf}], "info": {"version": 1, "author": "xcode"}},
    )


def trim(image):
    box = image.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    return image.crop(box) if box else image


def reel_tile(image):
    image = trim(image)
    side = REEL_TILE * REEL_FILL
    ratio = min(side / image.width, side / image.height)
    image = image.resize((max(1, round(image.width * ratio)), max(1, round(image.height * ratio))), Image.LANCZOS)
    tile = Image.new("RGBA", (REEL_TILE, REEL_TILE), (0, 0, 0, 0))
    tile.alpha_composite(image, ((REEL_TILE - image.width) // 2, (REEL_TILE - image.height) // 2))
    return tile


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    write_json(os.path.join(OUT, "Contents.json"), {"info": {"version": 1, "author": "xcode"}})

    def load(folder, leaf):
        return Image.open(os.path.join(folder, leaf)).convert("RGBA")

    ui = group("Interface")
    imageset(ui, "cf_logo", trim(load(EXTRA, "Game_Name.webp")), max_side=512)
    imageset(ui, "cf_load_v", load(EXTRA, "Vertical_Loading_Screen.webp"), opaque=True)
    imageset(ui, "cf_load_h", load(EXTRA, "Horizontal_Loading_Screen.webp"), opaque=True)
    imageset(ui, "cf_notice", load(EXTRA, "Vertical_Notifications_Screen.webp"), opaque=True)
    imageset(ui, "cf_notice_h", load(EXTRA, "Horizontal_Notifications_Screen.webp"), opaque=True)
    imageset(ui, "cf_backdrop", load(PLAY, "game_background.webp"), opaque=True, max_side=1400)

    # All 5 frame variants from Christmas_Fortune_gameplay_assets (untrimmed so inner coordinates stay exact)
    imageset(ui, "cf_frame", load(PLAY, "game_frame_asset_4.webp"), max_side=1106)
    imageset(ui, "cf_frame_back", load(PLAY, "game_frame_asset_3.webp"), max_side=1106)
    imageset(ui, "cf_frame_hold", load(PLAY, "game_frame_asset.webp"), max_side=1106)
    imageset(ui, "cf_frame_hold_back", load(PLAY, "game_frame_asset_2.webp"), max_side=1106)
    imageset(ui, "cf_frame_frost", trim(load(PLAY, "game_frame_background_asset_2.webp")), max_side=900)

    # Play button
    imageset(ui, "cf_btn_start", trim(load(PLAY, "play_button.webp")), max_side=520)

    # Cut game_buttons.webp
    sheet = load(PLAY, "game_buttons.webp")
    banner = trim(sheet.crop((6, 38, 1290, 374)))
    spin_btn = trim(sheet.crop((1300, 60, 1644, 374)))
    gear_btn = trim(sheet.crop((62, 466, 286, 672)))
    info_btn = trim(sheet.crop((326, 464, 546, 672)))
    minus_btn = trim(sheet.crop((578, 472, 782, 672)))
    plus_btn = trim(sheet.crop((828, 470, 1038, 672)))

    imageset(ui, "cf_field", banner, max_side=640)
    imageset(ui, "cf_plaque_red", banner, max_side=640)
    imageset(ui, "cf_plaque_purple", banner, max_side=640)
    imageset(ui, "cf_btn_spin", spin_btn, max_side=320)
    imageset(ui, "cf_btn_menu", gear_btn, max_side=210)
    imageset(ui, "cf_btn_info", info_btn, max_side=210)
    imageset(ui, "cf_btn_minus", minus_btn, max_side=200)
    imageset(ui, "cf_btn_plus", plus_btn, max_side=200)
    imageset(ui, "cf_btn_home", make_home(info_btn), max_side=210)
    imageset(ui, "cf_btn_sound", make_sound(info_btn, muted=False), max_side=210)
    imageset(ui, "cf_btn_mute", make_sound(info_btn, muted=True), max_side=210)
    imageset(ui, "cf_btn_auto", make_auto(info_btn), max_side=210)
    imageset(ui, "cf_btn_turbo", make_turbo(info_btn), max_side=210)

    # Cut lvls_buttons.webp (10 festive level badges, 1..10)
    lvl_sheet = load(PLAY, "lvls_buttons.webp")
    lvl_boxes = [
        (92, 76, 286, 284),
        (318, 76, 510, 286),
        (96, 296, 288, 506),
        (318, 296, 512, 506),
        (102, 526, 292, 738),
        (320, 526, 514, 738),
        (102, 748, 292, 964),
        (322, 750, 514, 964),
        (98, 978, 290, 1196),
        (318, 980, 514, 1196),
    ]
    lvls_group = group("Levels")
    for idx, box in enumerate(lvl_boxes):
        imageset(lvls_group, f"cf_lvl_{idx}", trim(lvl_sheet.crop(box)), max_side=180)

    # Load all 24 reel symbols:
    # 0..7   = joker_asset_1..8
    # 8..15  = olympus_asset_1..8
    # 16..23 = sweet_asset_1..8
    reel_names = [
        # Machine 0: Royal Jester Christmas
        ("joker_crown", "joker_asset_1.webp"),
        ("joker_ruby", "joker_asset_2.webp"),
        ("joker_bells", "joker_asset_3.webp"),
        ("joker_star", "joker_asset_4.webp"),
        ("joker_grapes", "joker_asset_5.webp"),
        ("joker_cherries", "joker_asset_6.webp"),
        ("joker_scepter", "joker_asset_7.webp"),
        ("joker_ring", "joker_asset_8.webp"),
        # Machine 1: Winter of Olympus
        ("olympus_bolt", "olympus_asset_1.webp"),
        ("olympus_gem", "olympus_asset_2.webp"),
        ("olympus_crest", "olympus_asset_3.webp"),
        ("olympus_urn", "olympus_asset_4.webp"),
        ("olympus_wreath", "olympus_asset_5.webp"),
        ("olympus_crown", "olympus_asset_6.webp"),
        ("olympus_lyre", "olympus_asset_7.webp"),
        ("olympus_temple", "olympus_asset_8.webp"),
        # Machine 2: Sweet Wonderland
        ("sweet_star", "sweet_asset_1.webp"),
        ("sweet_berries", "sweet_asset_2.webp"),
        ("sweet_banana", "sweet_asset_3.webp"),
        ("sweet_orange", "sweet_asset_4.webp"),
        ("sweet_heart", "sweet_asset_5.webp"),
        ("sweet_ice", "sweet_asset_6.webp"),
        ("sweet_pudding", "sweet_asset_7.webp"),
        ("sweet_gift", "sweet_asset_8.webp"),
    ]
    reels_group = group("Reels")
    loaded_symbols = {}
    for name, filename in reel_names:
        img = load(PLAY, filename)
        loaded_symbols[name] = img
        imageset(reels_group, "cf_reel_" + name, reel_tile(img))

    # Interface icons (0..8 matching Icon enum + ScratchCard 0..8)
    icon_sources = [
        ("crown", loaded_symbols["joker_crown"]),       # 0: crown
        ("flag", loaded_symbols["olympus_bolt"]),       # 1: lightning bolt / tournament
        ("shield", loaded_symbols["olympus_crest"]),    # 2: ruby laurel shield
        ("clock", loaded_symbols["olympus_urn"]),       # 3: amphora / hourly / timer
        ("cup", loaded_symbols["joker_bells"]),         # 4: golden bells / trophy
        ("medal", loaded_symbols["olympus_wreath"]),    # 5: laurel medal
        ("paper", loaded_symbols["sweet_star"]),        # 6: candy star / scratch
        ("chest", loaded_symbols["sweet_gift"]),        # 7: Christmas gift box
        ("gem", loaded_symbols["olympus_gem"]),         # 8: snow amethyst gem / coin
    ]
    icons_group = group("Icons")
    for name, img in icon_sources:
        imageset(icons_group, "cf_icon_" + name, trim(img), max_side=220)

    # App icon: 1024x1024 RGB PNG without alpha from Icon.webp
    icon = load(EXTRA, "Icon.webp").resize((1024, 1024), Image.LANCZOS)
    flat = Image.new("RGB", icon.size, (26, 6, 44))
    flat.paste(icon, mask=icon.getchannel("A"))
    folder = os.path.join(OUT, "AppIcon.appiconset")
    os.makedirs(folder)
    flat.save(os.path.join(folder, "icon_1024.png"), "PNG", optimize=True)
    write_json(
        os.path.join(folder, "Contents.json"),
        {
            "images": [{"idiom": "universal", "platform": "ios", "size": "1024x1024", "filename": "icon_1024.png"}],
            "info": {"version": 1, "author": "xcode"},
        },
    )

    # Launch colour matched to the deep purple twilight of the loading screen
    folder = os.path.join(OUT, "LaunchTint.colorset")
    os.makedirs(folder)
    write_json(
        os.path.join(folder, "Contents.json"),
        {
            "colors": [
                {
                    "idiom": "universal",
                    "color": {
                        "color-space": "srgb",
                        "components": {"red": "0.145", "green": "0.035", "blue": "0.245", "alpha": "1.000"},
                    },
                }
            ],
            "info": {"version": 1, "author": "xcode"},
        },
    )
    print("assets written to", OUT)


if __name__ == "__main__":
    main()
