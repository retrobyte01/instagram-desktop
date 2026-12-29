// instagram-desktop — native Qt 6 Quick desktop client for Instagram.

#include <QGuiApplication>
#include <QIcon>
#include <QKeySequence>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>
#include <QUrl>

#include "backend.h"
#include "circleimage.h"
#include "scrollbooster.h"
#include "theme.h"
#include "translator.h"

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    app.setApplicationName("instagram-desktop");
    app.setApplicationVersion("0.3.2");

    app.setDesktopFileName("instagram-desktop");
    app.setWindowIcon(QIcon::fromTheme("instagram-desktop", QIcon(":/instagram-desktop.svg")));

    QQuickStyle::setStyle("Material");
    qmlRegisterType<CircleImage>("Instagram", 1, 0, "CircleImage");

    const bool startMock = app.arguments().contains(QStringLiteral("--mock"))
                           || qEnvironmentVariableIntValue("INSTAGRAM_DESKTOP_MOCK") == 1;

    Translator translator;
    app.installTranslator(&translator);

    Theme theme;
    Backend backend(startMock);

    QQmlApplicationEngine engine;
    QObject::connect(&translator, &Translator::changed, &engine, &QQmlEngine::retranslate);
    engine.rootContext()->setContextProperty("translator", &translator);
    engine.rootContext()->setContextProperty("theme", &theme);
    engine.rootContext()->setContextProperty("backend", &backend);
    engine.load(QUrl("qrc:/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return 1;

    ScrollBooster scrollBooster(ScrollBooster::defaultScale(), &app);
    if (auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst()))
        window->installEventFilter(&scrollBooster);

    if (const QString shot = qEnvironmentVariable("OMARCHY_LOOK_SCREENSHOT"); !shot.isEmpty()) {
        const QStringList size = qEnvironmentVariable("OMARCHY_LOOK_SIZE").split('x');
        if (auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst()); window && size.size() == 2)
            window->resize(size[0].toInt(), size[1].toInt());
        if (qEnvironmentVariableIsSet("OMARCHY_LOOK_TAB")) {
            const int tabIndex = qEnvironmentVariableIntValue("OMARCHY_LOOK_TAB");
            QTimer::singleShot(1100, &app, [&engine, tabIndex] {
                if (QObject *root = engine.rootObjects().constFirst())
                    root->setProperty("tab", tabIndex);
            });
        }
        const QStringList keys = qEnvironmentVariable("OMARCHY_LOOK_KEYS").split(' ', Qt::SkipEmptyParts);
        for (int i = 0; i < keys.size(); ++i) {
            QTimer::singleShot(1100 + i * 350, &app, [&engine, key = QKeySequence(keys[i])] {
                for (QObject *shortcut : engine.rootObjects().constFirst()->findChildren<QObject *>()) {
                    if (qstrcmp(shortcut->metaObject()->className(), "QQuickShortcut") == 0
                        && shortcut->property("enabled").toBool()
                        && QKeySequence(shortcut->property("sequence").toString()) == key) {
                        QMetaObject::invokeMethod(shortcut, "activated");
                        break;
                    }
                }
            });
        }
        const int delay = qEnvironmentVariableIsSet("OMARCHY_LOOK_DELAY_MS") ? qEnvironmentVariableIntValue("OMARCHY_LOOK_DELAY_MS") : 1800;
        QTimer::singleShot(1100 + keys.size() * 350 + delay, &app, [&engine, shot] {
            if (auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst()))
                window->grabWindow().save(shot);
            QCoreApplication::quit();
        });
    }

    return app.exec();
}
