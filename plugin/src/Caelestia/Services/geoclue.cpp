#include "geoclue.hpp"

#include <qdbusconnection.h>
#include <qdbusconnectioninterface.h>
#include <qdbusmessage.h>
#include <qdbuspendingcall.h>
#include <qdbuspendingreply.h>
#include <qdbusservicewatcher.h>
#include <qloggingcategory.h>

namespace {

Q_LOGGING_CATEGORY(lcGeoClue, "caelestia.services.geoclue", QtInfoMsg)

} // namespace

namespace caelestia::services {

using Qt::StringLiterals::operator""_L1;
using Qt::StringLiterals::operator""_s;

namespace {

const auto service = u"org.freedesktop.GeoClue2"_s;
const auto managerPath = u"/org/freedesktop/GeoClue2/Manager"_s;
const auto managerIface = u"org.freedesktop.GeoClue2.Manager"_s;
const auto clientIface = u"org.freedesktop.GeoClue2.Client"_s;
const auto locationIface = u"org.freedesktop.GeoClue2.Location"_s;
const auto propsIface = u"org.freedesktop.DBus.Properties"_s;

// GClueAccuracyLevel: exact
constexpr uint accuracyExact = 8;

// Metres: a fix this good is taken at once
constexpr double fineAccuracy = 1000.0;
// How long a finer fix is waited for after a coarse one
constexpr int settleMs = 25000;

QDBusConnection bus() {
    return QDBusConnection::systemBus();
}

QDBusMessage call(const QString& path, const QString& iface, const QString& method, const QVariantList& args = {}) {
    auto msg = QDBusMessage::createMethodCall(service, path, iface, method);
    msg.setArguments(args);
    return msg;
}

QDBusMessage setProp(const QString& path, const QString& name, const QVariant& value) {
    return call(path, propsIface, u"Set"_s, { clientIface, name, QVariant::fromValue(QDBusVariant(value)) });
}

} // namespace

GeoClue::GeoClue(QObject* parent)
    : QObject(parent) {
    m_timer.setSingleShot(true);
    connect(&m_timer, &QTimer::timeout, this, &GeoClue::onTimeout);
    m_settle.setSingleShot(true);
    connect(&m_settle, &QTimer::timeout, this, &GeoClue::commit);

    // A restarted GeoClue forgets its clients
    auto* watcher = new QDBusServiceWatcher(service, bus(), QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceOwnerChanged, this, [this] {
        m_clientPath.clear();
        checkAvailable();
    });

    checkAvailable();
}

GeoClue::~GeoClue() {
    if (m_busy)
        stopClient();
}

bool GeoClue::available() const {
    return m_available;
}

bool GeoClue::busy() const {
    return m_busy;
}

bool GeoClue::valid() const {
    return m_valid;
}

double GeoClue::latitude() const {
    return m_latitude;
}

double GeoClue::longitude() const {
    return m_longitude;
}

double GeoClue::accuracy() const {
    return m_accuracy;
}

QString GeoClue::error() const {
    return m_error;
}

void GeoClue::setAvailable(bool available) {
    if (m_available == available)
        return;
    m_available = available;
    emit availableChanged();
}

void GeoClue::setBusy(bool busy) {
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

void GeoClue::checkAvailable() {
    auto* iface = bus().interface();
    if (!iface) {
        setAvailable(false);
        return;
    }

    // Running, or installed and started by the bus on the first call
    auto* watcher = new QDBusPendingCallWatcher(iface->asyncCall(u"ListActivatableNames"_s), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* w) {
        const QDBusPendingReply<QStringList> reply = *w;
        w->deleteLater();

        if (!reply.isError() && reply.value().contains(service)) {
            setAvailable(true);
            return;
        }

        auto* iface = bus().interface();
        setAvailable(iface && iface->isServiceRegistered(service).value());
    });
}

void GeoClue::refresh() {
    if (m_busy)
        return;

    setBusy(true);
    ++m_generation;
    m_held = false;
    m_timer.start(qMax(1000, m_timeout));

    if (!m_clientPath.isEmpty()) {
        start();
        return;
    }

    const auto gen = m_generation;
    auto* watcher = new QDBusPendingCallWatcher(bus().asyncCall(call(managerPath, managerIface, u"GetClient"_s)), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, gen](QDBusPendingCallWatcher* w) {
        const QDBusPendingReply<QDBusObjectPath> reply = *w;
        w->deleteLater();

        if (gen != m_generation)
            return;

        if (reply.isError()) {
            finish(reply.error().message());
            return;
        }

        m_clientPath = reply.value().path();
        // A stale connection to an old path is harmless: the path is per client
        bus().connect(service, m_clientPath, clientIface, u"LocationUpdated"_s, this,
            SLOT(onLocationUpdated(QDBusObjectPath, QDBusObjectPath)));
        start();
    });
}

void GeoClue::start() {
    // The bus keeps the order of one connection's calls, so only the last reply is watched
    bus().asyncCall(setProp(m_clientPath, u"DesktopId"_s, m_desktopId));
    bus().asyncCall(setProp(m_clientPath, u"RequestedAccuracyLevel"_s, accuracyExact));

    const auto gen = m_generation;
    auto* watcher = new QDBusPendingCallWatcher(bus().asyncCall(call(m_clientPath, clientIface, u"Start"_s)), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, gen](QDBusPendingCallWatcher* w) {
        const QDBusPendingReply<> reply = *w;
        w->deleteLater();

        if (gen != m_generation || !reply.isError())
            return;

        // The client may be gone (GeoClue drops idle ones): ask for a new one next time
        m_clientPath.clear();
        finish(reply.error().message());
    });
}

void GeoClue::onLocationUpdated(const QDBusObjectPath& oldPath, const QDBusObjectPath& newPath) {
    Q_UNUSED(oldPath)

    if (m_busy)
        readLocation(newPath.path());
}

void GeoClue::readLocation(const QString& path) {
    const auto gen = m_generation;
    auto* watcher =
        new QDBusPendingCallWatcher(bus().asyncCall(call(path, propsIface, u"GetAll"_s, { locationIface })), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, gen](QDBusPendingCallWatcher* w) {
        const QDBusPendingReply<QVariantMap> reply = *w;
        w->deleteLater();

        if (gen != m_generation)
            return;

        if (reply.isError()) {
            if (m_held)
                commit();
            else
                finish(reply.error().message());
            return;
        }

        const auto props = reply.value();
        bool latOk = false;
        bool lonOk = false;
        const double lat = props.value(u"Latitude"_s).toDouble(&latOk);
        const double lon = props.value(u"Longitude"_s).toDouble(&lonOk);

        if (!latOk || !lonOk || qAbs(lat) > 90.0 || qAbs(lon) > 180.0) {
            if (m_held)
                commit();
            else
                finish(u"GeoClue returned no coordinates"_s);
            return;
        }

        // Unknown accuracy counts as coarse
        const double reported = props.value(u"Accuracy"_s).toDouble();
        const double accuracy = reported > 0.0 ? reported : 1e9;
        qCDebug(lcGeoClue) << "fix" << lat << lon << "accuracy" << reported;

        if (!m_held || accuracy <= m_heldAccuracy) {
            m_held = true;
            m_heldLatitude = lat;
            m_heldLongitude = lon;
            m_heldAccuracy = accuracy;
        }

        if (m_heldAccuracy <= fineAccuracy || !m_timer.isActive())
            commit();
        else if (!m_settle.isActive())
            m_settle.start(qMin(settleMs, qMax(0, m_timer.remainingTime() - 1000)));
    });
}

void GeoClue::commit() {
    if (!m_busy || !m_held)
        return;

    m_latitude = m_heldLatitude;
    m_longitude = m_heldLongitude;
    m_accuracy = m_heldAccuracy >= 1e9 ? 0.0 : m_heldAccuracy;
    m_valid = true;
    emit updated();
    finish({});
}

void GeoClue::onTimeout() {
    if (!m_busy)
        return;

    if (m_held) {
        commit();
        return;
    }

    if (m_clientPath.isEmpty()) {
        finish(u"GeoClue did not answer"_s);
        return;
    }

    // No update signal: the client may still hold a location from before
    const auto gen = m_generation;
    auto* watcher = new QDBusPendingCallWatcher(
        bus().asyncCall(call(m_clientPath, propsIface, u"Get"_s, { clientIface, u"Location"_s })), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, gen](QDBusPendingCallWatcher* w) {
        const QDBusPendingReply<QDBusVariant> reply = *w;
        w->deleteLater();

        if (gen != m_generation)
            return;

        const auto path = reply.isError() ? QString() : reply.value().variant().value<QDBusObjectPath>().path();
        if (path.isEmpty() || path == "/"_L1)
            finish(u"No location within the time limit"_s);
        else
            readLocation(path);
    });
}

void GeoClue::finish(const QString& error) {
    ++m_generation;
    m_timer.stop();
    m_settle.stop();
    m_held = false;
    stopClient();

    if (m_error != error) {
        m_error = error;
        emit errorChanged();
    }

    setBusy(false);

    if (!error.isEmpty()) {
        qCWarning(lcGeoClue) << "no fix:" << error;
        emit failed(error);
    }
}

void GeoClue::stopClient() {
    if (!m_clientPath.isEmpty())
        bus().asyncCall(call(m_clientPath, clientIface, u"Stop"_s));
}

} // namespace caelestia::services
