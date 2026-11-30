// CurseForge as an addon source (spcurse.h): the API's answers read into the entries and rows spaddons.m
// already installs and lists. WoWUp (https://github.com/WowUp/WowUp, curse-addon-provider.ts) is the model:
// the same game version types, a file counts for a game when its sortableGameVersions name the game's type, and
// a release is preferred over a beta, a beta over an alpha. Every answer is checked for shape before it's used;
// anything off is the project's problem, said as such, never a crash.
#import "spcurse.h"
#import "spaddons.h"
#import <Security/Security.h>

static NSString *const api = @"https://api.curseforge.com/v1";
static const NSInteger wow_game_id = 1;

NSNumber *sp_curse_version_type(NSString *flavor) {
    return @{@"retail": @517, @"classic_era": @67408, @"anniversary": @73246, @"classic": @79434, @"forever": @88568}[flavor];
}

NSNumber *sp_curse_project_id(NSString *text) {
    NSString *s = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!s.length || s.length > 12 || [s rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet.invertedSet].location != NSNotFound)
        return nil;
    long long n = s.longLongValue;
    return n > 0 ? @(n) : nil;
}

NSString *sp_curse_cache_path(NSString *record) {
    return [record.stringByDeletingPathExtension stringByAppendingString:@"-curseforge.json"];
}

// ---- the API

static id is(id value, Class c) { return [value isKindOfClass:c] ? value : nil; }

// The answer's "data", or nil and *problem.
static id call(SPRequest request, NSString *key, NSString *path, NSDictionary *query, id body, NSString **problem) {
    NSURLComponents *u = [NSURLComponents componentsWithString:[api stringByAppendingString:path]];
    if (query.count) {
        NSMutableArray *items = [NSMutableArray array];
        for (NSString *k in [query.allKeys sortedArrayUsingSelector:@selector(compare:)])
            [items addObject:[NSURLQueryItem queryItemWithName:k value:[query[k] description]]];
        u.queryItems = items;
    }
    NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:u.URL];
    [r setValue:key forHTTPHeaderField:@"x-api-key"];
    [r setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    if (body) {
        r.HTTPMethod = @"POST";
        r.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
        [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    }
    NSString *why = nil;
    NSData *d = request(r, &why);
    if (!d) {
        *problem = [why isEqual:@"HTTP 403"] || [why isEqual:@"HTTP 401"]
                       ? @"CurseForge didn’t accept the API key. Check it in Search CurseForge."
                       : [NSString stringWithFormat:@"CurseForge didn’t answer (%@).", why ?: @"no answer"];
        return nil;
    }
    NSDictionary *j = is([NSJSONSerialization JSONObjectWithData:d options:0 error:nil], NSDictionary.class);
    if (!j[@"data"]) { *problem = @"CurseForge’s answer couldn’t be read."; return nil; }
    return j[@"data"];
}

// A release before a beta before an alpha (CurseForge's releaseType 1, 2, 3).
static NSInteger channel_rank(id releaseType) {
    NSInteger t = [is(releaseType, NSNumber.class) integerValue];
    return t >= 1 && t <= 3 ? t - 1 : 9;
}

// The project's latest file index for `type` ({"fileId", "filename", "releaseType"}): the best channel, then the newest.
static NSDictionary *latest_index(NSDictionary *mod, NSNumber *type) {
    NSDictionary *best = nil;
    for (NSDictionary *i in is(mod[@"latestFilesIndexes"], NSArray.class)) {
        if (!is(i, NSDictionary.class) || ![is(i[@"gameVersionTypeId"], NSNumber.class) isEqual:type] || !is(i[@"fileId"], NSNumber.class))
            continue;
        if (!best || channel_rank(i[@"releaseType"]) < channel_rank(best[@"releaseType"]) ||
            (channel_rank(i[@"releaseType"]) == channel_rank(best[@"releaseType"]) && [i[@"fileId"] compare:best[@"fileId"]] == NSOrderedDescending))
            best = i;
    }
    return best;
}

static NSString *channel_suffix(id releaseType) {
    switch (channel_rank(releaseType)) {
    case 1: return @" (beta)";
    case 2: return @" (alpha)";
    default: return @"";
    }
}

static NSString *file_label(NSDictionary *file) {
    NSString *name = is(file[@"displayName"], NSString.class) ?: is(file[@"fileName"], NSString.class) ?: @"";
    if ([name.lowercaseString hasSuffix:@".zip"]) name = name.stringByDeletingPathExtension;
    return [name stringByAppendingString:channel_suffix(file[@"releaseType"])];
}

static NSString *mod_home(NSDictionary *mod) {
    NSString *home = is(is(mod[@"links"], NSDictionary.class)[@"websiteUrl"], NSString.class);
    return home.length ? home : [NSString stringWithFormat:@"https://www.curseforge.com/wow/addons/%@", is(mod[@"slug"], NSString.class) ?: @""];
}

// The latest file's label for the game, from the project's own list when it has the file, else the index's name.
static NSString *latest_label(NSDictionary *mod, NSDictionary *index) {
    for (NSDictionary *f in is(mod[@"latestFiles"], NSArray.class))
        if (is(f, NSDictionary.class) && [f[@"id"] isEqual:index[@"fileId"]]) return file_label(f);
    NSMutableDictionary *f = [@{@"fileName": is(index[@"filename"], NSString.class) ?: @""} mutableCopy];
    if (index[@"releaseType"]) f[@"releaseType"] = index[@"releaseType"];
    return file_label(f);
}

NSArray<NSDictionary *> *sp_curse_search(NSString *query, NSString *flavor, NSString *key, SPRequest request, NSString **problem) {
    NSNumber *type = sp_curse_version_type(flavor);
    if (!type) { *problem = @"CurseForge doesn’t list addons for this game."; return nil; }
    NSMutableDictionary *q = [@{@"gameId": @(wow_game_id), @"gameVersionTypeId": type, @"sortField": @2, @"sortOrder": @"desc",
                                @"pageSize": @50} mutableCopy];
    NSString *text = [query stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (text.length) q[@"searchFilter"] = text;
    NSArray *mods = is(call(request, key, @"/mods/search", q, nil, problem), NSArray.class);
    if (!mods) { if (!*problem) *problem = @"CurseForge’s answer couldn’t be read."; return nil; }
    NSMutableArray *out = [NSMutableArray array];
    for (NSDictionary *m in mods) {
        if (!is(m, NSDictionary.class) || !is(m[@"id"], NSNumber.class)) continue;
        NSDictionary *index = latest_index(m, type);
        if (!index) continue;  // nothing for this game after all
        NSString *author = is(is([is(m[@"authors"], NSArray.class) firstObject], NSDictionary.class)[@"name"], NSString.class);
        [out addObject:@{@"project": m[@"id"], @"name": is(m[@"name"], NSString.class) ?: [m[@"id"] stringValue],
                         @"summary": is(m[@"summary"], NSString.class) ?: @"", @"author": author ?: @"",
                         @"downloads": is(m[@"downloadCount"], NSNumber.class) ?: @0, @"version": latest_label(m, index),
                         @"home": mod_home(m), @"allowed": @(![m[@"allowModDistribution"] isEqual:@NO])}];
    }
    return out;
}

NSDictionary *sp_curse_entry(NSNumber *project, NSString *flavor, NSString *key, SPRequest request, NSString **problem) {
    NSNumber *type = sp_curse_version_type(flavor);
    if (!type) { *problem = @"CurseForge doesn’t list addons for this game."; return nil; }
    NSString *why = nil;
    NSDictionary *mod = is(call(request, key, [NSString stringWithFormat:@"/mods/%@", project], nil, nil, &why), NSDictionary.class);
    if (!mod) {
        *problem = [why containsString:SPCDNNotFound] ? [NSString stringWithFormat:@"CurseForge has no project %@.", project]
                                                     : why ?: @"CurseForge’s answer couldn’t be read.";
        return nil;
    }
    NSString *name = is(mod[@"name"], NSString.class) ?: project.stringValue;
    NSDictionary *index = latest_index(mod, type);
    if (!index) { *problem = [NSString stringWithFormat:@"%@ has no file on CurseForge for this game.", name]; return nil; }
    NSDictionary *file = nil;
    for (NSDictionary *f in is(mod[@"latestFiles"], NSArray.class))
        if (is(f, NSDictionary.class) && [f[@"id"] isEqual:index[@"fileId"]]) file = f;
    if (!file) {
        file = is(call(request, key, [NSString stringWithFormat:@"/mods/%@/files/%@", project, index[@"fileId"]], nil, nil, &why), NSDictionary.class);
        if (!file) { *problem = why ?: [NSString stringWithFormat:@"%@’s file couldn’t be read from CurseForge.", name]; return nil; }
    }
    NSString *url = is(file[@"downloadUrl"], NSString.class);
    if ([mod[@"allowModDistribution"] isEqual:@NO] || !url.length) {
        *problem = [NSString stringWithFormat:@"%@’s author only allows downloads from CurseForge’s own site. Download its zip there, then use Install from Zip File.", name];
        return nil;
    }
    NSMutableDictionary *f = [@{@"name": is(file[@"fileName"], NSString.class) ?: url.lastPathComponent, @"url": url,
                                @"fileId": index[@"fileId"]} mutableCopy];
    if (is(file[@"fileLength"], NSNumber.class)) f[@"size"] = file[@"fileLength"];
    for (NSDictionary *h in is(file[@"hashes"], NSArray.class))
        if (is(h, NSDictionary.class) && [h[@"algo"] isEqual:@1] && is(h[@"value"], NSString.class)) f[@"sha1"] = [h[@"value"] lowercaseString];
    NSMutableArray *requires = [NSMutableArray array];
    for (NSDictionary *d in is(file[@"dependencies"], NSArray.class))
        if (is(d, NSDictionary.class) && [d[@"relationType"] isEqual:@3] && is(d[@"modId"], NSNumber.class)) [requires addObject:d[@"modId"]];
    return @{@"id": [@"curse:" stringByAppendingString:project.stringValue], @"name": name, @"version": file_label(file),
             @"source": @"curseforge", @"project": project, @"home": mod_home(mod), @"file": f, @"requires": requires};
}

// ---- the checks

static NSMutableArray<NSMutableDictionary *> *record_addons(NSString *record, NSMutableDictionary **whole) {
    NSData *data = [NSData dataWithContentsOfFile:record];
    NSMutableDictionary *d = data ? is([NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil],
                                       NSMutableDictionary.class) : nil;
    *whole = d;
    return is(d[@"addons"], NSMutableArray.class);
}

NSString *sp_curse_check(NSString *game, NSString *record, NSString *cache, NSString *flavor, NSString *key, SPRequest request) {
    NSNumber *type = sp_curse_version_type(flavor);
    if (!type) return @"no CurseForge for this game";
    NSMutableDictionary *whole = nil;
    NSMutableArray<NSMutableDictionary *> *addons = record_addons(record, &whole);
    NSMutableOrderedSet<NSNumber *> *projects = [NSMutableOrderedSet orderedSet];
    for (NSMutableDictionary *a in addons)
        if ([a[@"source"] isEqual:@"curseforge"] && is(a[@"project"], NSNumber.class)) [projects addObject:a[@"project"]];
    NSMutableSet<NSNumber *> *hand = [NSMutableSet set];
    for (NSDictionary *row in sp_addons_list(game, record, nil, flavor)) {
        NSNumber *p = sp_curse_project_id(is(row[@"curse"], NSString.class) ?: @"");
        if (p && [row[@"source"] isEqual:@"hand"]) { [projects addObject:p]; [hand addObject:p]; }
    }
    if (!projects.count) return @"no CurseForge addons";
    NSString *problem = nil;
    NSArray *mods = is(call(request, key, @"/mods", nil, @{@"modIds": projects.array}, &problem), NSArray.class);
    if (!mods) return problem ?: @"CurseForge’s answer couldn’t be read";
    NSMutableDictionary *latest = [NSMutableDictionary dictionary];  // project → {"version", "fileId"}
    for (NSDictionary *m in mods) {
        NSDictionary *index = is(m, NSDictionary.class) ? latest_index(m, type) : nil;
        if (index && is(m[@"id"], NSNumber.class)) latest[[m[@"id"] stringValue]] = @{@"version": latest_label(m, index), @"fileId": index[@"fileId"]};
    }
    BOOL changed = NO;
    NSMutableArray *lines = [NSMutableArray array];
    for (NSMutableDictionary *a in addons) {
        if (![a[@"source"] isEqual:@"curseforge"] || !is(a[@"project"], NSNumber.class)) continue;
        NSDictionary *l = latest[[a[@"project"] stringValue]];
        if (!l) { [lines addObject:[NSString stringWithFormat:@"%@: nothing for this game", a[@"project"]]]; continue; }
        [lines addObject:[NSString stringWithFormat:@"%@ %@", a[@"project"], l[@"version"]]];
        if (![a[@"latestFile"] isEqual:l[@"fileId"]] || ![a[@"latest"] isEqual:l[@"version"]]) {
            a[@"latest"] = l[@"version"];
            a[@"latestFile"] = l[@"fileId"];
            changed = YES;
        }
    }
    if (changed && whole) {
        NSData *d = [NSJSONSerialization dataWithJSONObject:whole options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
        [d writeToFile:record atomically:YES];
    }
    NSMutableDictionary *kept = [NSMutableDictionary dictionary];
    for (NSNumber *p in hand)
        if (latest[p.stringValue]) kept[p.stringValue] = latest[p.stringValue];
    [NSFileManager.defaultManager createDirectoryAtPath:cache.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    [[NSJSONSerialization dataWithJSONObject:kept options:NSJSONWritingSortedKeys error:nil] writeToFile:cache atomically:YES];
    if (hand.count) [lines addObject:[NSString stringWithFormat:@"%lu added by hand", (unsigned long)hand.count]];
    return [lines componentsJoinedByString:@", "];
}

// ---- the device's

static NSDictionary *key_query(void) {
    return @{(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
             (__bridge id)kSecAttrService: @"slashplayed.curseforge", (__bridge id)kSecAttrAccount: @"api-key"};
}

NSString *sp_curse_key(void) {
    NSMutableDictionary *q = [key_query() mutableCopy];
    q[(__bridge id)kSecReturnData] = @YES;
    q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
    CFTypeRef out = NULL;
    if (SecItemCopyMatching((__bridge CFDictionaryRef)q, &out) != errSecSuccess || !out) return nil;
    NSData *d = (__bridge_transfer NSData *)out;
    NSString *key = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
    return key.length ? key : nil;
}

BOOL sp_curse_set_key(NSString *key) {
    NSString *k = [key stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    SecItemDelete((__bridge CFDictionaryRef)key_query());
    if (!k.length) return YES;
    NSMutableDictionary *add = [key_query() mutableCopy];
    add[(__bridge id)kSecValueData] = [k dataUsingEncoding:NSUTF8StringEncoding];
    add[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
    return SecItemAdd((__bridge CFDictionaryRef)add, NULL) == errSecSuccess;
}

SPRequest sp_curse_session(void) {
    NSURLSessionConfiguration *config = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    config.timeoutIntervalForRequest = 30;
    config.waitsForConnectivity = NO;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    return ^NSData *(NSURLRequest *request, NSString **problem) {
        __block NSData *body = nil;
        __block NSString *why = nil;
        dispatch_semaphore_t done = dispatch_semaphore_create(0);
        [[session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *r, NSError *e) {
            NSInteger status = [r isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)r).statusCode : 0;
            if (e) why = [NSString stringWithFormat:@"%@ %ld", e.domain, (long)e.code];
            else if (status == 404) why = SPCDNNotFound;
            else if (status != 200) why = [NSString stringWithFormat:@"HTTP %ld", (long)status];
            else body = data;
            dispatch_semaphore_signal(done);
        }] resume];
        dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
        if (!body) *problem = why;
        return body;
    };
}

void sp_curse_search_async(NSString *query, NSString *flavor, void (^done)(NSArray<NSDictionary *> *results, NSString *problem)) {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *key = sp_curse_key(), *problem = nil;
        NSArray *results = key ? sp_curse_search(query, flavor, key, sp_curse_session(), &problem) : nil;
        if (!key) problem = @"Add your CurseForge API key first.";
        dispatch_async(dispatch_get_main_queue(), ^{ done(results, problem); });
    });
}
