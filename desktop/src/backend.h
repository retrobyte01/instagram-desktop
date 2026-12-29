#pragma once

#include <QHash>
#include <QJsonObject>
#include <QObject>
#include <QProcess>
#include <QVariantList>
#include <QVariantMap>
#include <functional>

class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool mockMode READ mockMode NOTIFY authChanged)
    Q_PROPERTY(bool authenticated READ authenticated NOTIFY authChanged)
    Q_PROPERTY(bool authBusy READ authBusy NOTIFY authChanged)
    Q_PROPERTY(bool needsVerification READ needsVerification NOTIFY authChanged)
    Q_PROPERTY(QString verificationMessage READ verificationMessage NOTIFY authChanged)
    Q_PROPERTY(QString verificationMethod READ verificationMethod NOTIFY authChanged)
    Q_PROPERTY(QString currentUsername READ currentUsername NOTIFY authChanged)
    Q_PROPERTY(QString authError READ authError NOTIFY authChanged)
    Q_PROPERTY(QString statusMessage READ statusMessage NOTIFY statusChanged)
    Q_PROPERTY(QString realtimeStatus READ realtimeStatus NOTIFY realtimeStatusChanged)
    Q_PROPERTY(bool backendReady READ backendReady NOTIFY backendReadyChanged)
    Q_PROPERTY(QString appVersion READ appVersion CONSTANT)

    Q_PROPERTY(QVariantList feedPosts READ feedPosts NOTIFY feedChanged)
    Q_PROPERTY(bool feedLoading READ feedLoading NOTIFY feedChanged)
    Q_PROPERTY(bool feedHasMore READ feedHasMore NOTIFY feedChanged)

    Q_PROPERTY(QVariantList reels READ reels NOTIFY reelsChanged)
    Q_PROPERTY(bool reelsLoading READ reelsLoading NOTIFY reelsChanged)
    Q_PROPERTY(bool reelsHasMore READ reelsHasMore NOTIFY reelsChanged)

    Q_PROPERTY(QVariantList savedPosts READ savedPosts NOTIFY savedChanged)
    Q_PROPERTY(bool savedLoading READ savedLoading NOTIFY savedChanged)

    Q_PROPERTY(QVariantList comments READ comments NOTIFY commentsChanged)
    Q_PROPERTY(bool commentsLoading READ commentsLoading NOTIFY commentsChanged)
    Q_PROPERTY(QString commentsMediaId READ commentsMediaId NOTIFY commentsChanged)

    Q_PROPERTY(QVariantList storyTray READ storyTray NOTIFY storiesChanged)
    Q_PROPERTY(QVariantList activeStories READ activeStories NOTIFY activeStoriesChanged)
    Q_PROPERTY(bool storiesLoading READ storiesLoading NOTIFY activeStoriesChanged)

    Q_PROPERTY(QVariantList threads READ threads NOTIFY threadsChanged)
    Q_PROPERTY(bool threadsLoading READ threadsLoading NOTIFY threadsChanged)
    Q_PROPERTY(int unreadCount READ unreadCount NOTIFY threadsChanged)

    Q_PROPERTY(QVariantList messages READ messages NOTIFY messagesChanged)
    Q_PROPERTY(bool messagesLoading READ messagesLoading NOTIFY messagesChanged)
    Q_PROPERTY(QString activeThreadId READ activeThreadId NOTIFY messagesChanged)
    Q_PROPERTY(QString activeThreadTitle READ activeThreadTitle NOTIFY messagesChanged)
    Q_PROPERTY(QString activeThreadAvatarUrl READ activeThreadAvatarUrl NOTIFY messagesChanged)

    Q_PROPERTY(QVariantMap profile READ profile NOTIFY profileChanged)
    Q_PROPERTY(bool profileLoading READ profileLoading NOTIFY profileChanged)

    Q_PROPERTY(QVariantList searchResults READ searchResults NOTIFY searchChanged)

public:
    explicit Backend(bool startMock = false, bool autoStartProcess = true, QObject *parent = nullptr);
    ~Backend() override;

    bool mockMode() const { return m_mockMode; }
    bool authenticated() const { return m_authenticated; }
    bool authBusy() const { return m_authBusy; }
    bool needsVerification() const { return m_needsVerification; }
    QString verificationMessage() const { return m_verificationMessage; }
    QString verificationMethod() const { return m_verificationMethod; }
    QString currentUsername() const { return m_currentUsername; }
    QString authError() const { return m_authError; }
    QString statusMessage() const { return m_statusMessage; }
    QString realtimeStatus() const { return m_realtimeStatus; }
    bool backendReady() const { return m_backendReady; }
    QString appVersion() const { return QStringLiteral("460.0.0.45.74"); }

    QVariantList feedPosts() const { return m_feedPosts; }
    bool feedLoading() const { return m_feedLoading; }
    bool feedHasMore() const { return m_feedHasMore; }

    QVariantList reels() const { return m_reels; }
    bool reelsLoading() const { return m_reelsLoading; }
    bool reelsHasMore() const { return m_reelsHasMore; }

    QVariantList savedPosts() const { return m_savedPosts; }
    bool savedLoading() const { return m_savedLoading; }

    QVariantList comments() const { return m_comments; }
    bool commentsLoading() const { return m_commentsLoading; }
    QString commentsMediaId() const { return m_commentsMediaId; }

    QVariantList storyTray() const { return m_storyTray; }
    QVariantList activeStories() const { return m_activeStories; }
    bool storiesLoading() const { return m_storiesLoading; }

    QVariantList threads() const { return m_threads; }
    bool threadsLoading() const { return m_threadsLoading; }
    int unreadCount() const;

    QVariantList messages() const { return m_messages; }
    bool messagesLoading() const { return m_messagesLoading; }
    QString activeThreadId() const { return m_activeThreadId; }
    QString activeThreadTitle() const { return m_activeThreadTitle; }
    QString activeThreadAvatarUrl() const { return m_activeThreadAvatarUrl; }
    Q_INVOKABLE QString activeThreadAvatarFor(const QString &userId, const QString &username) const;

    QVariantMap profile() const { return m_profile; }
    bool profileLoading() const { return m_profileLoading; }

    QVariantList searchResults() const { return m_searchResults; }

    Q_INVOKABLE void startMockDemo();
    Q_INVOKABLE void login(const QString &username, const QString &password, bool useSms = false);
    Q_INVOKABLE void submitVerificationCode(const QString &code);
    Q_INVOKABLE void logout();
    Q_INVOKABLE void clearAuthError();

    Q_INVOKABLE void refreshAll();
    Q_INVOKABLE void loadFeed(bool loadMore = false);
    Q_INVOKABLE void loadReels(bool loadMore = false);
    Q_INVOKABLE void loadSaved();
    Q_INVOKABLE void toggleLike(const QString &mediaId);
    Q_INVOKABLE void toggleSave(const QString &mediaId);
    Q_INVOKABLE void loadComments(const QString &mediaId);
    Q_INVOKABLE void addComment(const QString &mediaId, const QString &text);

    Q_INVOKABLE void loadStoryTray();
    Q_INVOKABLE void openUserStories(const QString &userId);
    Q_INVOKABLE void closeStories();

    Q_INVOKABLE void loadThreads(bool loadMore = false);
    Q_INVOKABLE void openThread(const QString &threadId, const QString &title, const QString &avatarUrl = {});
    Q_INVOKABLE void sendMessage(const QString &text, const QString &replyToId = {});
    Q_INVOKABLE void reactToMessage(const QString &itemId, const QString &emoji);
    Q_INVOKABLE void unsendMessage(const QString &messageId);
    Q_INVOKABLE void editMessage(const QString &messageId, const QString &newText);

    Q_INVOKABLE void loadProfile(const QString &username = {});
    Q_INVOKABLE void toggleFollow();
    Q_INVOKABLE void searchUsers(const QString &query);
    Q_INVOKABLE void clearSearch();
    Q_INVOKABLE void dismissStatus();

    // Used by unit tests to inject deterministic data without spawning Node.
    void seedDemoDataForTests();
    void ingestMessageEventForTests(const QJsonObject &params);
    void ingestSendResultForTests(const QString &threadId, const QString &text, const QJsonObject &res);

signals:
    void authChanged();
    void statusChanged();
    void realtimeStatusChanged();
    void backendReadyChanged();
    void feedChanged();
    void reelsChanged();
    void savedChanged();
    void commentsChanged();
    void storiesChanged();
    void activeStoriesChanged();
    void threadsChanged();
    void messagesChanged();
    void profileChanged();
    void searchChanged();

private:
    using Callback = std::function<void(const QJsonObject &, const QString &)>;

    void startRpcProcess(bool mock);
    void stopRpcProcess();
    void callRpc(const QString &method, const QJsonObject &params, Callback callback);
    void handleStdout();
    void handleEvent(const QString &event, const QJsonObject &params);
    bool appendMessageIfUnique(const QVariantMap &msg);
    void handleSendResult(const QString &threadId, const QString &trimmedText, const QJsonObject &res);
    void setStatus(const QString &message);
    QString findRpcScript() const;

    QProcess *m_process = nullptr;
    QByteArray m_readBuffer;
    int m_nextRequestId = 1;
    QHash<int, Callback> m_pending;

    bool m_mockMode = false;
    bool m_backendReady = false;
    bool m_authenticated = false;
    bool m_authBusy = false;
    bool m_needsVerification = false;
    QString m_verificationMessage;
    QString m_verificationMethod;
    QString m_currentUsername;
    QString m_authError;
    QString m_statusMessage;
    QString m_realtimeStatus = QStringLiteral("disconnected");

    QVariantList m_feedPosts;
    bool m_feedLoading = false;
    bool m_feedHasMore = false;

    QVariantList m_reels;
    bool m_reelsLoading = false;
    bool m_reelsHasMore = false;

    QVariantList m_savedPosts;
    bool m_savedLoading = false;

    QVariantList m_comments;
    bool m_commentsLoading = false;
    QString m_commentsMediaId;

    QVariantList m_storyTray;
    QVariantList m_activeStories;
    bool m_storiesLoading = false;

    QVariantList m_threads;
    bool m_threadsLoading = false;

    QVariantList m_messages;
    bool m_messagesLoading = false;
    QString m_activeThreadId;
    QString m_activeThreadTitle;
    QString m_activeThreadAvatarUrl;
    QVariantList m_activeThreadUsers;

    QVariantMap m_profile;
    bool m_profileLoading = false;

    QVariantList m_searchResults;
};
