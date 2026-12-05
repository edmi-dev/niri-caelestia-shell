#pragma once

// NIRI-PORT(F21): HTTP client for the map server, mangamapd (fork-only file). core's Requests only does GET into
// a string; the map wallpaper needs a picture saved to a file, a PUT for the places and a bearer token.

#include <qjsvalue.h>
#include <qnetworkaccessmanager.h>
#include <qobject.h>
#include <qqmlintegration.h>
#include <qurl.h>

namespace caelestia::services {

class MapServer : public QObject {
    Q_OBJECT
    QML_ELEMENT

    // Sent as "Authorization: Bearer <token>"
    Q_PROPERTY(QString token MEMBER m_token NOTIFY tokenChanged)

public:
    explicit MapServer(QObject* parent = nullptr);

    // Saves the body to path (atomically) on 200. callback(status: int, error: string); status 0: no answer.
    Q_INVOKABLE void download(const QUrl& url, const QString& path, const QJSValue& callback, int timeoutMs = 200000);
    // GET, or PUT/POST with a JSON body. callback(status: int, body: string).
    Q_INVOKABLE void request(const QString& method, const QUrl& url, const QString& body, const QJSValue& callback);

    [[nodiscard]] Q_INVOKABLE static bool exists(const QString& path);
    // Keeps the newest `keep` *.png files of a directory, each with the .json of its name
    Q_INVOKABLE static void prune(const QString& dir, int keep);
    // NIRI-PORT(F23): keeps a secret typed in the settings in a file only its owner can read; empty text removes it
    Q_INVOKABLE static bool writeSecret(const QString& path, const QString& text);

signals:
    void tokenChanged();

private:
    [[nodiscard]] QNetworkRequest makeRequest(const QUrl& url, int timeoutMs) const;

    QString m_token;
    QNetworkAccessManager* m_manager;
};

} // namespace caelestia::services
