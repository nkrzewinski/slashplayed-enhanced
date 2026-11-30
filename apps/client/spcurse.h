// CurseForge, as an addon source beside the catalog and GitHub links (spcurse.m): search, a project's latest
// file for a game, and the checks that keep the record's "latest" current. The CurseForge API
// (https://docs.curseforge.com) needs a key, the person's own (console.curseforge.com), kept in the keychain.
// Foundation only below the device's section, so the companion's tests build it for the Mac and run it
// against answers they make themselves. Nothing here unpacks or swaps a folder: an entry it returns is installed
// by spaddons.m's sp_addons_install, as the catalog's and GitHub's are, its size and SHA-1 checked first.
#import <Foundation/Foundation.h>
#import "spcdn.h"  // SPFetch

NS_ASSUME_NONNULL_BEGIN

// A request with headers (the API's key) and a body (POSTs), answered with the body of a 200, else nil and
// *problem (SPCDNNotFound for a 404).
typedef NSData *_Nullable (^SPRequest)(NSURLRequest *request, NSString *_Nullable *_Nonnull problem);

// CurseForge's gameVersionTypeId for a Slashplayed game (flavors.plist's id), nil for one it doesn't have.
NSNumber *_Nullable sp_curse_version_type(NSString *flavor);

// A project id from what the person typed: the number itself, or nil.
NSNumber *_Nullable sp_curse_project_id(NSString *text);

// Projects for `flavor` matching `query` (an empty query: the most downloaded), each {"project", "name",
// "summary", "author", "downloads", "version" (its latest file's name for the game), "home", "allowed"
// (@NO when its author keeps downloads on CurseForge's own site)}. nil and *problem when the API didn't answer.
NSArray<NSDictionary *> *_Nullable sp_curse_search(NSString *query, NSString *flavor, NSString *key, SPRequest request,
                                                   NSString *_Nullable *_Nonnull problem);

// Project `project`'s latest file for `flavor` (a release, else the newest beta or alpha) as an entry for
// sp_addons_install: {"id": "curse:<project>", "name", "version", "source": "curseforge", "project", "home",
// "file": {"name", "url", "size", "sha1", "fileId"}, "requires" (the projects it requires, by id)}. nil and
// *problem when it has none, or its author doesn't allow other apps to download it.
NSDictionary *_Nullable sp_curse_entry(NSNumber *project, NSString *flavor, NSString *key, SPRequest request,
                                       NSString *_Nullable *_Nonnull problem);

// The latest file for `flavor` of every CurseForge project the game has: those the record installed (their
// "latest" and "latestFile", for sp_addons_list's update) and folders added by hand whose TOC names one
// (## X-Curse-Project-ID, kept in `cache`, sp_curse_cache_path's). In one request. A line for the log.
NSString *sp_curse_check(NSString *game, NSString *record, NSString *cache, NSString *flavor, NSString *key, SPRequest request);

// The file beside a game's record that keeps the latest files of its hand-added CurseForge folders: {project: {"version", "fileId"}}.
NSString *sp_curse_cache_path(NSString *record);

// ---- the device's

// The person's API key, from the keychain, or nil; saving an empty one forgets it.
NSString *_Nullable sp_curse_key(void);
BOOL sp_curse_set_key(NSString *key);
// URLSession, synchronous, for the addons' queue (never the main thread).
SPRequest sp_curse_session(void);
// sp_curse_search off the main thread, `done` on it with the results (dictionaries) or what went wrong.
void sp_curse_search_async(NSString *query, NSString *flavor, void (^done)(NSArray<NSDictionary *> *_Nullable results,
                                                                           NSString *_Nullable problem));

NS_ASSUME_NONNULL_END
