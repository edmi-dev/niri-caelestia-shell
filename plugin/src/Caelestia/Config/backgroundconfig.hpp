#pragma once

#include <qstring.h>

#include "settings/objectnode.hpp"
#include "common.hpp"

namespace caelestia::config {

using Qt::StringLiterals::operator""_s;

class DesktopClockBackground : public settings::ObjectNode {
    CONFIG_NODE(DesktopClockBackground, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, false)
    CONFIG_PROPERTY(qreal, opacity, 0.7)
    CONFIG_PROPERTY(bool, blur, true)
};

class DesktopClockShadow : public settings::ObjectNode {
    CONFIG_NODE(DesktopClockShadow, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(qreal, opacity, 0.7)
    CONFIG_PROPERTY(qreal, blur, 0.4)
};

class DesktopClock : public settings::ObjectNode {
    CONFIG_NODE(DesktopClock, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, false)
    CONFIG_PROPERTY(qreal, scale, 1.0)
    CONFIG_PROPERTY(QString, position, u"bottom-right"_s)
    CONFIG_PROPERTY(bool, invertColors, false)
    CONFIG_SUBOBJECT(DesktopClockBackground, background)
    CONFIG_SUBOBJECT(DesktopClockShadow, shadow)
};

class BackgroundVisualiser : public settings::ObjectNode {
    CONFIG_NODE(BackgroundVisualiser, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, false)
    CONFIG_PROPERTY(bool, autoHide, true)
    CONFIG_PROPERTY(bool, blur, false)
    CONFIG_PROPERTY(qreal, rounding, 1)
    CONFIG_PROPERTY(qreal, spacing, 1)
};

// NIRI-PORT(F22): what the shell itself draws under and over the map wallpaper, by the weather
class MapAnimation : public settings::ObjectNode {
    CONFIG_NODE(MapAnimation, settings::ObjectNode)

    // Off: the sea is a flat fill and nothing is drawn over the map
    CONFIG_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(bool, sea, true)
    CONFIG_PROPERTY(bool, clouds, true)
    CONFIG_PROPERTY(bool, fog, true)
    CONFIG_PROPERTY(bool, rain, true)
    CONFIG_PROPERTY(bool, snow, true)
    CONFIG_PROPERTY(bool, wind, true)
    CONFIG_PROPERTY(bool, thunder, true)
    // Frames a second at most; the weather asks for 4 to 14
    CONFIG_PROPERTY(int, fps, 14)
    // The power-switch profile at and below which everything stands still; empty: never
    CONFIG_PROPERTY(QString, pauseProfile, u"powersave"_s)
};

// NIRI-PORT(F21): the map server's isometric map (amo-launcher-pixel, mangamapd) as the wallpaper
class MapWallpaper : public settings::ObjectNode {
    CONFIG_NODE(MapWallpaper, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, false)
    // Empty: SERVER from ~/.config/manga-isomap/server.env
    CONFIG_PROPERTY(QString, server, {})
    // NIRI-PORT(F23): a file holding nothing but the token (an agenix secret, say). The token itself is never
    // kept here. Empty: $CAELESTIA_MAP_TOKEN_FILE, then the token typed in the settings, then TOKEN from server.env.
    CONFIG_PROPERTY(QString, tokenFile, {})
    // Empty: where this device is; "phone": the phone's last fix; a saved place's name; or "lat,lon"
    CONFIG_PROPERTY(QString, place, {})
    // 1 (closest) to 3 (widest)
    CONFIG_PROPERTY(int, zoom, 2)
    // Camera: 0 north, 1 east, 2 south, 3 west
    CONFIG_PROPERTY(int, turn, 0)
    // Hour the map is lit for, 0-23; -1: the current hour
    CONFIG_PROPERTY(int, hour, -1)
    // Six hex digits each; empty: the colour scheme's
    CONFIG_PROPERTY(QString, ink, {})
    CONFIG_PROPERTY(QString, paper, {})
    CONFIG_PROPERTY(QString, accent, {})
    // NIRI-PORT(F26): a mark on the map where the place is
    CONFIG_PROPERTY(bool, pin, true)
    // NIRI-PORT(F27): the map as wide as today went (where this device and the phone have been since the
    // morning), `zoom` being the closest it gets; and the day's trail drawn on it
    CONFIG_PROPERTY(bool, day, false)
    CONFIG_PROPERTY(bool, dayTrail, true)
    CONFIG_SUBOBJECT(MapAnimation, animation)
};

class BackgroundConfig : public settings::ObjectNode {
    CONFIG_NODE(BackgroundConfig, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(bool, wallpaperEnabled, true)
    CONFIG_SUBOBJECT(DesktopClock, desktopClock)
    CONFIG_SUBOBJECT(BackgroundVisualiser, visualiser)
    // NIRI-PORT(F21)
    CONFIG_GLOBAL_SUBOBJECT(MapWallpaper, mapWallpaper)
};

} // namespace caelestia::config
