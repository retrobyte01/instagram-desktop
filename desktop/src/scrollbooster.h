#pragma once

#include <QCoreApplication>
#include <QEvent>
#include <QObject>
#include <QWheelEvent>
#include <algorithm>
#include <cmath>

// Scales mouse wheel and touchpad scroll deltas across all Qt Quick views
// (Flickable, ListView, GridView, ScrollView) for snappy desktop scrolling.
class ScrollBooster : public QObject {
    Q_OBJECT

public:
    explicit ScrollBooster(double scale = defaultScale(), QObject *parent = nullptr)
        : QObject(parent), m_scale(std::clamp(scale, 0.5, 8.0)) {}

    static double defaultScale() {
        bool ok = false;
        const double env = qEnvironmentVariable("INSTAGRAM_DESKTOP_SCROLL_SCALE").toDouble(&ok);
        return (ok && env >= 0.5 && env <= 8.0) ? env : 2.8;
    }

    double scale() const { return m_scale; }

    QPoint scalePoint(const QPoint &p) const {
        return QPoint(static_cast<int>(std::lround(p.x() * m_scale)),
                      static_cast<int>(std::lround(p.y() * m_scale)));
    }

protected:
    bool eventFilter(QObject *watched, QEvent *event) override {
        if (m_reentering || event->type() != QEvent::Wheel)
            return QObject::eventFilter(watched, event);

        auto *wheel = static_cast<QWheelEvent *>(event);
        const QPoint scaledPixel = scalePoint(wheel->pixelDelta());
        const QPoint scaledAngle = scalePoint(wheel->angleDelta());

        // Keep standard Qt wheel direction and metadata, boosting both touchpad and mouse wheel.
        QWheelEvent boosted(
            wheel->position(),
            wheel->globalPosition(),
            scaledPixel,
            scaledAngle,
            wheel->buttons(),
            wheel->modifiers(),
            wheel->phase(),
            wheel->inverted(),
            wheel->source(),
            wheel->pointingDevice());

        m_reentering = true;
        const bool handled = QCoreApplication::sendEvent(watched, &boosted);
        m_reentering = false;

        wheel->setAccepted(boosted.isAccepted());
        return handled;
    }

private:
    double m_scale = 2.8;
    bool m_reentering = false;
};
