#include "mapserver.hpp"

#include <qdir.h>
#include <qfileinfo.h>
#include <qloggingcategory.h>
#include <qnetworkreply.h>
#include <qnetworkrequest.h>
#include <qsavefile.h>

namespace {

Q_LOGGING_CATEGORY(lcMapServer, "caelestia.services.mapserver", QtInfoMsg)

} // namespace

namespace caelestia::services {

using Qt::StringLiterals::operator""_L1;
using Qt::StringLiterals::operator""_ba;
using Qt::StringLiterals::operator""_s;

MapServer::MapServer(QObject* parent)
    : QObject(parent)
    , m_manager(new QNetworkAccessManager(this)) {}

QNetworkRequest MapServer::makeRequest(const QUrl& url, int timeoutMs) const {
    QNetworkRequest request(url);
    request.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);
    request.setTransferTimeout(timeoutMs);
    if (!m_token.isEmpty())
        request.setRawHeader("Authorization"_ba, "Bearer "_ba + m_token.toUtf8());
    return request;
}

void MapServer::download(const QUrl& url, const QString& path, const QJSValue& callback, int timeoutMs) {
    auto* reply = m_manager->get(makeRequest(url, timeoutMs));

    connect(reply, &QNetworkReply::finished, this, [reply, path, callback] {
        reply->deleteLater();

        int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        QString error;

        if (status == 200) {
            QDir().mkpath(QFileInfo(path).absolutePath());
            QSaveFile file(path);
            if (!file.open(QIODevice::WriteOnly) || file.write(reply->readAll()) < 0 || !file.commit()) {
                error = file.errorString();
                status = -1;
            }
        } else if (status == 0) {
            error = reply->errorString();
        } else {
            error = QString::fromUtf8(reply->readAll().left(300));
        }

        if (!error.isEmpty())
            qCDebug(lcMapServer) << "download failed:" << status << error;
        if (callback.isCallable())
            callback.call({ status, error });
    });
}

void MapServer::request(const QString& method, const QUrl& url, const QString& body, const QJSValue& callback) {
    auto request = makeRequest(url, 15000);
    QNetworkReply* reply;

    if (method.compare("GET"_L1, Qt::CaseInsensitive) == 0) {
        reply = m_manager->get(request);
    } else {
        request.setHeader(QNetworkRequest::ContentTypeHeader, u"application/json"_s);
        reply = m_manager->sendCustomRequest(request, method.toUpper().toLatin1(), body.toUtf8());
    }

    connect(reply, &QNetworkReply::finished, this, [reply, callback] {
        reply->deleteLater();

        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const auto text = status == 0 ? reply->errorString() : QString::fromUtf8(reply->readAll());
        if (callback.isCallable())
            callback.call({ status, text });
    });
}

bool MapServer::exists(const QString& path) {
    const QFileInfo info(path);
    return info.isFile() && info.size() > 0;
}

void MapServer::prune(const QString& dir, int keep) {
    const auto files = QDir(dir).entryInfoList({ u"*.png"_s }, QDir::Files, QDir::Time);
    for (qsizetype i = qMax(0, keep); i < files.size(); ++i) {
        const auto path = files.at(i).absoluteFilePath();
        QFile::remove(path);
        // What was saved with the picture (NIRI-PORT(F22): the shore and the colours' turn)
        QFile::remove(path.chopped(4) + u".json"_s);
    }
}

bool MapServer::writeSecret(const QString& path, const QString& text) {
    if (text.isEmpty())
        return !QFile::exists(path) || QFile::remove(path);

    QDir().mkpath(QFileInfo(path).absolutePath());
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly))
        return false;
    file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner);
    return file.write(text.toUtf8()) >= 0 && file.commit();
}

} // namespace caelestia::services
