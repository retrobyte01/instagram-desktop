#pragma once

#include <QImage>
#include <QPointer>
#include <QQuickPaintedItem>

class QNetworkReply;

// Lightweight anti-aliased circular image item with shared in-memory cache.
// Works identically across OpenGL, Vulkan, software, and offscreen renderers.
class CircleImage : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(bool ready READ ready NOTIFY readyChanged)

public:
    explicit CircleImage(QQuickItem *parent = nullptr);
    ~CircleImage() override;

    QString source() const { return m_source; }
    void setSource(const QString &url);

    bool ready() const { return !m_image.isNull(); }

    void paint(QPainter *painter) override;

signals:
    void sourceChanged();
    void readyChanged();

private:
    void startFetch(const QString &url);
    void setLoadedImage(const QImage &img);

    QString m_source;
    QImage m_image;
    QPointer<QNetworkReply> m_reply;
};
