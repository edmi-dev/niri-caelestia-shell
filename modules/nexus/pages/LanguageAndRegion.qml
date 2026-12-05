import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    // Temperature units (there must be one for each value of the TemperatureUnit enum)
    readonly property list<MenuItem> tempItems: [
        MenuItem {
            text: Tr.tr("Auto")
            value: TemperatureUnit.Auto
        },
        MenuItem {
            text: Tr.tr("°C")
            value: TemperatureUnit.Celsius
        },
        MenuItem {
            text: Tr.tr("°F")
            value: TemperatureUnit.Fahrenheit
        },
        MenuItem {
            text: Tr.tr("K")
            value: TemperatureUnit.Kelvin
        }
    ]

    // Data size units (there must be one for each value of the DataUnit enum)
    readonly property list<MenuItem> dataItems: [
        MenuItem {
            text: Tr.tr("Binary (KiB, MiB)")
            value: DataUnit.Binary
        },
        MenuItem {
            text: Tr.tr("Decimal (KB, MB)")
            value: DataUnit.Decimal
        }
    ]

    // Clock formats (there must be one for each value of the ClockFormat enum)
    readonly property list<MenuItem> clockItems: [
        MenuItem {
            text: Tr.tr("Auto")
            value: ClockFormat.Auto
        },
        MenuItem {
            text: Tr.tr("12-hour")
            value: ClockFormat.TwelveHour
        },
        MenuItem {
            text: Tr.tr("24-hour")
            value: ClockFormat.TwentyFourHour
        }
    ]

    // NIRI-PORT(F20): location sources (there must be one for each value of the LocationProvider enum)
    readonly property list<MenuItem> locationItems: [
        MenuItem {
            text: Tr.trCtx("Auto", "location source")
            value: LocationProvider.Auto
        },
        MenuItem {
            text: "GeoClue"
            value: LocationProvider.GeoClue
        },
        MenuItem {
            text: Tr.trCtx("IP address", "location source")
            value: LocationProvider.Ip
        }
    ]

    title: Tr.tr("Language & region")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Language
        SectionHeader {
            first: true
            text: Tr.tr("Language")
        }

        SelectRow {
            first: true
            last: true
            label: Tr.tr("UI language")
            subtext: Tr.tr("The language used in the shell UI")
            active: menuItems.find(i => i.modelData === Tr.language) ?? autoLang
            onSelected: item => {
                Tr.language = item.modelData ?? ""; // qmllint disable missing-property
            }

            menuItems: [autoLang, ...langItems.instances]

            MenuItem {
                id: autoLang

                text: Tr.tr("Auto")
            }

            Variants {
                id: langItems

                model: Tr.supportedLanguages

                MenuItem {
                    required property string modelData

                    text: {
                        const locale = Qt.locale(modelData);
                        return locale.name === "C" ? modelData : locale.nativeLanguageName || locale.name;
                    }
                }
            }
        }

        // Weather
        SectionHeader {
            text: Tr.tr("Weather")
        }

        // Placeholder until the map-based location picker lands
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: comingSoon.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: comingSoon

                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.padding.extraSmall

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "map"
                    color: Colours.palette.m3outlineVariant
                    fontStyle: Tokens.font.icon.extraLarge
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Tr.tr("Location picker coming soon")
                    color: Colours.palette.m3outlineVariant
                    font: Tokens.font.title.small
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: Tr.tr("Choose your weather location on a map in a future update")
                    color: Colours.palette.m3outlineVariant
                    font: Tokens.font.body.small
                }
            }
        }

        // NIRI-PORT(F20): where the location comes from and how often it is checked;
        // F21: a place saved on the map server as the weather's
        SectionHeader {
            text: Tr.tr("Location")
        }

        SelectRow {
            first: true
            label: Tr.tr("Location source")
            subtext: {
                if (GlobalConfig.services.locationProvider === LocationProvider.Ip)
                    return Tr.tr("Approximate, by IP address");
                if (!Location.available)
                    return Location.strict ? Tr.tr("GeoClue is not available") : Tr.tr("GeoClue is not available: by IP address");
                // A fix kilometres wide is GeoClue's guess by IP address: no known Wi-Fi around
                if (Location.valid && Location.accuracy > 5000)
                    // TRANSLATORS: %1 = coordinates, %2 = accuracy in kilometres
                    return Tr.tr("GeoClue, approximate: %1, ±%2 km").arg(Location.rounded(2)).arg(Math.round(Location.accuracy / 1000));
                if (Location.valid)
                    // TRANSLATORS: %1 = coordinates, %2 = accuracy in metres
                    return Tr.tr("GeoClue: %1, ±%2 m").arg(Location.rounded(4)).arg(Math.round(Location.accuracy));
                if (Location.busy || Location.pending)
                    return Tr.tr("GeoClue: locating…");
                return Location.strict ? Tr.tr("GeoClue has no fix") : Tr.tr("GeoClue has no fix: by IP address");
            }
            menuItems: root.locationItems
            active: root.locationItems.find(i => i.value === GlobalConfig.services.locationProvider)
            onSelected: item => GlobalConfig.services.locationProvider = item.value
        }

        StepperRow {
            label: Tr.tr("Location check")
            subtext: Tr.tr("How often the location is checked (minutes)")
            value: GlobalConfig.services.locationInterval
            from: 5
            to: 240
            stepSize: 5
            onMoved: v => GlobalConfig.services.locationInterval = v
        }

        SelectRow {
            last: true
            label: Tr.tr("Weather location")
            subtext: Weather.city ? Tr.tr("Now: %1").arg(Weather.city) : Tr.tr("A saved place, or wherever this device is")
            menuItems: [autoPlace, ...placeItems.instances]
            active: menuItems.find(i => i.value === GlobalConfig.services.weatherLocation) ?? null
            fallbackIcon: "location_on"
            fallbackText: GlobalConfig.services.weatherLocation
            onSelected: item => GlobalConfig.services.weatherLocation = item.value

            MenuItem {
                id: autoPlace

                text: Tr.trCtx("Auto", "weather location")
                icon: "my_location"
                value: ""
            }

            Variants {
                id: placeItems

                model: MapWallpaper.places

                MenuItem {
                    required property var modelData

                    text: modelData.n
                    icon: "location_on"
                    value: `${modelData.la},${modelData.lo}`
                }
            }
        }

        // Units
        SectionHeader {
            text: Tr.tr("Units")
        }

        SelectRow {
            first: true
            label: Tr.tr("Temperature")
            subtext: Tr.tr("Units for weather temperatures")
            menuItems: root.tempItems
            active: root.tempItems.find(i => i.value === GlobalConfig.services.weatherUnits)
            onSelected: item => GlobalConfig.services.weatherUnits = item.value
        }

        SelectRow {
            label: Tr.tr("System temperatures")
            subtext: Tr.tr("Units for CPU and GPU temperatures")
            menuItems: root.tempItems
            active: root.tempItems.find(i => i.value === GlobalConfig.services.sensorUnits)
            onSelected: item => GlobalConfig.services.sensorUnits = item.value
        }

        SelectRow {
            last: true
            label: Tr.tr("Data sizes")
            subtext: Tr.tr("Units for data sizes and network speeds")
            menuItems: root.dataItems
            active: root.dataItems.find(i => i.value === GlobalConfig.services.dataUnits)
            onSelected: item => GlobalConfig.services.dataUnits = item.value
        }

        // Time & date
        SectionHeader {
            text: Tr.tr("Time & date")
        }

        SelectRow {
            first: true
            last: true
            label: Tr.tr("Clock format")
            subtext: Tr.tr("How times are shown across the shell")
            menuOnTop: true
            menuItems: root.clockItems
            active: root.clockItems.find(i => i.value === GlobalConfig.services.clockFormat)
            onSelected: item => GlobalConfig.services.clockFormat = item.value
        }
    }
}
