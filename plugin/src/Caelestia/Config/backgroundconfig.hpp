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

// NIRI-PORT(F21): the map server's isometric map (amo-launcher-pixel, mangamapd) as the wallpaper
class MapWallpaper : public settings::ObjectNode {
    CONFIG_NODE(MapWallpaper, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, false)
    // Empty: SERVER from ~/.config/manga-isomap/server.env. The token is always read from that file.
    CONFIG_PROPERTY(QString, server, {})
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
