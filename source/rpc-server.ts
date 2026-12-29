import readline from 'node:readline';
import process from 'node:process';
import {InstagramClient} from './client.js';
import {ConfigManager} from './config.js';
import type {
	CommentItem,
	FeedPost,
	Message,
	ProfileWithPosts,
	Story,
	Thread,
} from './types/instagram.js';
import {
	mockMessages,
	mockPosts,
	mockStories,
	mockThreads,
	mockUsers,
} from './mocks/mock-data.js';

type JsonRpcRequest = {
	id?: number | string;
	method: string;
	params?: Record<string, unknown>;
};

const isMock = process.argv.includes('--mock');

function str(value: unknown, fallback = ''): string {
	return typeof value === 'string'
		? value
		: typeof value === 'number'
			? String(value)
			: fallback;
}

function writeLine(payload: Record<string, unknown>): void {
	process.stdout.write(`${JSON.stringify(payload)}\n`);
}

function sendEvent(event: string, data: unknown): void {
	writeLine({jsonrpc: '2.0', method: `event.${event}`, params: data});
}

function bestImageUrl(imageVersions?: {
	candidates: Array<{url: string; width: number; height: number}>;
}): string {
	const candidates = imageVersions?.candidates ?? [];
	if (candidates.length === 0) return '';
	return [...candidates].sort(
		(a, b) => b.width * b.height - a.width * a.height,
	)[0]!.url;
}

function bestVideoUrl(
	videoVersions?: Array<{url: string; width: number; height: number}>,
): string {
	const candidates = videoVersions ?? [];
	if (candidates.length === 0) return '';
	return [...candidates].sort(
		(a, b) => b.width * b.height - a.width * a.height,
	)[0]!.url;
}

function serializePost(p: FeedPost) {
	return {
		id: String(p.id),
		code: p.code ?? '',
		userId: String(p.user?.pk ?? ''),
		username: p.user?.username ?? 'unknown',
		fullName: p.user?.full_name ?? '',
		profilePicUrl: p.user?.profilePicUrl ?? '',
		caption: p.caption?.text ?? '',
		likeCount: p.like_count ?? 0,
		commentCount: p.comment_count ?? 0,
		hasLiked: Boolean(p.has_liked),
		hasSaved: Boolean(p.has_viewer_saved),
		mediaType: p.media_type ?? 1,
		takenAt: p.taken_at > 1e12 ? Math.floor(p.taken_at / 1000) : p.taken_at,
		imageUrl: bestImageUrl(p.image_versions2),
		videoUrl: bestVideoUrl(p.video_versions),
		location: p.location ?? '',
		playCount: p.play_count ?? 0,
		audioTitle: p.audio_title ?? '',
		carouselCount: p.carousel_media?.length ?? 0,
		carousel: (p.carousel_media ?? []).map(item => ({
			id: String(item.id),
			mediaType: item.media_type ?? 1,
			imageUrl: bestImageUrl(item.image_versions2),
			videoUrl: bestVideoUrl(item.video_versions),
		})),
	};
}

function serializeStory(s: Story) {
	return {
		id: String(s.id),
		userId: String(s.user?.pk ?? ''),
		username: s.user?.username ?? 'unknown',
		fullName: s.user?.full_name ?? '',
		profilePicUrl: s.user?.profilePicUrl ?? '',
		mediaType: s.media_type ?? 1,
		takenAt: s.taken_at > 1e12 ? Math.floor(s.taken_at / 1000) : s.taken_at,
		imageUrl: bestImageUrl(s.image_versions2),
		videoUrl: bestVideoUrl(s.video_versions),
	};
}

function serializeMessage(m: Message) {
	const base = {
		id: m.id,
		threadId: m.threadId,
		userId: m.userId,
		username: m.username,
		isOutgoing: m.isOutgoing,
		timestamp:
			m.timestamp instanceof Date ? m.timestamp.getTime() : Number(m.timestamp),
		itemType: m.itemType,
		reactions: m.reactions ?? [],
		repliedTo: m.repliedTo ?? null,
	};
	switch (m.itemType) {
		case 'text':
		case 'placeholder': {
			return {...base, text: m.text};
		}

		case 'link': {
			return {...base, text: m.link.text, url: m.link.url};
		}

		case 'media': {
			return {
				...base,
				mediaType: m.media.media_type,
				imageUrl: bestImageUrl(m.media.image_versions2),
				videoUrl: bestVideoUrl(m.media.video_versions),
			};
		}

		case 'media_share': {
			return {
				...base,
				text: m.mediaSharePost.caption?.text ?? '',
				sharedPost: serializePost(m.mediaSharePost),
			};
		}
	}
}

function serializeThread(t: Thread) {
	const last = t.lastMessage;
	let preview = '';
	if (last) {
		switch (last.itemType) {
			case 'text':
			case 'placeholder': {
				preview = last.text;
				break;
			}

			case 'link': {
				preview = last.link.text || last.link.url;
				break;
			}

			case 'media': {
				preview = last.media.media_type === 2 ? 'Video' : 'Photo';
				break;
			}

			case 'media_share': {
				preview = `Shared @${last.mediaSharePost.user.username}'s post`;
				break;
			}
		}
	}

	return {
		id: t.id,
		title: t.title,
		unread: t.unread,
		muted: t.muted,
		lastActivity:
			t.lastActivity instanceof Date
				? t.lastActivity.getTime()
				: Number(t.lastActivity),
		preview,
		avatarUrl: t.users.find(u => u.profilePicUrl)?.profilePicUrl ?? '',
		users: t.users.map(u => ({
			pk: u.pk,
			username: u.username,
			fullName: u.fullName,
			profilePicUrl: u.profilePicUrl ?? '',
			isVerified: u.isVerified,
		})),
	};
}

class MockBackend {
	private loggedIn = true;
	private username = 'omarchy_demo';
	private readonly likedPosts = new Set<string>();
	private readonly savedPosts = new Set<string>();
	private readonly followedUsers = new Set<string>(['user2', 'user3']);
	private readonly comments = new Map<string, CommentItem[]>();
	private readonly threads: Thread[] = mockThreads.map(t => ({...t}));
	private readonly messages = new Map<string, Message[]>();
	private readonly posts: FeedPost[] = mockPosts.slice(0, 12).map((p, idx) => ({
		...p,
		code: `DEMO${1000 + idx}`,
		has_liked: idx % 3 === 0,
		has_viewer_saved: idx % 4 === 0,
		location: [
			'Tokyo, Japan',
			'San Francisco, CA',
			'Zurich, Switzerland',
			'Seoul, Korea',
		][idx % 4],
	}));

	private readonly reels: FeedPost[] = [
		{
			id: 'reel_1',
			code: 'REEL1001',
			media_type: 2,
			taken_at: Math.floor(Date.now() / 1000) - 3600,
			original_width: 1080,
			original_height: 1920,
			user: {
				pk: 1001,
				username: 'alice_smith',
				full_name: 'Alice Smith',
				profilePicUrl: mockUsers[0]?.profilePicUrl,
			},
			caption: {text: 'Golden hour walk through Kyoto alleyways.'},
			like_count: 18_400,
			comment_count: 412,
			has_liked: false,
			has_viewer_saved: false,
			location: 'Kyoto, Japan',
			play_count: 248_000,
			audio_title: 'Warm Dusk · Original audio',
			video_versions: [
				{
					url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
					width: 720,
					height: 1280,
				},
			],
		},
		{
			id: 'reel_2',
			code: 'REEL1002',
			media_type: 2,
			taken_at: Math.floor(Date.now() / 1000) - 7200,
			original_width: 1080,
			original_height: 1920,
			user: {
				pk: 1002,
				username: 'bob_johnson',
				full_name: 'Bob Johnson',
				profilePicUrl: mockUsers[1]?.profilePicUrl,
			},
			caption: {text: 'Espresso pour-over ritual on a rainy Sunday morning.'},
			like_count: 9240,
			comment_count: 189,
			has_liked: true,
			has_viewer_saved: false,
			location: 'Melbourne, AU',
			play_count: 112_500,
			audio_title: 'Coffeehouse Tape · lo-fi mix',
			video_versions: [
				{
					url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
					width: 720,
					height: 1280,
				},
			],
		},
		{
			id: 'reel_3',
			code: 'REEL1003',
			media_type: 2,
			taken_at: Math.floor(Date.now() / 1000) - 10_800,
			original_width: 1080,
			original_height: 1920,
			user: {
				pk: 1003,
				username: 'charlie_brown',
				full_name: 'Charlie Brown',
				profilePicUrl: mockUsers[2]?.profilePicUrl,
			},
			caption: {text: 'Pacific coast highway right before blue hour.'},
			like_count: 31_200,
			comment_count: 740,
			has_liked: false,
			has_viewer_saved: true,
			location: 'Big Sur, CA',
			play_count: 495_000,
			audio_title: 'Coastal Drift · Original audio',
			video_versions: [
				{
					url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoy.mp4',
					width: 720,
					height: 1280,
				},
			],
		},
		{
			id: 'reel_4',
			code: 'REEL1004',
			media_type: 2,
			taken_at: Math.floor(Date.now() / 1000) - 14_400,
			original_width: 1080,
			original_height: 1920,
			user: {
				pk: 1004,
				username: 'diana_prince',
				full_name: 'Diana Prince',
				profilePicUrl: mockUsers[3]?.profilePicUrl,
			},
			caption: {text: 'Minimalist desk setup running Omarchy on Linux.'},
			like_count: 6780,
			comment_count: 156,
			has_liked: false,
			has_viewer_saved: false,
			location: 'Copenhagen, DK',
			play_count: 84_200,
			audio_title: 'Analog Pulse · Original audio',
		},
	];

	constructor() {
		for (const p of [...this.posts, ...this.reels]) {
			if (p.has_liked) this.likedPosts.add(String(p.id));
			if (p.has_viewer_saved) this.savedPosts.add(String(p.id));
			this.comments.set(String(p.id), [
				{
					id: `c_${p.id}_1`,
					userId: 'user2',
					username: 'bob_johnson',
					text: 'Clean composition and lighting!',
					createdAt: Math.floor(Date.now() / 1000) - 3600,
					likeCount: 12,
				},
				{
					id: `c_${p.id}_2`,
					userId: 'user3',
					username: 'charlie_brown',
					text: 'Love the vibe of this shot.',
					createdAt: Math.floor(Date.now() / 1000) - 1800,
					likeCount: 4,
				},
			]);
		}

		for (const t of this.threads) {
			this.messages.set(
				t.id,
				mockMessages.filter(
					m =>
						m.threadId === t.id ||
						(t.id === 'thread2' && m.id === 'msg6') ||
						(t.id === 'thread3' && m.id === 'msg7'),
				),
			);
		}

		if (
			(this.messages.get('thread2') ?? []).length === 0 &&
			mockThreads[1]?.lastMessage
		) {
			this.messages.set('thread2', [mockThreads[1].lastMessage]);
		}

		if (
			(this.messages.get('thread3') ?? []).length === 0 &&
			mockThreads[2]?.lastMessage
		) {
			this.messages.set('thread3', [mockThreads[2].lastMessage]);
		}
	}

	async handle(
		method: string,
		params: Record<string, unknown>,
	): Promise<unknown> {
		switch (method) {
			case 'auth.trySession': {
				return {
					success: this.loggedIn,
					username: this.username,
					mock: true,
				};
			}

			case 'auth.login': {
				const u =
					str(params['username'], 'omarchy_demo').trim() || 'omarchy_demo';
				this.username = u;
				this.loggedIn = true;
				return {success: true, username: u, mock: true};
			}

			case 'auth.submitCode': {
				this.loggedIn = true;
				return {success: true, username: this.username, mock: true};
			}

			case 'auth.logout': {
				this.loggedIn = false;
				return {ok: true};
			}

			case 'feed.list': {
				return {
					posts: this.posts.map(p =>
						serializePost({
							...p,
							has_liked: this.likedPosts.has(String(p.id)),
							has_viewer_saved: this.savedPosts.has(String(p.id)),
						}),
					),
					hasMore: false,
				};
			}

			case 'reels.list': {
				return {
					reels: this.reels.map(r =>
						serializePost({
							...r,
							has_liked: this.likedPosts.has(String(r.id)),
							has_viewer_saved: this.savedPosts.has(String(r.id)),
						}),
					),
					hasMore: false,
				};
			}

			case 'saved.list': {
				return {
					posts: [...this.posts, ...this.reels]
						.filter(p => this.savedPosts.has(String(p.id)))
						.map(p =>
							serializePost({
								...p,
								has_liked: this.likedPosts.has(String(p.id)),
								has_viewer_saved: true,
							}),
						),
				};
			}

			case 'feed.like': {
				const id = str(params['mediaId']);
				const liked = Boolean(params['liked']);
				const post = [...this.posts, ...this.reels].find(
					p => String(p.id) === id,
				);
				if (liked && !this.likedPosts.has(id)) {
					this.likedPosts.add(id);
					if (post) post.like_count++;
				} else if (!liked && this.likedPosts.has(id)) {
					this.likedPosts.delete(id);
					if (post) post.like_count = Math.max(0, post.like_count - 1);
				}

				return {
					mediaId: id,
					liked: this.likedPosts.has(id),
					likeCount: post?.like_count ?? 0,
				};
			}

			case 'feed.save': {
				const id = str(params['mediaId']);
				const saved = Boolean(params['saved']);
				if (saved) this.savedPosts.add(id);
				else this.savedPosts.delete(id);
				return {mediaId: id, saved: this.savedPosts.has(id)};
			}

			case 'feed.comments': {
				const id = str(params['mediaId']);
				return {comments: this.comments.get(id) ?? []};
			}

			case 'feed.addComment': {
				const id = str(params['mediaId']);
				const text = str(params['text']).trim();
				const item: CommentItem = {
					id: `c_${Date.now()}`,
					userId: 'self',
					username: this.username,
					text,
					createdAt: Math.floor(Date.now() / 1000),
					likeCount: 0,
				};
				const list = this.comments.get(id) ?? [];
				list.push(item);
				this.comments.set(id, list);
				const post = [...this.posts, ...this.reels].find(
					p => String(p.id) === id,
				);
				if (post) post.comment_count++;
				return {
					comment: item,
					commentCount: post?.comment_count ?? list.length,
				};
			}

			case 'stories.tray': {
				const users = mockUsers.slice(0, 10).map((u, idx) => ({
					pk: String(1001 + idx),
					username: u.username,
					fullName: u.fullName,
					profilePicUrl: u.profilePicUrl ?? '',
					hasUnseen: idx < 6,
				}));
				return {tray: users};
			}

			case 'stories.user': {
				const userId = str(params['userId']);
				const matching = mockStories.filter(s => String(s.user.pk) === userId);
				const fallback =
					matching.length > 0 ? matching : mockStories.slice(0, 2);
				return {stories: fallback.map(s => serializeStory(s))};
			}

			case 'stories.markSeen': {
				return {ok: true};
			}

			case 'direct.threads': {
				return {
					threads: this.threads.map(t => serializeThread(t)),
					hasMore: false,
					realtimeStatus: 'connected',
				};
			}

			case 'direct.messages': {
				const threadId = str(params['threadId']);
				const list = this.messages.get(threadId) ?? [];
				return {
					messages: list.map(m => serializeMessage(m)),
					cursor: '',
				};
			}

			case 'direct.send': {
				const threadId = str(params['threadId']);
				const text = str(params['text']).trim();
				const msg: Message = {
					id: `msg_${Date.now()}`,
					threadId,
					userId: 'self',
					username: this.username,
					isOutgoing: true,
					timestamp: new Date(),
					itemType: 'text',
					text,
				};
				const list = this.messages.get(threadId) ?? [];
				list.push(msg);
				this.messages.set(threadId, list);
				const t = this.threads.find(x => x.id === threadId);
				if (t) {
					t.lastMessage = msg;
					t.lastActivity = msg.timestamp;
					t.unread = false;
				}

				return {id: msg.id, message: serializeMessage(msg)};
			}

			case 'direct.react': {
				const threadId = str(params['threadId']);
				const itemId = str(params['itemId']);
				const emoji = str(params['emoji'], '❤️');
				const list = this.messages.get(threadId) ?? [];
				const msg = list.find(m => m.id === itemId);
				if (msg) {
					msg.reactions = [...(msg.reactions ?? []), {emoji, senderId: 'self'}];
				}

				return {ok: true};
			}

			case 'direct.unsend': {
				const threadId = str(params['threadId']);
				const messageId = str(params['messageId']);
				const list = this.messages.get(threadId) ?? [];
				this.messages.set(
					threadId,
					list.filter(m => m.id !== messageId),
				);
				return {ok: true};
			}

			case 'direct.edit': {
				const threadId = str(params['threadId']);
				const messageId = str(params['messageId']);
				const text = str(params['text']);
				const list = this.messages.get(threadId) ?? [];
				const msg = list.find(m => m.id === messageId);
				if (msg?.itemType === 'text') msg.text = text;
				return {ok: true};
			}

			case 'direct.markSeen': {
				const threadId = str(params['threadId']);
				const t = this.threads.find(x => x.id === threadId);
				if (t) t.unread = false;
				return {ok: true};
			}

			case 'profile.get': {
				const requested = str(params['username']).trim();
				const isOwn = !requested || requested === this.username;
				const user = isOwn
					? mockUsers[0]!
					: (mockUsers.find(u => u.username === requested) ?? mockUsers[1]!);
				const profile: ProfileWithPosts = {
					pk: user.pk,
					username: isOwn ? this.username : user.username,
					fullName: isOwn ? 'Omarchy User' : user.fullName,
					profilePicUrl: user.profilePicUrl,
					isVerified: user.isVerified,
					isPrivate: false,
					biography: isOwn
						? 'Building fast, calm Linux apps on Omarchy.\nNative Qt 6 desktop client.'
						: 'Photography, architecture, and quiet coffee shops.',
					followerCount: isOwn ? 1420 : 8420,
					followingCount: isOwn ? 318 : 245,
					mediaCount: this.posts.length,
					externalUrl: 'https://github.com/retrobyte01/instagram-desktop',
					isFollowing: this.followedUsers.has(user.pk),
					isRequested: false,
					isOwnProfile: isOwn,
					posts: this.posts.slice(0, 9),
				};
				return {
					...profile,
					posts: profile.posts.map(p => serializePost(p)),
				};
			}

			case 'profile.follow': {
				const userId = str(params['userId']);
				const follow = Boolean(params['follow']);
				if (follow) this.followedUsers.add(userId);
				else this.followedUsers.delete(userId);
				return {following: follow, requested: false};
			}

			case 'users.search': {
				const q = str(params['query']).toLowerCase();
				return {
					users: mockUsers
						.filter(
							u =>
								u.username.toLowerCase().includes(q) ||
								u.fullName.toLowerCase().includes(q),
						)
						.slice(0, 12)
						.map(u => ({
							pk: u.pk,
							username: u.username,
							fullName: u.fullName,
							profilePicUrl: u.profilePicUrl ?? '',
							isVerified: u.isVerified,
						})),
				};
			}

			default: {
				throw new Error(`Unknown method: ${method}`);
			}
		}
	}
}

class LiveBackend {
	private client: InstagramClient | undefined;
	private readonly storyCache = new Map<string, Story[]>();
	private readonly messageCache = new Map<string, Message[]>();

	async handle(
		method: string,
		params: Record<string, unknown>,
	): Promise<unknown> {
		switch (method) {
			case 'auth.trySession': {
				const config = ConfigManager.getInstance();
				await config.initialize();
				const username = config.get('login.currentUsername');
				if (!username) return {success: false, error: 'No saved session'};
				const client = new InstagramClient(username);
				this.attachEvents(client);
				const res = await client.loginBySession({initializeRealtime: true});
				if (res.success) this.client = client;
				return res;
			}

			case 'auth.login': {
				const username = str(params['username']).trim();
				const password = str(params['password']);
				const otpMethod = params['otpMethod'] === 'sms' ? 'sms' : undefined;
				if (!username || !password) {
					return {success: false, error: 'Username and password are required'};
				}

				const client = new InstagramClient(username);
				this.attachEvents(client);
				this.client = client;
				return client.login(username, password, {
					initializeRealtime: true,
					otpMethod,
				});
			}

			case 'auth.submitCode': {
				const code = str(params['code']).trim();
				const client = this.requireClient();
				return client.submitLoginCode(code);
			}

			case 'auth.logout': {
				if (this.client) {
					await this.client.logout();
					await this.client.shutdown();
					this.client = undefined;
				}

				return {ok: true};
			}

			case 'feed.list': {
				const client = this.requireClient();
				const res = await client.getTimelineFeed(Boolean(params['loadMore']));
				return {
					posts: res.posts.map(p => serializePost(p)),
					hasMore: res.hasMore,
				};
			}

			case 'reels.list': {
				const client = this.requireClient();
				const res = await client.getReelsFeed(Boolean(params['loadMore']));
				return {
					reels: res.reels.map(r => serializePost(r)),
					hasMore: res.hasMore,
				};
			}

			case 'saved.list': {
				const client = this.requireClient();
				const posts = await client.getSavedPosts();
				return {posts: posts.map(p => serializePost(p))};
			}

			case 'feed.like': {
				const client = this.requireClient();
				const id = str(params['mediaId']);
				const liked = Boolean(params['liked']);
				await (liked ? client.likePost(id) : client.unlikePost(id));
				return {mediaId: id, liked};
			}

			case 'feed.save': {
				const client = this.requireClient();
				const id = str(params['mediaId']);
				const saved = Boolean(params['saved']);
				await (saved ? client.savePost(id) : client.unsavePost(id));
				return {mediaId: id, saved};
			}

			case 'feed.comments': {
				const client = this.requireClient();
				const comments = await client.getPostComments(str(params['mediaId']));
				return {comments};
			}

			case 'feed.addComment': {
				const client = this.requireClient();
				const comment = await client.postComment(
					str(params['mediaId']),
					str(params['text']),
				);
				return {comment};
			}

			case 'stories.tray': {
				const client = this.requireClient();
				const tray = await client.getReelsTray();
				return {
					tray: tray.map(item => ({
						pk: item.pk,
						username: item.label,
						fullName: item.fullName ?? '',
						profilePicUrl: item.profilePicUrl ?? '',
						hasUnseen: true,
					})),
				};
			}

			case 'stories.user': {
				const client = this.requireClient();
				const userId = str(params['userId']);
				const stories = await client.getStoriesForUser(userId);
				this.storyCache.set(userId, stories);
				return {stories: stories.map(s => serializeStory(s))};
			}

			case 'stories.markSeen': {
				const client = this.requireClient();
				const userId = str(params['userId']);
				const stories = this.storyCache.get(userId) ?? [];
				if (stories.length > 0) await client.markStoriesAsSeen(stories);
				return {ok: true};
			}

			case 'direct.threads': {
				const client = this.requireClient();
				const res = await client.getThreads(Boolean(params['loadMore']));
				return {
					threads: res.threads.map(t => serializeThread(t)),
					hasMore: res.hasMore,
					realtimeStatus: client.getRealtimeStatus(),
				};
			}

			case 'direct.messages': {
				const client = this.requireClient();
				const threadId = str(params['threadId']);
				const cursor =
					typeof params['cursor'] === 'string' ? params['cursor'] : undefined;
				const res = await client.getMessages(threadId, cursor);
				this.messageCache.set(threadId, res.messages);
				return {
					messages: res.messages.map(m => serializeMessage(m)),
					cursor: res.cursor ?? '',
				};
			}

			case 'direct.send': {
				const client = this.requireClient();
				const id = await client.sendMessage(
					str(params['threadId']),
					str(params['text']),
				);
				return {id: id ? String(id) : ''};
			}

			case 'direct.reply': {
				const client = this.requireClient();
				const threadId = str(params['threadId']);
				const replyToId = str(params['replyToId']);
				const original = (this.messageCache.get(threadId) ?? []).find(
					m => m.id === replyToId,
				);
				if (!original) throw new Error('Original message not found');
				const id = await client.sendReply(
					threadId,
					str(params['text']),
					original,
				);
				return {id: id ? String(id) : ''};
			}

			case 'direct.react': {
				const client = this.requireClient();
				await client.sendReaction(
					str(params['threadId']),
					str(params['itemId']),
					str(params['emoji'], '❤️'),
				);
				return {ok: true};
			}

			case 'direct.unsend': {
				const client = this.requireClient();
				await client.unsendMessage(
					str(params['threadId']),
					str(params['messageId']),
				);
				return {ok: true};
			}

			case 'direct.edit': {
				const client = this.requireClient();
				await client.editMessage(
					str(params['threadId']),
					str(params['messageId']),
					str(params['text']),
				);
				return {ok: true};
			}

			case 'direct.markSeen': {
				const client = this.requireClient();
				await client.markThreadAsSeen(
					str(params['threadId']),
					str(params['itemId']),
				);
				return {ok: true};
			}

			case 'profile.get': {
				const client = this.requireClient();
				const profile = await client.getProfileWithPosts(
					typeof params['username'] === 'string'
						? params['username']
						: undefined,
				);
				return {
					...profile,
					posts: profile.posts.map(p => serializePost(p)),
				};
			}

			case 'profile.follow': {
				const client = this.requireClient();
				return client.setFollowState(
					str(params['userId']),
					Boolean(params['follow']),
				);
			}

			case 'users.search': {
				const client = this.requireClient();
				const results = await client.searchThreadByUsername(
					str(params['query']),
				);
				return {
					users: results.flatMap(r =>
						r.thread.users.map(u => ({
							pk: u.pk,
							username: u.username,
							fullName: u.fullName,
							profilePicUrl: u.profilePicUrl ?? '',
							isVerified: u.isVerified,
						})),
					),
				};
			}

			default: {
				throw new Error(`Unknown method: ${method}`);
			}
		}
	}

	private attachEvents(client: InstagramClient): void {
		client.on('realtimeStatus', status => {
			sendEvent('realtimeStatus', {status});
		});
		client.on('message', (msg: Message) => {
			sendEvent('message', serializeMessage(msg));
		});
		client.on('reaction', data => {
			sendEvent('reaction', data);
		});
		client.on('threadSeen', data => {
			sendEvent('seen', data);
		});
		client.on('typing', data => {
			sendEvent('typing', data);
		});
		client.on('error', err => {
			sendEvent('error', {
				message: err instanceof Error ? err.message : String(err),
			});
		});
	}

	private requireClient(): InstagramClient {
		if (!this.client) {
			throw new Error('Not signed in');
		}

		return this.client;
	}
}

const backend = isMock ? new MockBackend() : new LiveBackend();
const rl = readline.createInterface({
	input: process.stdin,
	crlfDelay: Infinity,
});

writeLine({
	jsonrpc: '2.0',
	method: 'event.ready',
	params: {mock: isMock, appVersion: '460.0.0.45.74'},
});

rl.on('line', line => {
	const trimmed = line.trim();
	if (!trimmed) return;
	let req: JsonRpcRequest;
	try {
		req = JSON.parse(trimmed) as JsonRpcRequest;
	} catch {
		writeLine({
			jsonrpc: '2.0',
			id: null,
			error: {message: 'Invalid JSON request'},
		});
		return;
	}

	void (async () => {
		try {
			const result = await backend.handle(req.method, req.params ?? {});
			if (req.id !== undefined) {
				writeLine({jsonrpc: '2.0', id: req.id, result});
			}
		} catch (error) {
			if (req.id !== undefined) {
				writeLine({
					jsonrpc: '2.0',
					id: req.id,
					error: {
						message: error instanceof Error ? error.message : String(error),
					},
				});
			}
		}
	})();
});

rl.on('close', () => {
	rl.close();
});
