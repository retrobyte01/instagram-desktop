#include "circleimage.h"

#include <QCache>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QPainter>
#include <QPainterPath>
#include <QUrl>

namespace {

QNetworkAccessManager *sharedNam() {
    static QNetworkAccessManager nam;
    return &nam;
}

QCache<QString, QImage> &sharedCache() {
    static QCache<QString, QImage> cache(128);
    return cache;
}

} // namespace

CircleImage::CircleImage(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setAntialiasing(true);
    setOpaquePainting(false);
}

CircleImage::~CircleImage() {
    if (m_reply) {
        m_reply->abort();
        m_reply->deleteLater();
    }
}

void CircleImage::setSource(const QString &url) {
    if (m_source == url)
        return;
    m_source = url;
    emit sourceChanged();

    if (m_reply) {
        m_reply->abort();
        m_reply->deleteLater();
        m_reply = nullptr;
    }

    if (url.trimmed().isEmpty()) {
        setLoadedImage({});
        return;
    }

    if (const QImage *cached = sharedCache().object(url)) {
        setLoadedImage(*cached);
        return;
    }

    const QUrl parsed(url);
    if (parsed.isLocalFile()) {
        QImage img(parsed.toLocalFile());
        if (!img.isNull()) {
            sharedCache().insert(url, new QImage(img));
            setLoadedImage(img);
        }
        return;
    }

    setLoadedImage({});
    startFetch(url);
}

void CircleImage::setLoadedImage(const QImage &img) {
    const bool wasReady = ready();
    m_image = img;
    if (wasReady != ready())
        emit readyChanged();
    update();
}

void CircleImage::startFetch(const QString &url) {
    QNetworkRequest req{QUrl(url)};
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    req.setTransferTimeout(10000);
    m_reply = sharedNam()->get(req);
    connect(m_reply, &QNetworkReply::finished, this, [this, url, reply = m_reply.data()] {
        if (!reply)
            return;
        reply->deleteLater();
        if (m_reply == reply)
            m_reply = nullptr;
        if (reply->error() != QNetworkReply::NoError || m_source != url)
            return;
        const QByteArray bytes = reply->readAll();
        QImage img;
        if (img.loadFromData(bytes)) {
            sharedCache().insert(url, new QImage(img));
            setLoadedImage(img);
        }
    });
}

void CircleImage::paint(QPainter *painter) {
    if (m_image.isNull() || width() <= 0 || height() <= 0)
        return;

    const QRectF bounds(0, 0, width(), height());
    QPainterPath clipPath;
    clipPath.addEllipse(bounds);

    painter->setRenderHint(QPainter::Antialiasing, true);
    painter->setRenderHint(QPainter::SmoothPixmapTransform, true);
    painter->setClipPath(clipPath);

    // PreserveAspectCrop center-crop onto the circular bounds.
    const QSizeF imgSize = m_image.size();
    const double scale = qMax(bounds.width() / imgSize.width(), bounds.height() / imgSize.height());
    const double srcW = bounds.width() / scale;
    const double srcH = bounds.height() / scale;
    const QRectF srcRect((imgSize.width() - srcW) * 0.5,
                         (imgSize.height() - srcH) * 0.5,
                         srcW,
                         srcH);
    painter->drawImage(bounds, m_image, srcRect);
}
