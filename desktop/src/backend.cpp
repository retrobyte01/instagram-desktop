#include "backend.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

namespace {

QVariantList arrayToVariantList(const QJsonArray &array) {
    QVariantList result;
    result.reserve(array.size());
    for (const QJsonValue &v : array)
        result.append(v.toVariant());
    return result;
}

} // namespace

Backend::Backend(bool startMock, bool autoStartProcess, QObject *parent)
    : QObject(parent), m_mockMode(startMock) {
    if (autoStartProcess)
        startRpcProcess(startMock);
}

Backend::~Backend() {
    stopRpcProcess();
}

QString Backend::findRpcScript() const {
    const QString envPath = qEnvironmentVariable("INSTAGRAM_DESKTOP_RPC");
    if (!envPath.isEmpty() && QFileInfo::exists(envPath))
        return envPath;

    const QString appDir = QCoreApplication::applicationDirPath();
    const QStringList candidates{
        QDir(appDir).absoluteFilePath(QStringLiteral("../../dist/rpc-server.js")),
        QDir(appDir).absoluteFilePath(QStringLiteral("../dist/rpc-server.js")),
        QDir(appDir).absoluteFilePath(QStringLiteral("../share/instagram-desktop/rpc-server.js")),
        QDir::homePath() + QStringLiteral("/Work/instagram-desktop/dist/rpc-server.js"),
        QDir::currentPath() + QStringLiteral("/dist/rpc-server.js"),
        QDir::currentPath() + QStringLiteral("/../dist/rpc-server.js"),
    };
    for (const QString &candidate : candidates) {
        if (QFileInfo::exists(candidate))
            return QFileInfo(candidate).absoluteFilePath();
    }
    return {};
}

void Backend::startRpcProcess(bool mock) {
    stopRpcProcess();
    m_mockMode = mock;
    m_backendReady = false;
    m_authError.clear();
    emit backendReadyChanged();
    emit authChanged();

    const QString script = findRpcScript();
    if (script.isEmpty()) {
        m_authError = tr("Backend script (dist/rpc-server.js) not found.");
        emit authChanged();
        setStatus(m_authError);
        return;
    }

    QString node = QStandardPaths::findExecutable(QStringLiteral("node"));
    if (node.isEmpty())
        node = QStringLiteral("/usr/bin/node");

    m_process = new QProcess(this);
    m_process->setWorkingDirectory(QFileInfo(script).dir().absoluteFilePath(QStringLiteral("..")));
    m_process->setProcessChannelMode(QProcess::SeparateChannels);

    connect(m_process, &QProcess::readyReadStandardOutput, this, &Backend::handleStdout);
    connect(m_process, &QProcess::readyReadStandardError, this, [this] {
        // Keep stderr non-blocking and silent unless needed.
        if (m_process)
            m_process->readAllStandardError();
    });
    connect(m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError) {
        m_backendReady = false;
        m_authBusy = false;
        m_authError = tr("Could not start Node backend.");
        emit backendReadyChanged();
        emit authChanged();
    });
    connect(m_process, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this, [this](int, QProcess::ExitStatus) {
        m_backendReady = false;
        m_pending.clear();
        emit backendReadyChanged();
    });

    QStringList args{script};
    if (mock)
        args << QStringLiteral("--mock");
    m_process->start(node, args);
}

void Backend::stopRpcProcess() {
    if (!m_process)
        return;
    QProcess *proc = m_process;
    m_process = nullptr;
    proc->disconnect(this);
    if (proc->state() != QProcess::NotRunning) {
        proc->closeWriteChannel();
        if (!proc->waitForFinished(400)) {
            proc->terminate();
            if (!proc->waitForFinished(400))
                proc->kill();
        }
    }
    proc->deleteLater();
    m_pending.clear();
    m_readBuffer.clear();
}

void Backend::callRpc(const QString &method, const QJsonObject &params, Callback callback) {
    if (!m_process || m_process->state() != QProcess::Running) {
        if (callback)
            callback({}, tr("Backend is not running."));
        return;
    }
    const int id = m_nextRequestId++;
    if (callback)
        m_pending.insert(id, std::move(callback));

    const QJsonObject payload{
        {QStringLiteral("jsonrpc"), QStringLiteral("2.0")},
        {QStringLiteral("id"), id},
        {QStringLiteral("method"), method},
        {QStringLiteral("params"), params},
    };
    const QByteArray line = QJsonDocument(payload).toJson(QJsonDocument::Compact) + '\n';
    m_process->write(line);
}

void Backend::handleStdout() {
    if (!m_process)
        return;
    m_readBuffer.append(m_process->readAllStandardOutput());
    while (true) {
        const qsizetype newline = m_readBuffer.indexOf('\n');
        if (newline < 0)
            break;
        const QByteArray line = m_readBuffer.left(newline).trimmed();
        m_readBuffer.remove(0, newline + 1);
        if (line.isEmpty())
            continue;

        const QJsonDocument doc = QJsonDocument::fromJson(line);
        if (!doc.isObject())
            continue;
        const QJsonObject obj = doc.object();

        if (!obj.contains(QStringLiteral("id")) || obj.value(QStringLiteral("id")).isNull()) {
            const QString method = obj.value(QStringLiteral("method")).toString();
            if (method.startsWith(QStringLiteral("event.")))
                handleEvent(method.mid(6), obj.value(QStringLiteral("params")).toObject());
            continue;
        }

        const int id = obj.value(QStringLiteral("id")).toInt();
        const auto it = m_pending.find(id);
        if (it == m_pending.end())
            continue;
        Callback cb = it.value();
        m_pending.erase(it);

        if (obj.contains(QStringLiteral("error"))) {
            const QString message = obj.value(QStringLiteral("error")).toObject().value(QStringLiteral("message")).toString();
            cb({}, message.isEmpty() ? tr("Request failed.") : message);
        } else {
            cb(obj.value(QStringLiteral("result")).toObject(), {});
        }
    }
}

void Backend::handleEvent(const QString &event, const QJsonObject &params) {
    if (event == QStringLiteral("ready")) {
        m_backendReady = true;
        emit backendReadyChanged();

        if (m_mockMode) {
            m_authBusy = true;
            emit authChanged();
            callRpc(QStringLiteral("auth.trySession"), {}, [this](const QJsonObject &res, const QString &) {
                m_authBusy = false;
                if (res.value(QStringLiteral("success")).toBool()) {
                    m_authenticated = true;
                    m_currentUsername = res.value(QStringLiteral("username")).toString();
                    m_realtimeStatus = QStringLiteral("connected");
                    emit realtimeStatusChanged();
                    emit authChanged();
                    refreshAll();
                } else {
                    emit authChanged();
                }
            });
        } else {
            callRpc(QStringLiteral("auth.trySession"), {}, [this](const QJsonObject &res, const QString &) {
                if (res.value(QStringLiteral("success")).toBool()) {
                    m_authenticated = true;
                    m_currentUsername = res.value(QStringLiteral("username")).toString();
                    emit authChanged();
                    refreshAll();
                }
            });
        }
        return;
    }

    if (event == QStringLiteral("realtimeStatus")) {
        m_realtimeStatus = params.value(QStringLiteral("status")).toString();
        emit realtimeStatusChanged();
        return;
    }

    if (event == QStringLiteral("message")) {
        const QVariantMap msg = params.toVariantMap();
        const QString threadId = msg.value(QStringLiteral("threadId")).toString();
        if (threadId == m_activeThreadId) {
            bool exists = false;
            for (const QVariant &v : m_messages) {
                if (v.toMap().value(QStringLiteral("id")).toString() == msg.value(QStringLiteral("id")).toString()) {
                    exists = true;
                    break;
                }
            }
            if (!exists) {
                m_messages.append(msg);
                emit messagesChanged();
            }
        }
        for (qsizetype i = 0; i < m_threads.size(); ++i) {
            QVariantMap t = m_threads[i].toMap();
            if (t.value(QStringLiteral("id")).toString() == threadId) {
                t[QStringLiteral("preview")] = msg.value(QStringLiteral("text")).toString();
                t[QStringLiteral("unread")] = threadId != m_activeThreadId;
                t[QStringLiteral("lastActivity")] = msg.value(QStringLiteral("timestamp"));
                m_threads.removeAt(i);
                m_threads.prepend(t);
                emit threadsChanged();
                break;
            }
        }
        return;
    }

    if (event == QStringLiteral("reaction")) {
        const QString threadId = params.value(QStringLiteral("threadId")).toString();
        const QString itemId = params.value(QStringLiteral("itemId")).toString();
        if (threadId == m_activeThreadId) {
            for (qsizetype i = 0; i < m_messages.size(); ++i) {
                QVariantMap m = m_messages[i].toMap();
                if (m.value(QStringLiteral("id")).toString() == itemId) {
                    QVariantList reactions = m.value(QStringLiteral("reactions")).toList();
                    reactions.append(QVariantMap{
                        {QStringLiteral("emoji"), params.value(QStringLiteral("emoji")).toString()},
                        {QStringLiteral("senderId"), params.value(QStringLiteral("userId")).toString()},
                    });
                    m[QStringLiteral("reactions")] = reactions;
                    m_messages[i] = m;
                    emit messagesChanged();
                    break;
                }
            }
        }
        return;
    }

    if (event == QStringLiteral("error")) {
        setStatus(params.value(QStringLiteral("message")).toString());
    }
}

void Backend::setStatus(const QString &message) {
    m_statusMessage = message;
    emit statusChanged();
}

void Backend::dismissStatus() {
    m_statusMessage.clear();
    emit statusChanged();
}

int Backend::unreadCount() const {
    int count = 0;
    for (const QVariant &v : m_threads) {
        if (v.toMap().value(QStringLiteral("unread")).toBool())
            ++count;
    }
    return count;
}

void Backend::startMockDemo() {
    startRpcProcess(true);
}

void Backend::login(const QString &username, const QString &password, bool useSms) {
    if (username.trimmed().isEmpty() || password.isEmpty()) {
        m_authError = tr("Enter your username and password.");
        emit authChanged();
        return;
    }
    if (m_mockMode) {
        startRpcProcess(false);
    }
    m_authBusy = true;
    m_authError.clear();
    m_needsVerification = false;
    emit authChanged();

    QJsonObject params{
        {QStringLiteral("username"), username.trimmed()},
        {QStringLiteral("password"), password},
    };
    if (useSms)
        params.insert(QStringLiteral("otpMethod"), QStringLiteral("sms"));

    callRpc(QStringLiteral("auth.login"), params, [this](const QJsonObject &res, const QString &err) {
        m_authBusy = false;
        if (!err.isEmpty()) {
            m_authError = err;
            emit authChanged();
            return;
        }
        if (res.value(QStringLiteral("success")).toBool()) {
            m_authenticated = true;
            m_needsVerification = false;
            m_currentUsername = res.value(QStringLiteral("username")).toString();
            emit authChanged();
            refreshAll();
            return;
        }
        const QString msg = res.value(QStringLiteral("verificationMessage")).toString();
        if (!msg.isEmpty()) {
            m_needsVerification = true;
            m_verificationMessage = msg;
            m_verificationMethod = res.value(QStringLiteral("verificationMethod")).toString();
            emit authChanged();
            return;
        }
        m_authError = res.value(QStringLiteral("error")).toString(tr("Sign in failed."));
        emit authChanged();
    });
}

void Backend::submitVerificationCode(const QString &code) {
    if (code.trimmed().isEmpty()) {
        m_authError = tr("Enter the verification code.");
        emit authChanged();
        return;
    }
    m_authBusy = true;
    m_authError.clear();
    emit authChanged();

    callRpc(QStringLiteral("auth.submitCode"), {{QStringLiteral("code"), code.trimmed()}},
            [this](const QJsonObject &res, const QString &err) {
                m_authBusy = false;
                if (!err.isEmpty()) {
                    m_authError = err;
                    emit authChanged();
                    return;
                }
                if (res.value(QStringLiteral("success")).toBool()) {
                    m_authenticated = true;
                    m_needsVerification = false;
                    m_currentUsername = res.value(QStringLiteral("username")).toString();
                    emit authChanged();
                    refreshAll();
                    return;
                }
                m_authError = res.value(QStringLiteral("error")).toString(tr("Verification failed."));
                emit authChanged();
            });
}

void Backend::logout() {
    callRpc(QStringLiteral("auth.logout"), {}, [this](const QJsonObject &, const QString &) {
        m_authenticated = false;
        m_needsVerification = false;
        m_currentUsername.clear();
        m_feedPosts.clear();
        m_savedPosts.clear();
        m_storyTray.clear();
        m_activeStories.clear();
        m_threads.clear();
        m_messages.clear();
        m_activeThreadId.clear();
        m_activeThreadTitle.clear();
        m_profile.clear();
        emit authChanged();
        emit feedChanged();
        emit savedChanged();
        emit storiesChanged();
        emit activeStoriesChanged();
        emit threadsChanged();
        emit messagesChanged();
        emit profileChanged();
    });
}

void Backend::clearAuthError() {
    m_authError.clear();
    emit authChanged();
}

void Backend::refreshAll() {
    loadFeed(false);
    loadStoryTray();
    loadThreads(false);
    loadProfile({});
    loadSaved();
}

void Backend::loadFeed(bool loadMore) {
    m_feedLoading = true;
    emit feedChanged();
    callRpc(QStringLiteral("feed.list"), {{QStringLiteral("loadMore"), loadMore}},
            [this, loadMore](const QJsonObject &res, const QString &err) {
                m_feedLoading = false;
                if (!err.isEmpty()) {
                    setStatus(err);
                    emit feedChanged();
                    return;
                }
                const QVariantList posts = arrayToVariantList(res.value(QStringLiteral("posts")).toArray());
                if (loadMore)
                    m_feedPosts.append(posts);
                else
                    m_feedPosts = posts;
                m_feedHasMore = res.value(QStringLiteral("hasMore")).toBool();
                emit feedChanged();
            });
}

void Backend::loadSaved() {
    m_savedLoading = true;
    emit savedChanged();
    callRpc(QStringLiteral("saved.list"), {}, [this](const QJsonObject &res, const QString &err) {
        m_savedLoading = false;
        if (!err.isEmpty()) {
            setStatus(err);
            emit savedChanged();
            return;
        }
        m_savedPosts = arrayToVariantList(res.value(QStringLiteral("posts")).toArray());
        emit savedChanged();
    });
}

void Backend::toggleLike(const QString &mediaId) {
    bool targetLiked = true;
    for (qsizetype i = 0; i < m_feedPosts.size(); ++i) {
        QVariantMap p = m_feedPosts[i].toMap();
        if (p.value(QStringLiteral("id")).toString() == mediaId) {
            targetLiked = !p.value(QStringLiteral("hasLiked")).toBool();
            p[QStringLiteral("hasLiked")] = targetLiked;
            const int count = p.value(QStringLiteral("likeCount")).toInt();
            p[QStringLiteral("likeCount")] = qMax(0, count + (targetLiked ? 1 : -1));
            m_feedPosts[i] = p;
            emit feedChanged();
            break;
        }
    }
    callRpc(QStringLiteral("feed.like"),
            {{QStringLiteral("mediaId"), mediaId}, {QStringLiteral("liked"), targetLiked}},
            [this](const QJsonObject &, const QString &err) {
                if (!err.isEmpty())
                    setStatus(err);
            });
}

void Backend::toggleSave(const QString &mediaId) {
    bool targetSaved = true;
    for (qsizetype i = 0; i < m_feedPosts.size(); ++i) {
        QVariantMap p = m_feedPosts[i].toMap();
        if (p.value(QStringLiteral("id")).toString() == mediaId) {
            targetSaved = !p.value(QStringLiteral("hasSaved")).toBool();
            p[QStringLiteral("hasSaved")] = targetSaved;
            m_feedPosts[i] = p;
            emit feedChanged();
            break;
        }
    }
    callRpc(QStringLiteral("feed.save"),
            {{QStringLiteral("mediaId"), mediaId}, {QStringLiteral("saved"), targetSaved}},
            [this](const QJsonObject &, const QString &err) {
                if (!err.isEmpty())
                    setStatus(err);
                else
                    loadSaved();
            });
}

void Backend::loadComments(const QString &mediaId) {
    m_commentsMediaId = mediaId;
    m_comments.clear();
    m_commentsLoading = true;
    emit commentsChanged();

    callRpc(QStringLiteral("feed.comments"), {{QStringLiteral("mediaId"), mediaId}},
            [this, mediaId](const QJsonObject &res, const QString &err) {
                if (m_commentsMediaId != mediaId)
                    return;
                m_commentsLoading = false;
                if (!err.isEmpty()) {
                    setStatus(err);
                    emit commentsChanged();
                    return;
                }
                m_comments = arrayToVariantList(res.value(QStringLiteral("comments")).toArray());
                emit commentsChanged();
            });
}

void Backend::addComment(const QString &mediaId, const QString &text) {
    const QString trimmed = text.trimmed();
    if (trimmed.isEmpty())
        return;
    callRpc(QStringLiteral("feed.addComment"),
            {{QStringLiteral("mediaId"), mediaId}, {QStringLiteral("text"), trimmed}},
            [this, mediaId](const QJsonObject &res, const QString &err) {
                if (!err.isEmpty()) {
                    setStatus(err);
                    return;
                }
                const QVariantMap comment = res.value(QStringLiteral("comment")).toObject().toVariantMap();
                if (!comment.isEmpty() && m_commentsMediaId == mediaId) {
                    m_comments.append(comment);
                    emit commentsChanged();
                }
                for (qsizetype i = 0; i < m_feedPosts.size(); ++i) {
                    QVariantMap p = m_feedPosts[i].toMap();
                    if (p.value(QStringLiteral("id")).toString() == mediaId) {
                        p[QStringLiteral("commentCount")] = p.value(QStringLiteral("commentCount")).toInt() + 1;
                        m_feedPosts[i] = p;
                        emit feedChanged();
                        break;
                    }
                }
            });
}

void Backend::loadStoryTray() {
    callRpc(QStringLiteral("stories.tray"), {}, [this](const QJsonObject &res, const QString &err) {
        if (!err.isEmpty()) {
            setStatus(err);
            return;
        }
        m_storyTray = arrayToVariantList(res.value(QStringLiteral("tray")).toArray());
        emit storiesChanged();
    });
}

void Backend::openUserStories(const QString &userId) {
    m_storiesLoading = true;
    m_activeStories.clear();
    emit activeStoriesChanged();

    callRpc(QStringLiteral("stories.user"), {{QStringLiteral("userId"), userId}},
            [this, userId](const QJsonObject &res, const QString &err) {
                m_storiesLoading = false;
                if (!err.isEmpty()) {
                    setStatus(err);
                    emit activeStoriesChanged();
                    return;
                }
                m_activeStories = arrayToVariantList(res.value(QStringLiteral("stories")).toArray());
                emit activeStoriesChanged();
                callRpc(QStringLiteral("stories.markSeen"), {{QStringLiteral("userId"), userId}}, nullptr);
                for (qsizetype i = 0; i < m_storyTray.size(); ++i) {
                    QVariantMap s = m_storyTray[i].toMap();
                    if (s.value(QStringLiteral("pk")).toString() == userId) {
                        s[QStringLiteral("hasUnseen")] = false;
                        m_storyTray[i] = s;
                        emit storiesChanged();
                        break;
                    }
                }
            });
}

void Backend::closeStories() {
    m_activeStories.clear();
    m_storiesLoading = false;
    emit activeStoriesChanged();
}

void Backend::loadThreads(bool loadMore) {
    m_threadsLoading = true;
    emit threadsChanged();
    callRpc(QStringLiteral("direct.threads"), {{QStringLiteral("loadMore"), loadMore}},
            [this, loadMore](const QJsonObject &res, const QString &err) {
                m_threadsLoading = false;
                if (!err.isEmpty()) {
                    setStatus(err);
                    emit threadsChanged();
                    return;
                }
                const QVariantList list = arrayToVariantList(res.value(QStringLiteral("threads")).toArray());
                if (loadMore)
                    m_threads.append(list);
                else
                    m_threads = list;
                if (res.contains(QStringLiteral("realtimeStatus"))) {
                    m_realtimeStatus = res.value(QStringLiteral("realtimeStatus")).toString();
                    emit realtimeStatusChanged();
                }
                emit threadsChanged();

                if (m_activeThreadId.isEmpty() && !m_threads.isEmpty()) {
                    const QVariantMap first = m_threads.first().toMap();
                    openThread(first.value(QStringLiteral("id")).toString(),
                               first.value(QStringLiteral("title")).toString());
                }
            });
}

void Backend::openThread(const QString &threadId, const QString &title) {
    m_activeThreadId = threadId;
    m_activeThreadTitle = title;
    m_messages.clear();
    m_messagesLoading = true;
    emit messagesChanged();

    callRpc(QStringLiteral("direct.messages"), {{QStringLiteral("threadId"), threadId}},
            [this, threadId](const QJsonObject &res, const QString &err) {
                if (m_activeThreadId != threadId)
                    return;
                m_messagesLoading = false;
                if (!err.isEmpty()) {
                    setStatus(err);
                    emit messagesChanged();
                    return;
                }
                m_messages = arrayToVariantList(res.value(QStringLiteral("messages")).toArray());
                emit messagesChanged();
                if (!m_messages.isEmpty()) {
                    const QString lastId = m_messages.last().toMap().value(QStringLiteral("id")).toString();
                    callRpc(QStringLiteral("direct.markSeen"),
                            {{QStringLiteral("threadId"), threadId}, {QStringLiteral("itemId"), lastId}},
                            nullptr);
                }
                for (qsizetype i = 0; i < m_threads.size(); ++i) {
                    QVariantMap t = m_threads[i].toMap();
                    if (t.value(QStringLiteral("id")).toString() == threadId) {
                        t[QStringLiteral("unread")] = false;
                        m_threads[i] = t;
                        emit threadsChanged();
                        break;
                    }
                }
            });
}

void Backend::sendMessage(const QString &text, const QString &replyToId) {
    const QString trimmed = text.trimmed();
    if (trimmed.isEmpty() || m_activeThreadId.isEmpty())
        return;

    const QString method = replyToId.isEmpty() ? QStringLiteral("direct.send") : QStringLiteral("direct.reply");
    QJsonObject params{
        {QStringLiteral("threadId"), m_activeThreadId},
        {QStringLiteral("text"), trimmed},
    };
    if (!replyToId.isEmpty())
        params.insert(QStringLiteral("replyToId"), replyToId);

    const QString tid = m_activeThreadId;
    callRpc(method, params, [this, tid, trimmed](const QJsonObject &res, const QString &err) {
        if (!err.isEmpty()) {
            setStatus(err);
            return;
        }
        if (tid != m_activeThreadId)
            return;
        QVariantMap msg = res.value(QStringLiteral("message")).toObject().toVariantMap();
        if (msg.isEmpty()) {
            msg = QVariantMap{
                {QStringLiteral("id"), res.value(QStringLiteral("id")).toString()},
                {QStringLiteral("threadId"), tid},
                {QStringLiteral("username"), m_currentUsername},
                {QStringLiteral("isOutgoing"), true},
                {QStringLiteral("timestamp"), QDateTime::currentMSecsSinceEpoch()},
                {QStringLiteral("itemType"), QStringLiteral("text")},
                {QStringLiteral("text"), trimmed},
            };
        }
        m_messages.append(msg);
        emit messagesChanged();
        for (qsizetype i = 0; i < m_threads.size(); ++i) {
            QVariantMap t = m_threads[i].toMap();
            if (t.value(QStringLiteral("id")).toString() == tid) {
                t[QStringLiteral("preview")] = trimmed;
                t[QStringLiteral("unread")] = false;
                m_threads[i] = t;
                emit threadsChanged();
                break;
            }
        }
    });
}

void Backend::reactToMessage(const QString &itemId, const QString &emoji) {
    if (m_activeThreadId.isEmpty())
        return;
    callRpc(QStringLiteral("direct.react"),
            {{QStringLiteral("threadId"), m_activeThreadId},
             {QStringLiteral("itemId"), itemId},
             {QStringLiteral("emoji"), emoji}},
            [this, itemId, emoji](const QJsonObject &, const QString &err) {
                if (!err.isEmpty()) {
                    setStatus(err);
                    return;
                }
                for (qsizetype i = 0; i < m_messages.size(); ++i) {
                    QVariantMap m = m_messages[i].toMap();
                    if (m.value(QStringLiteral("id")).toString() == itemId) {
                        QVariantList reactions = m.value(QStringLiteral("reactions")).toList();
                        reactions.append(QVariantMap{
                            {QStringLiteral("emoji"), emoji},
                            {QStringLiteral("senderId"), QStringLiteral("self")},
                        });
                        m[QStringLiteral("reactions")] = reactions;
                        m_messages[i] = m;
                        emit messagesChanged();
                        break;
                    }
                }
            });
}

void Backend::unsendMessage(const QString &messageId) {
    if (m_activeThreadId.isEmpty())
        return;
    callRpc(QStringLiteral("direct.unsend"),
            {{QStringLiteral("threadId"), m_activeThreadId}, {QStringLiteral("messageId"), messageId}},
            [this, messageId](const QJsonObject &, const QString &err) {
                if (!err.isEmpty()) {
                    setStatus(err);
                    return;
                }
                m_messages.removeIf([&](const QVariant &v) {
                    return v.toMap().value(QStringLiteral("id")).toString() == messageId;
                });
                emit messagesChanged();
            });
}

void Backend::editMessage(const QString &messageId, const QString &newText) {
    const QString trimmed = newText.trimmed();
    if (m_activeThreadId.isEmpty() || trimmed.isEmpty())
        return;
    callRpc(QStringLiteral("direct.edit"),
            {{QStringLiteral("threadId"), m_activeThreadId},
             {QStringLiteral("messageId"), messageId},
             {QStringLiteral("text"), trimmed}},
            [this, messageId, trimmed](const QJsonObject &, const QString &err) {
                if (!err.isEmpty()) {
                    setStatus(err);
                    return;
                }
                for (qsizetype i = 0; i < m_messages.size(); ++i) {
                    QVariantMap m = m_messages[i].toMap();
                    if (m.value(QStringLiteral("id")).toString() == messageId) {
                        m[QStringLiteral("text")] = trimmed;
                        m_messages[i] = m;
                        emit messagesChanged();
                        break;
                    }
                }
            });
}

void Backend::loadProfile(const QString &username) {
    m_profileLoading = true;
    emit profileChanged();
    QJsonObject params;
    if (!username.trimmed().isEmpty())
        params.insert(QStringLiteral("username"), username.trimmed());
    callRpc(QStringLiteral("profile.get"), params, [this](const QJsonObject &res, const QString &err) {
        m_profileLoading = false;
        if (!err.isEmpty()) {
            setStatus(err);
            emit profileChanged();
            return;
        }
        m_profile = res.toVariantMap();
        emit profileChanged();
    });
}

void Backend::toggleFollow() {
    const QString userId = m_profile.value(QStringLiteral("pk")).toString();
    if (userId.isEmpty())
        return;
    const bool follow = !m_profile.value(QStringLiteral("isFollowing")).toBool();
    callRpc(QStringLiteral("profile.follow"),
            {{QStringLiteral("userId"), userId}, {QStringLiteral("follow"), follow}},
            [this](const QJsonObject &res, const QString &err) {
                if (!err.isEmpty()) {
                    setStatus(err);
                    return;
                }
                m_profile[QStringLiteral("isFollowing")] = res.value(QStringLiteral("following")).toBool();
                m_profile[QStringLiteral("isRequested")] = res.value(QStringLiteral("requested")).toBool();
                emit profileChanged();
            });
}

void Backend::searchUsers(const QString &query) {
    const QString trimmed = query.trimmed();
    if (trimmed.isEmpty()) {
        clearSearch();
        return;
    }
    callRpc(QStringLiteral("users.search"), {{QStringLiteral("query"), trimmed}},
            [this](const QJsonObject &res, const QString &err) {
                if (!err.isEmpty())
                    return;
                m_searchResults = arrayToVariantList(res.value(QStringLiteral("users")).toArray());
                emit searchChanged();
            });
}

void Backend::clearSearch() {
    m_searchResults.clear();
    emit searchChanged();
}

void Backend::seedDemoDataForTests() {
    m_mockMode = true;
    m_backendReady = true;
    m_authenticated = true;
    m_currentUsername = QStringLiteral("omarchy_demo");
    m_realtimeStatus = QStringLiteral("connected");
    m_feedPosts = {
        QVariantMap{
            {QStringLiteral("id"), QStringLiteral("p1")},
            {QStringLiteral("username"), QStringLiteral("alice_smith")},
            {QStringLiteral("fullName"), QStringLiteral("Alice Smith")},
            {QStringLiteral("caption"), QStringLiteral("Evening light across the bay.")},
            {QStringLiteral("location"), QStringLiteral("San Francisco, CA")},
            {QStringLiteral("likeCount"), 142},
            {QStringLiteral("commentCount"), 8},
            {QStringLiteral("hasLiked"), false},
            {QStringLiteral("hasSaved"), false},
            {QStringLiteral("mediaType"), 1},
            {QStringLiteral("imageUrl"), QString()},
        },
    };
    m_storyTray = {
        QVariantMap{
            {QStringLiteral("pk"), QStringLiteral("1001")},
            {QStringLiteral("username"), QStringLiteral("alice_smith")},
            {QStringLiteral("hasUnseen"), true},
        },
    };
    m_threads = {
        QVariantMap{
            {QStringLiteral("id"), QStringLiteral("t1")},
            {QStringLiteral("title"), QStringLiteral("Alice Smith")},
            {QStringLiteral("preview"), QStringLiteral("Hey, are you free tonight?")},
            {QStringLiteral("unread"), true},
        },
    };
    m_activeThreadId = QStringLiteral("t1");
    m_activeThreadTitle = QStringLiteral("Alice Smith");
    m_messages = {
        QVariantMap{
            {QStringLiteral("id"), QStringLiteral("m1")},
            {QStringLiteral("username"), QStringLiteral("alice_smith")},
            {QStringLiteral("isOutgoing"), false},
            {QStringLiteral("itemType"), QStringLiteral("text")},
            {QStringLiteral("text"), QStringLiteral("Hey, are you free tonight?")},
        },
    };
    m_profile = QVariantMap{
        {QStringLiteral("pk"), QStringLiteral("self")},
        {QStringLiteral("username"), QStringLiteral("omarchy_demo")},
        {QStringLiteral("fullName"), QStringLiteral("Omarchy User")},
        {QStringLiteral("biography"), QStringLiteral("Native Qt 6 desktop client for Instagram.")},
        {QStringLiteral("mediaCount"), 1},
        {QStringLiteral("followerCount"), 1420},
        {QStringLiteral("followingCount"), 318},
        {QStringLiteral("isOwnProfile"), true},
        {QStringLiteral("posts"), m_feedPosts},
    };
    emit backendReadyChanged();
    emit authChanged();
    emit realtimeStatusChanged();
    emit feedChanged();
    emit storiesChanged();
    emit threadsChanged();
    emit messagesChanged();
    emit profileChanged();
}
