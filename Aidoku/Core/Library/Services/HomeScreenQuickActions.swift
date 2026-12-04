//
//  HomeScreenQuickActions.swift
//  Aidoku
//

import AidokuRunner
import UIKit

/// Home screen quick actions: global search, then the most recently read library manga.
@MainActor
enum HomeScreenQuickActions {
    private static let searchType = "app.aidoku.search"
    private static let recentlyReadType = "app.aidoku.recentlyRead"
    private static let urlKey = "url"
    private nonisolated static let limit = 2

    private static var updateTask: Task<Void, Never>?
    private static var backgroundTask = UIBackgroundTaskIdentifier.invalid

    private struct Entry: Sendable {
        let mangaId: MangaIdentifier
        let mangaTitle: String
        /// The last read chapter, from reading history.
        let chapterKey: String?
        let page: Int?
        var chapterTitle: String?
    }

    /// Rebuilds the quick actions, taking manga from the library's last read dates.
    static func update() {
        updateTask?.cancel()
        // the app is usually going to the background, so ask for time to fetch any chapter titles from sources
        if backgroundTask == .invalid {
            backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "HomeScreenQuickActions") {
                MainActor.assumeIsolated {
                    updateTask?.cancel()
                    endBackgroundTask()
                }
            }
        }
        updateTask = Task {
            let items = await makeItems()
            // a cancelled update was replaced or expired, and whatever replaced it ends the background task
            guard !Task.isCancelled else { return }
            UIApplication.shared.shortcutItems = items
            endBackgroundTask()
        }
    }

    private static func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    /// Performs a quick action, returning whether it was one of these.
    @discardableResult
    static func perform(_ item: UIApplicationShortcutItem, in window: UIWindow?) -> Bool {
        switch item.type {
            case searchType:
                guard let tabBarController = window?.rootViewController as? TabBarController else { return false }
                tabBarController.activateSearch()
                return true
            case recentlyReadType:
                guard let url = (item.userInfo?[urlKey] as? String).flatMap(URL.init(string:)) else { return false }
                UIApplication.shared.appDelegate?.handleUrl(url: url)
                return true
            default:
                return false
        }
    }

    private static func makeItems() async -> [UIApplicationShortcutItem] {
        var items = [UIApplicationShortcutItem(
            type: searchType,
            localizedTitle: NSLocalizedString("SEARCH"),
            localizedSubtitle: nil,
            icon: UIApplicationShortcutIcon(systemImageName: "magnifyingglass")
        )]
        for var entry in await recentEntries() {
            if entry.chapterTitle == nil, let chapterKey = entry.chapterKey {
                entry.chapterTitle = await sourceChapterTitle(mangaId: entry.mangaId, chapterKey: chapterKey)
            }
            guard let url = deepLink(for: entry) else { continue }
            items.append(UIApplicationShortcutItem(
                type: recentlyReadType,
                localizedTitle: entry.mangaTitle,
                localizedSubtitle: entry.chapterTitle,
                // full-color cover icons need an Apple-only SpringBoard entitlement, so use a symbol
                icon: UIApplicationShortcutIcon(systemImageName: "book"),
                userInfo: [urlKey: url.absoluteString as NSString]
            ))
        }
        return items
    }

    /// The library manga with the latest read dates, most recent first, with their last read chapter.
    private nonisolated static func recentEntries() async -> [Entry] {
        await CoreDataManager.shared.container.performBackgroundTask { context in
            let request = LibraryMangaObject.fetchRequest()
            request.predicate = NSPredicate(format: "lastRead != nil AND manga != nil")
            request.sortDescriptors = [NSSortDescriptor(key: "lastRead", ascending: false)]
            request.fetchLimit = limit
            let libraryManga = (try? context.fetch(request)) ?? []

            return libraryManga.compactMap { object -> Entry? in
                guard let manga = object.manga else { return nil }
                let mangaId = manga.identifier

                let historyRequest = HistoryObject.fetchRequest()
                historyRequest.predicate = NSPredicate(
                    format: "mangaId == %@ AND sourceId == %@",
                    mangaId.mangaKey, mangaId.sourceKey
                )
                historyRequest.sortDescriptors = [NSSortDescriptor(key: "dateRead", ascending: false)]
                historyRequest.fetchLimit = 1
                let history = (try? context.fetch(historyRequest))?.first

                return Entry(
                    mangaId: mangaId,
                    mangaTitle: manga.title,
                    chapterKey: history?.chapterId,
                    page: history.flatMap { !$0.completed && $0.progress > 0 ? Int($0.progress) : nil },
                    chapterTitle: history?.chapter?.toNewChapter().formattedTitle()
                )
            }
        }
    }

    /// Loads a chapter's title from the source when the chapter isn't stored locally.
    private static func sourceChapterTitle(mangaId: MangaIdentifier, chapterKey: String) async -> String? {
        guard
            let source = await SourceManager.shared.source(for: mangaId.sourceKey),
            let manga = try? await source.getMangaUpdate(
                manga: AidokuRunner.Manga(sourceKey: source.id, key: mangaId.mangaKey, title: ""),
                needsDetails: false,
                needsChapters: true
            )
        else { return nil }
        return manga.chapters?.first { $0.key == chapterKey }?.formattedTitle()
    }

    /// `aidoku://sourceId/mangaKey/chapterKey?action=read&page=N`, handled by `AppDelegate.handleUrl`.
    /// Without reading history, it opens the manga and its next chapter to read.
    private static func deepLink(for entry: Entry) -> URL? {
        // keys may contain "/", which must stay encoded to remain a single path component
        var keyAllowed = CharacterSet.urlPathAllowed
        keyAllowed.remove("/")
        guard let mangaKey = entry.mangaId.mangaKey.addingPercentEncoding(withAllowedCharacters: keyAllowed) else {
            return nil
        }
        var components = URLComponents()
        components.scheme = "aidoku"
        components.host = entry.mangaId.sourceKey
        if
            let chapterKey = entry.chapterKey,
            let encodedChapterKey = chapterKey.addingPercentEncoding(withAllowedCharacters: keyAllowed)
        {
            components.percentEncodedPath = "/\(mangaKey)/\(encodedChapterKey)"
            components.queryItems = [URLQueryItem(name: "action", value: MangaView.OpenAction.read.rawValue)]
            if let page = entry.page {
                components.queryItems?.append(URLQueryItem(name: "page", value: String(page)))
            }
        } else {
            components.percentEncodedPath = "/\(mangaKey)"
            components.queryItems = [URLQueryItem(name: "action", value: MangaView.OpenAction.readNext.rawValue)]
        }
        return components.url
    }
}
