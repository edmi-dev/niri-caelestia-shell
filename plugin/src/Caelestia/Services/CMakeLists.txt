qml_module(caelestia-services
    URI Caelestia.Services
    SOURCES
        service.cpp
        serviceref.cpp
        beattracker.cpp
        audiocollector.cpp
        audioprovider.cpp
        cavaprovider.cpp
        tickingservice.cpp
        sensorslib.cpp
        cpu.cpp
        gpu.cpp
        memory.cpp
        diskinfo.cpp
        storage.cpp
        lyriccandidate.cpp
        lyrics.cpp
        sessionmanager.cpp
        networkusage.cpp
        # NIRI-PORT(F20, F21): GeoClue2 client and map server client
        geoclue.cpp
        mapserver.cpp
    LIBRARIES
        Qt::Concurrent
        Qt::DBus
        Qt::Network
        PkgConfig::Pipewire
        PkgConfig::Aubio
        PkgConfig::Cava
        Sensors::Sensors
        caelestia-util
        caelestia-core
        caelestia-config
    DEPENDENCIES
        Caelestia
        Caelestia.Config
)

# NIRI-PORT(F22): what the shell draws under and over the map wallpaper (services/MapWallpaper.qml)
qt_add_shaders(caelestia-services "map_shaders"
    OPTIMIZED NOHLSL NOMSL
    GLSL "300es,330"
    PREFIX "/"
    FILES
        shaders/mapsea.frag
        shaders/mapsky.frag
)
