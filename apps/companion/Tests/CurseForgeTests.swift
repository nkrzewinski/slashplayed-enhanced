import CryptoKit
import XCTest

/// CurseForge as an addon source (apps/client/spcurse.m): its API's answers made here and served from memory,
/// read into entries that spaddons.m installs, and the checks that mark updates. No request leaves the Mac.
final class CurseForgeTests: XCTestCase {
    var root: URL!
    var game: URL { root.appending(path: "Documents/_forever_") }
    var addons: URL { game.appending(path: "Interface/AddOns") }
    var record: URL { root.appending(path: "Library/spaddons-forever.json") }
    var staging: URL { root.appending(path: "Library/spaddons-staging") }
    let forever = 88568

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "sp-curse-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: addons, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: root) }

    /// The API, as an SPRequest: each path (and query) to its "data", every request's key and body kept.
    final class API: @unchecked Sendable {
        var answers: [String: Any] = [:]
        var requests: [URLRequest] = []
        var request: SPRequest {
            { [self] r, problem in
                requests.append(r)
                var u = URLComponents(url: r.url!, resolvingAgainstBaseURL: false)!
                let query = u.query
                u.query = nil
                let path = u.path.replacingOccurrences(of: "/v1", with: "")
                guard let data = answers[path + (query.map { "?" + $0 } ?? "")] ?? answers[path] else {
                    problem.pointee = SPCDNNotFound as NSString
                    return nil
                }
                return try! JSONSerialization.data(withJSONObject: ["data": data])
            }
        }
    }

    static func sha1(_ d: Data) -> String { Insecure.SHA1.hash(data: d).map { String(format: "%02x", $0) }.joined() }

    func file(_ id: Int, _ name: String, type: Int, release: Int = 1, zip: Data, url: String? = nil, deps: [Int] = []) -> [String: Any] {
        ["id": id, "displayName": name, "fileName": "\(name).zip", "releaseType": release, "fileLength": zip.count,
         "downloadUrl": url ?? "https://edge.forgecdn.net/files/\(id)/\(name).zip",
         "hashes": [["value": Self.sha1(zip), "algo": 1], ["value": "ignored", "algo": 2]],
         "sortableGameVersions": [["gameVersionTypeId": type]],
         "dependencies": deps.map { ["modId": $0, "relationType": 3] }]
    }

    func mod(_ id: Int, _ name: String, files: [[String: Any]], allow: Any = NSNull()) -> [String: Any] {
        ["id": id, "name": name, "slug": name.lowercased(), "summary": "\(name) does things", "downloadCount": 1234,
         "authors": [["name": "author"]], "links": ["websiteUrl": "https://www.curseforge.com/wow/addons/\(name.lowercased())"],
         "allowModDistribution": allow, "latestFiles": files,
         "latestFilesIndexes": files.map { f in
             ["fileId": f["id"]!, "filename": f["fileName"]!, "releaseType": f["releaseType"]!,
              "gameVersionTypeId": ((f["sortableGameVersions"] as! [[String: Any]])[0]["gameVersionTypeId"])!, "gameVersion": "1.16.1"]
         }]
    }

    func test_versionTypes() {
        XCTAssertEqual(sp_curse_version_type("forever"), 88568)
        XCTAssertEqual(sp_curse_version_type("retail"), 517)
        XCTAssertNil(sp_curse_version_type("nope"))
        XCTAssertEqual(sp_curse_project_id(" 12345 "), 12345)
        XCTAssertNil(sp_curse_project_id("12a"))
        XCTAssertNil(sp_curse_project_id(""))
    }

    /// The game's release is chosen over a newer beta, another game's file is never chosen, and the entry carries
    /// the size, SHA-1, and required projects; the key goes in the header.
    func test_entryPrefersTheGamesRelease() throws {
        let z = AddonsTests.zip(["Foo/Foo.toc": AddonsTests.toc("Foo", version: "v2", interface: "11601")])
        let api = API()
        api.answers["/mods/42"] = mod(42, "Foo", files: [
            file(300, "Foo-v3-beta", type: forever, release: 2, zip: z),
            file(200, "Foo-v2", type: forever, zip: z, deps: [7]),
            file(400, "Foo-retail-v9", type: 517, zip: z),
        ])
        var problem: NSString?
        let e = try XCTUnwrap(sp_curse_entry(42, "forever", "KEY", api.request, &problem) as? [String: Any], problem as String? ?? "")
        XCTAssertEqual(e["id"] as? String, "curse:42")
        XCTAssertEqual(e["version"] as? String, "Foo-v2")
        XCTAssertEqual(e["source"] as? String, "curseforge")
        let f = try XCTUnwrap(e["file"] as? [String: Any])
        XCTAssertEqual(f["fileId"] as? Int, 200)
        XCTAssertEqual(f["sha1"] as? String, Self.sha1(z))
        XCTAssertEqual(f["size"] as? Int, z.count)
        XCTAssertEqual(e["requires"] as? [Int], [7])
        XCTAssertEqual(api.requests.first?.value(forHTTPHeaderField: "x-api-key"), "KEY")
    }

    func test_entryFallsBackToBetaAndLabelsIt() throws {
        let z = AddonsTests.zip(["Foo/Foo.toc": AddonsTests.toc("Foo", version: "v3")])
        let api = API()
        api.answers["/mods/42"] = mod(42, "Foo", files: [file(300, "Foo-v3", type: forever, release: 2, zip: z)])
        var problem: NSString?
        let e = sp_curse_entry(42, "forever", "KEY", api.request, &problem) as? [String: Any]
        XCTAssertEqual(e?["version"] as? String, "Foo-v3 (beta)")
    }

    func test_entryRefusesWhatItCantDownload() {
        let z = AddonsTests.zip(["Foo/Foo.toc": "x"])
        let api = API()
        api.answers["/mods/1"] = mod(1, "Kept", files: [file(10, "Kept-1", type: forever, zip: z)], allow: false)
        api.answers["/mods/2"] = mod(2, "Retail", files: [file(20, "Retail-1", type: 517, zip: z)])
        var problem: NSString?
        XCTAssertNil(sp_curse_entry(1, "forever", "KEY", api.request, &problem))
        XCTAssertTrue((problem as String? ?? "").contains("CurseForge’s own site"))
        problem = nil
        XCTAssertNil(sp_curse_entry(2, "forever", "KEY", api.request, &problem))
        XCTAssertTrue((problem as String? ?? "").contains("no file"))
        problem = nil
        XCTAssertNil(sp_curse_entry(3, "forever", "KEY", api.request, &problem))
        XCTAssertNotNil(problem)
    }

    func test_searchListsOnlyTheGamesProjects() throws {
        let z = AddonsTests.zip(["Foo/Foo.toc": "x"])
        let api = API()
        api.answers["/mods/search"] = [mod(1, "Foo", files: [file(10, "Foo-1", type: forever, zip: z)]),
                                       mod(2, "Bar", files: [file(20, "Bar-1", type: 517, zip: z)]),
                                       mod(3, "Kept", files: [file(30, "Kept-1", type: forever, zip: z)], allow: false)]
        var problem: NSString?
        let results = try XCTUnwrap(sp_curse_search("foo", "forever", "KEY", api.request, &problem) as? [[String: Any]])
        XCTAssertEqual(results.map { $0["name"] as? String }, ["Foo", "Kept"])
        XCTAssertEqual(results[0]["version"] as? String, "Foo-1")
        XCTAssertEqual(results[1]["allowed"] as? Bool, false)
        let q = URLComponents(url: api.requests[0].url!, resolvingAgainstBaseURL: false)!.queryItems ?? []
        XCTAssertTrue(q.contains(URLQueryItem(name: "gameVersionTypeId", value: "88568")))
        XCTAssertTrue(q.contains(URLQueryItem(name: "searchFilter", value: "foo")))
    }

    /// An install from CurseForge is checked by SHA-1, recorded with its project and file, and listed with an
    /// update once the check finds a newer file.
    func test_installCheckAndUpdate() throws {
        let v1 = AddonsTests.zip(["Foo/Foo.toc": AddonsTests.toc("Foo", version: "v1", interface: "11601"), "Foo/main.lua": "1"])
        let v2 = AddonsTests.zip(["Foo/Foo.toc": AddonsTests.toc("Foo", version: "v2", interface: "11601"), "Foo/main.lua": "2"])
        let api = API(), server = AddonsTests.Server()
        api.answers["/mods/42"] = mod(42, "Foo", files: [file(100, "Foo-v1", type: forever, zip: v1)])
        server.files["https://edge.forgecdn.net/files/100/Foo-v1.zip"] = v1
        var problem: NSString?
        let e = try XCTUnwrap(sp_curse_entry(42, "forever", "KEY", api.request, &problem))
        XCTAssertNotNil(sp_addons_install(e, "forever", nil, game.path, record.path, staging.path, server.fetch, &problem), problem as String? ?? "")
        var rows = sp_addons_list(game.path, record.path, nil, "forever") as! [[String: Any]]
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0]["source"] as? String, "curseforge")
        XCTAssertEqual(rows[0]["project"] as? Int, 42)
        XCTAssertNil(rows[0]["update"])

        api.answers["/mods"] = [mod(42, "Foo", files: [file(101, "Foo-v2", type: forever, zip: v2)])]
        let line = sp_curse_check(game.path, record.path, sp_curse_cache_path(record.path), "forever", "KEY", api.request)
        XCTAssertTrue(line.contains("Foo-v2"), line)
        XCTAssertEqual(api.requests.last?.httpMethod, "POST")
        rows = sp_addons_list(game.path, record.path, nil, "forever") as! [[String: Any]]
        XCTAssertEqual(rows[0]["update"] as? Bool, true)
        XCTAssertEqual(rows[0]["latest"] as? String, "Foo-v2")

        // A download that isn't the file CurseForge lists is refused, and nothing changes.
        let bad = file(101, "Foo-v2", type: forever, zip: v2)
        api.answers["/mods/42"] = mod(42, "Foo", files: [bad])
        server.files["https://edge.forgecdn.net/files/101/Foo-v2.zip"] = v1
        let e2 = try XCTUnwrap(sp_curse_entry(42, "forever", "KEY", api.request, &problem))
        problem = nil
        XCTAssertNil(sp_addons_install(e2, "forever", nil, game.path, record.path, staging.path, server.fetch, &problem))
        XCTAssertTrue((problem as String? ?? "").contains("CurseForge project"))
        server.files["https://edge.forgecdn.net/files/101/Foo-v2.zip"] = v2
        XCTAssertNotNil(sp_addons_install(e2, "forever", nil, game.path, record.path, staging.path, server.fetch, &problem))
        rows = sp_addons_list(game.path, record.path, nil, "forever") as! [[String: Any]]
        XCTAssertNil(rows[0]["update"])
        XCTAssertEqual(try String(contentsOf: addons.appending(path: "Foo/main.lua"), encoding: .utf8), "2")
    }

    /// A folder added by hand whose TOC names its CurseForge project is listed with it, and with the latest file the
    /// check kept: an update when that file's name doesn't hold the folder's version.
    func test_handAddedFolderIsMatchedByItsTOC() throws {
        let dir = addons.appending(path: "Bar")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("## Title: Bar\n## Version: 1.2.0\n## X-Curse-Project-ID: 777\nmain.lua\n".utf8).write(to: dir.appending(path: "Bar.toc"))
        var rows = sp_addons_list(game.path, record.path, nil, "forever") as! [[String: Any]]
        XCTAssertEqual(rows[0]["curse"] as? String, "777")
        XCTAssertNil(rows[0]["update"])

        let api = API()
        let z = AddonsTests.zip(["Bar/Bar.toc": "x"])
        api.answers["/mods"] = [mod(777, "Bar", files: [file(5, "Bar 1.3.0", type: forever, zip: z)])]
        _ = sp_curse_check(game.path, record.path, sp_curse_cache_path(record.path), "forever", "KEY", api.request)
        rows = sp_addons_list(game.path, record.path, nil, "forever") as! [[String: Any]]
        XCTAssertEqual(rows[0]["latest"] as? String, "Bar 1.3.0")
        XCTAssertEqual(rows[0]["update"] as? Bool, true)

        api.answers["/mods"] = [mod(777, "Bar", files: [file(4, "Bar 1.2.0", type: forever, zip: z)])]
        _ = sp_curse_check(game.path, record.path, sp_curse_cache_path(record.path), "forever", "KEY", api.request)
        rows = sp_addons_list(game.path, record.path, nil, "forever") as! [[String: Any]]
        XCTAssertEqual(rows[0]["update"] as? Bool, false)
    }
}
