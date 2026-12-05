#pragma once

// NIRI-PORT(F20): GeoClue2 client (fork-only file). One-shot fixes over the system bus: refresh() starts the
// client, takes the first location GeoClue reports and stops it again, so Wi-Fi is only scanned when asked.

#include <qdbusextratypes.h>
#include <qobject.h>
#include <qqmlintegration.h>
#include <qtimer.h>

namespace caelestia::services {

class GeoClue : public QObject {
    Q_OBJECT
    QML_ELEMENT

    // The service is on the system bus or can be activated
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    // A refresh is in flight
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    // There has been at least one fix
    Q_PROPERTY(bool valid READ valid NOTIFY updated)
    Q_PROPERTY(double latitude READ latitude NOTIFY updated)
    Q_PROPERTY(double longitude READ longitude NOTIFY updated)
    // Metres
    Q_PROPERTY(double accuracy READ accuracy NOTIFY updated)
    // Why the last refresh failed, empty after a successful one
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
    // The [desktop id] section of geoclue.conf that allows this client
    Q_PROPERTY(QString desktopId MEMBER m_desktopId NOTIFY desktopIdChanged)
    // How long to wait for a fix, ms
    Q_PROPERTY(int timeout MEMBER m_timeout NOTIFY timeoutChanged)

public:
    explicit GeoClue(QObject* parent = nullptr);
    ~GeoClue() override;

    [[nodiscard]] bool available() const;
    [[nodiscard]] bool busy() const;
    [[nodiscard]] bool valid() const;
    [[nodiscard]] double latitude() const;
    [[nodiscard]] double longitude() const;
    [[nodiscard]] double accuracy() const;
    [[nodiscard]] QString error() const;

    Q_INVOKABLE void refresh();

signals:
    void availableChanged();
    void busyChanged();
    void updated();
    void errorChanged();
    void desktopIdChanged();
    void timeoutChanged();
    void failed(const QString& error);

private slots:
    void onLocationUpdated(const QDBusObjectPath& oldPath, const QDBusObjectPath& newPath);

private:
    void checkAvailable();
    void setAvailable(bool available);
    void setBusy(bool busy);
    void start();
    void readLocation(const QString& path);
    void onTimeout();
    void commit();
    void finish(const QString& error);
    void stopClient();

    bool m_available = false;
    bool m_busy = false;
    bool m_valid = false;
    double m_latitude = 0.0;
    double m_longitude = 0.0;
    double m_accuracy = 0.0;
    QString m_error;
    QString m_desktopId = QStringLiteral("caelestia-shell");
    int m_timeout = 60000;

    QString m_clientPath;
    // Bumped on every refresh and on finish, so replies of an abandoned attempt are ignored
    quint64 m_generation = 0;
    QTimer m_timer;

    // NIRI-PORT(F20): GeoClue gives what it has at once (the last fix, or a guess by IP address, kilometres off)
    // and the Wi-Fi fix seconds later, so a coarse fix is held while a finer one may still come
    bool m_held = false;
    double m_heldLatitude = 0.0;
    double m_heldLongitude = 0.0;
    double m_heldAccuracy = 0.0;
    QTimer m_settle;
};

} // namespace caelestia::services
