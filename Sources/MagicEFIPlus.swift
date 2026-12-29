import Combine
import IOKit
import DiskArbitration
import ImageIO
import ServiceManagement
import SwiftUI
import AppKit
import Carbon.HIToolbox

#if arch(arm64)
let architecture = "Apple Silicon · arm64"
#else
let architecture = "Intel · x86_64"
#endif
enum Languages {
    static let codes = ["en","es","fr","de","it","pt","ru","zh-Hans"]
    static let names = ["English","Español","Français","Deutsch","Italiano","Português","Русский","简体中文"]
    static let bundles = codes.map { code -> Bundle? in
        guard let url = Bundle.main.resourceURL else {return nil}
        return Bundle(url:url.appendingPathComponent("Languages/\(code).lproj"))
    }
    static func index(_ choice:String) -> Int {
        let code = codes.contains(choice) ? choice : Bundle.preferredLocalizations(from:codes,forPreferences:Locale.preferredLanguages).first ?? "en"
        return codes.firstIndex(of:code) ?? 0
    }
    static func value(_ key:String,_ choice:String) -> String {
        bundles[index(choice)]?.localizedString(forKey:key,value:key,table:nil) ?? key
    }
}

enum BootSource {
    static func extract(_ text:String) -> String? {
        guard let match = text.uppercased().firstMatch(of:#/HD\([0-9]+,GPT,([A-F0-9-]{36}),/#) else {return nil}
        return UUID(uuidString:String(match.1))?.uuidString
    }
    static func read() -> String? {
        let entry = IORegistryEntryFromPath(kIOMainPortDefault,"IODeviceTree:/options")
        guard entry != 0 else {return nil}
        defer {IOObjectRelease(entry)}
        let key = "4D1FDA02-38C7-4A6A-9CC6-4BCCA8B30102:boot-path"
        guard let value = IORegistryEntryCreateCFProperty(entry,key as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() else { return nil }
        if let data = value as? Data {return extract(String(decoding:data,as:UTF8.self))}
        return (value as? String).flatMap(extract)
    }
}

final class DiskWatcher: ObservableObject {
    let events = PassthroughSubject<Void,Never>()
    private var session: DASession?
    private var known = Set<String>()
    var ready = false
    private func event(_ disk:DADisk, added:Bool) {
        guard let name = DADiskGetBSDName(disk) else {return}
        let id = String(cString:name)
        if added {
            guard let desc = DADiskCopyDescription(disk) as NSDictionary?,
                  let content = desc[kDADiskDescriptionMediaContentKey] as? String,
                  ["EFI","C12A7328-F81F-11D2-BA4B-00A0C93EC93B"].contains(content.uppercased()) else {return}
            known.insert(id)
        } else if known.remove(id) == nil {return}
        if ready { events.send() }
    }
    func start() {
        guard session == nil, let s = DASessionCreate(nil) else {return}
        session = s
        let ptr = Unmanaged.passUnretained(self).toOpaque()
        DARegisterDiskAppearedCallback(s,nil,{ disk,ctx in
            if let ctx { Unmanaged<DiskWatcher>.fromOpaque(ctx).takeUnretainedValue().event(disk,added:true) }
        },ptr)
        DARegisterDiskDisappearedCallback(s,nil,{ disk,ctx in
            if let ctx { Unmanaged<DiskWatcher>.fromOpaque(ctx).takeUnretainedValue().event(disk,added:false) }
        },ptr)
        let keys = [kDADiskDescriptionVolumePathKey] as CFArray
        DARegisterDiskDescriptionChangedCallback(s,nil,keys,{disk,_,ctx in
            guard let ctx, let name = DADiskGetBSDName(disk) else {return}
            let owner = Unmanaged<DiskWatcher>.fromOpaque(ctx).takeUnretainedValue()
            if owner.ready && owner.known.contains(String(cString:name)) {owner.events.send()}
        },ptr)
        DASessionSetDispatchQueue(s,DispatchQueue.main)
    }
    func stop() {
        if let s = session { DASessionSetDispatchQueue(s,nil) }
        session = nil
        known.removeAll()
        ready = false
    }
    deinit {stop()}
}

struct Drive: Identifiable {
    let id, model, mount, uuid: String
    let external: Bool
    var transport = ""
    var isUSB: Bool {
        transport.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "usb"
    }
    var contents = EFIContents()
    var oc = false
    var mounted: Bool { !mount.isEmpty }
    var kind = ""
    var label = "EFI"
    var space = [(String,Int64)]()
    var previousLoader = ""
    var previousModel = ""
    var cachedLabel: String {
        previousLoader + (previousModel.isEmpty || !previousLoader.hasPrefix("OpenCore") ? "" : " · " + previousModel)
    }
    var overrideIcon = ""
    var icon: String { !overrideIcon.isEmpty ? overrideIcon : kind.isEmpty ? (external ? "EFI-blue" : "EFI-silver") : kind }
}
struct DiskError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}
enum Disks {
    static func run(_ args: [String], admin: Bool = false) throws -> Data {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: admin ? "/usr/bin/osascript" : "/usr/sbin/diskutil")
        p.arguments = admin ? ["-e", "do shell script \"/usr/sbin/diskutil \(args.joined(separator: " "))\" with administrator privileges"] : args
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        try p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw DiskError("The disk operation failed or was canceled.") }
        return data
    }
    typealias Info = [String:Any]
    static func info(_ args: [String]) throws -> Info {
        let data = try run(args)
        guard let dict = try PropertyListSerialization.propertyList(from: data, format: nil) as? Info else { throw DiskError("Invalid response from disk utility.") }
        return dict
    }
    static func check(_ drive: inout Drive) {
        let key = "OpenCore." + drive.uuid
        let prefs = UserDefaults.standard
        guard drive.mounted else {
            drive.oc = !drive.uuid.isEmpty && prefs.bool(forKey:key)
            if !drive.uuid.isEmpty {
                drive.previousLoader = prefs.string(forKey:"previousLoader."+drive.uuid) ?? ""
                drive.previousModel = prefs.string(forKey:"previousModel."+drive.uuid) ?? ""
            }
            return
        }
        drive.contents = EFIContents.inspect(URL(fileURLWithPath:drive.mount))
        if !drive.uuid.isEmpty {
            prefs.set(drive.contents.productName, forKey:"previousModel."+drive.uuid)
        }
        let file = URL(fileURLWithPath: drive.mount).appendingPathComponent("EFI/OC/OpenCore.efi")
        do {
            drive.oc = try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true
        } catch {
            guard (error as NSError).code == NSFileReadNoSuchFileError else { return }
        }
        if !drive.uuid.isEmpty {
            prefs.set(drive.oc, forKey:key)
            let label = drive.contents.loaders.first { $0.hasPrefix("OpenCore") || $0.hasPrefix("Clover") }
            prefs.set(label,forKey:"previousLoader."+drive.uuid)
        }
    }
    static func systemLabel(_ root: String) -> (String,String) {
        let url = URL(fileURLWithPath: root).appendingPathComponent("System/Library/CoreServices/SystemVersion.plist")
        if let bytes = try? Data(contentsOf:url),
           let plist = try? PropertyListSerialization.propertyList(from:bytes,format:nil) as? Info,
           let version = plist["ProductVersion"] as? String {
            let title = version.hasPrefix("26.") ? "macOS Tahoe " : "macOS "
            return (root == "/" ? "macOS-green" : "macOS-teal",title + version + (root == "/" ? " · active" : ""))
        }
        return ("APFS-blue","APFS")
    }
    static func identify(_ parts: [Info], _ containers: [Info], _ boot: Info?,
                         lookup: (String) -> Info = { (try? Disks.info(["info","-plist",$0])) ?? [:] }) -> (String,String) {
        let activeStores = boot?["APFSPhysicalStores"] as? [Info] ?? []
        let linux = ["linux filesystem","linux filesystem data","linux native","linux lvm","linux root (x86-64)","0fc63daf-8483-4772-8e79-3d69d8477de4"]
        let types = parts.compactMap { ($0["Content"] as? String)?.lowercased() }
        let windows = types.contains("windows recovery") || types.contains("de94bba4-06d1-4d40-a16a-bfd50179d6ac")
        let data = parts.filter {
            let type = ($0["Content"] as? String ?? "").lowercased()
            return linux.contains(type) || ["apple_apfs","apple_hfs","microsoft basic data","ebd0a0a2-b9e5-4433-87c0-68b6b72699c7"].contains(type)
        }
        for part in data.sorted(by: { ($0["Size"] as? Int ?? 0) > ($1["Size"] as? Int ?? 0) }) {
            guard let id = part["DeviceIdentifier"] as? String else {continue}
            if linux.contains((part["Content"] as? String ?? "").lowercased()) { return ("Tux-orange","Linux") }
            if part["Content"] as? String == "Apple_APFS" {
                if activeStores.contains(where: { $0["APFSPhysicalStore"] as? String == id || $0["DeviceIdentifier"] as? String == id }) {
                    return systemLabel("/")
                }
                for container in containers {
                    let stores = container["PhysicalStores"] as? [Info] ?? []
                    guard stores.contains(where: { $0["DeviceIdentifier"] as? String == id }) else {continue}
                    if let ref = boot?["APFSContainerReference"] as? String, ref == container["ContainerReference"] as? String { return systemLabel("/") }
                    let volumes = container["Volumes"] as? [Info] ?? []
                    let systems = volumes.filter { ($0["Roles"] as? [String] ?? []).contains("System") }
                    for v in systems {
                        guard let name = v["DeviceIdentifier"] as? String else {continue}
                        let snapshots = v["Snapshots"] as? [Info] ?? []
                        let active = snapshots.contains { $0["MountPoint"] as? String == "/" }
                        guard let root = active ? "/" : (v["MountPoint"] as? String ?? (try? info(["info","-plist",name]))?["MountPoint"] as? String) else { continue }
                        if !root.isEmpty {
                            let detected = systemLabel(root)
                            if detected.0 != "APFS-blue" { return detected }
                        }
                    }
                    if !systems.isEmpty { return ("macOS-teal","macOS") }
                }
                return ("APFS-blue","APFS")
            }
            let detail = lookup(id)
            let fields = ["FilesystemType", "FilesystemName", "FilesystemPersonality", "FileSystemPersonality"]
            let formats = fields.compactMap { (detail[$0] as? String)?.lowercased() }.filter { !$0.isEmpty }
            let ntfs = formats.contains { ["ntfs", "ufsd_ntfs", "ufsd-ntfs", "windows nt file system (ntfs)"].contains($0) }
            let basic = ["microsoft basic data","ebd0a0a2-b9e5-4433-87c0-68b6b72699c7"].contains((part["Content"] as? String ?? "").lowercased())
            if windows && basic && formats.isEmpty { return ("Windows-11-blue","Windows (GPT)") }
            switch ntfs ? "ntfs" : (formats.first ?? "") {
            case "ext2","ext3","ext4","btrfs","xfs": return ("Tux-orange","Linux")
            case "hfs": return ("HFSPlus-silver","HFS+")
            case "exfat": return ("exFAT-orange","exFAT")
            case "ntfs":
                if let root = detail["MountPoint"] as? String, !root.isEmpty, FileManager.default.fileExists(atPath:root+"/Windows/System32/ntoskrnl.exe") {
                    let label = detail["VolumeName"] as? String ?? ""
                    return ("Windows-11-blue",label.lowercased() == "windows 11" ? "Windows 11 · NTFS (label)" : "Windows · NTFS")
                }
                if windows && basic { return ("Windows-11-blue","Windows (GPT)") }
                return ("NTFS-blue","NTFS")
            default: continue
            }
        }
        return ("","EFI")
    }
    static func scan(descriptions: Bool, resolveIcons: Bool = true, iconCache: UserDefaults = .standard) throws -> [Drive] {
        let list = try info(["list","-plist","physical"])
        guard let disks = list["AllDisksAndPartitions"] as? [Info] else { throw DiskError("Could not read the drive list.") }
        let session = DASessionCreate(nil)
        func metadata(_ id:String) -> NSDictionary? {
            guard let session, let disk = DADiskCreateFromBSDName(nil,session,id),
                  let data = DADiskCopyDescription(disk) else {return nil}
            return data as NSDictionary
        }
        var result = [Drive]()
        var partitions = [[Info]]()
        for disk in disks {
            guard let base = disk["DeviceIdentifier"] as? String else {continue}
            let all = disk["Partitions"] as? [Info] ?? []
            let parts = all.filter { $0["Content"] as? String == "EFI" }
            if parts.isEmpty { continue }
            let device = metadata(base)
            let model = (device?[kDADiskDescriptionDeviceModelKey] as? String)?.trimmingCharacters(in:.whitespaces)
            let fallback = model?.isEmpty == false ? nil : try info(["info","-plist",base])
            let name = fallback?["MediaName"] as? String ?? model ?? base
            let inside = device?[kDADiskDescriptionDeviceInternalKey] as? Bool ?? fallback?["Internal"] as? Bool
            for part in parts {
                guard let id = part["DeviceIdentifier"] as? String else {continue}
                let details = metadata(id)
                let uuid = (details?[kDADiskDescriptionMediaUUIDKey] as? UUID)?.uuidString ?? part["DiskUUID"] as? String
                let extra = (uuid == nil || details == nil) ? try info(["info","-plist",id]) : nil
                let mount = (details?[kDADiskDescriptionVolumePathKey] as? URL)?.path ?? extra?["MountPoint"] as? String ?? ""
                var drive = Drive(id:id, model:name, mount:mount, uuid:uuid ?? extra?["DiskUUID"] as? String ?? "", external:inside == false)
                drive.transport = device?[kDADiskDescriptionDeviceProtocolKey] as? String
                    ?? details?[kDADiskDescriptionDeviceProtocolKey] as? String
                    ?? fallback?["BusProtocol"] as? String
                    ?? extra?["BusProtocol"] as? String ?? ""
                if !drive.uuid.isEmpty {
                    drive.overrideIcon = iconCache.string(forKey:"overrideIcon." + drive.uuid) ?? ""
                    drive.kind = iconCache.string(forKey:"driveIcon." + drive.uuid) ?? ""
                    if drive.kind == "macOS-green" { drive.kind = "macOS-teal" }
                }
                if resolveIcons {
                    for volume in all where ["Microsoft Basic Data","Apple_HFS"].contains(volume["Content"] as? String ?? "") {
                        guard let name = volume["DeviceIdentifier"] as? String,
                              let url = metadata(name)?[kDADiskDescriptionVolumePathKey] as? URL,
                              let values = try? url.resourceValues(forKeys:[.volumeAvailableCapacityKey,.volumeNameKey]),
                              let bytes = values.volumeAvailableCapacity else {continue}
                        drive.space.append((values.volumeName ?? name,Int64(bytes)))
                    }
                }
                check(&drive)
                result.append(drive)
                partitions.append(all)
            }
        }
        guard resolveIcons else { return result }
        let pending = result.indices.filter { i in
            descriptions || result[i].mounted || result[i].kind.isEmpty || result[i].kind == "NTFS-blue" || partitions[i].contains { $0["Content"] as? String == "Apple_APFS" }
        }
        guard !pending.isEmpty else { return result }
        let needsAPFS = pending.contains { index in
            partitions[index].contains { $0["Content"] as? String == "Apple_APFS" }
        }
        let containers = needsAPFS ? ((try? info(["apfs","list","-plist"]))?["Containers"] as? [Info] ?? []) : []
        let boot = needsAPFS ? try? info(["info","-plist","/"]) : nil
        for i in pending {
            let ids = Set(partitions[i].compactMap { $0["DeviceIdentifier"] as? String })
            for container in containers {
                let stores = container["PhysicalStores"] as? [Info] ?? []
                if stores.contains(where: { ids.contains($0["DeviceIdentifier"] as? String ?? "") }),
                   let free = container["CapacityFree"] as? Int64 {
                    result[i].space.append(("APFS",free))
                }
            }
            var (kind,label) = identify(partitions[i], containers, boot)
            let contents = result[i].contents
            let windows = contents.loaders.contains("Windows Boot Manager")
            let grub = contents.loaders.contains("GRUB")
            if kind == "Tux-orange" || (kind.isEmpty && grub && !windows) {
                kind = "Tux-orange"
                label = "Linux"
                if contents.linuxIcons.count == 1, let distro = contents.linuxIcons.first {
                    kind = distro
                } else if !result[i].mounted && EFIContents.distributions.values.contains(result[i].kind) {
                    kind = result[i].kind
                }
            } else if windows && (kind == "NTFS-blue" || (kind.isEmpty && !grub)) {
                kind = "Windows-11-blue"
                label = "Windows Boot Manager"
            }
            guard !kind.isEmpty else { continue }
            result[i].kind = kind
            result[i].label = label
            if !result[i].uuid.isEmpty { iconCache.set(kind, forKey:"driveIcon." + result[i].uuid) }
        }
        return result
    }
    static func validated(_ d: Drive) throws -> Drive {
        guard d.id.wholeMatch(of: #/disk[0-9]+s[0-9]+/#) != nil, !d.uuid.isEmpty,
              let current = try scan(descriptions:false, resolveIcons:false).first(where: {$0.id == d.id && $0.uuid == d.uuid && $0.mount == d.mount})
        else { throw DiskError("The drive changed or has no UUID. Refresh the list.") }
        return current
    }
    static func toggle(_ d:Drive, readOnly:Bool) throws {
        let current = try validated(d)
        let args = current.mounted ? ["unmount",current.id] : (readOnly ? ["mount","readOnly",current.id] : ["mount",current.id])
        _ = try run(args,admin:true)
    }
}
import CryptoKit

enum DirectUpdate {
    struct Metadata: Decodable {
        let tag_name: String
        let draft, prerelease: Bool
        let assets: [Asset]
    }
    struct Asset: Decodable {
        let name: String
        let size: Int
        let digest: String?
    }
    static func save(_ tag: String, in folder: URL) async throws -> (URL,String) {
        guard ReleaseCheck.rank(tag) != nil else { throw URLError(.badURL) }
        let repo = "kaoskinkae/MagicEFIPlus"
        let api = URL(string:"https://api.github.com/repos/\(repo)/releases/tags/\(tag)")!
        let session = URLSession(configuration:.ephemeral)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url:api, cachePolicy:.reloadIgnoringLocalCacheData, timeoutInterval:20)
        request.setValue("MagicEFIPlus", forHTTPHeaderField:"User-Agent")
        let (json, response) = try await session.data(for:request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let release = try JSONDecoder().decode(Metadata.self, from:json)
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard release.tag_name == tag, !release.draft, !release.prerelease,
              let asset = release.assets.first(where: {
                  $0.name.hasPrefix("MagicEFIPlus-"+version+"-") &&
                  $0.name.wholeMatch(of:#/MagicEFIPlus-[0-9]+\.[0-9]+\.[0-9]+-(build[0-9]+-)?Universal\.zip/#) != nil
              }), (1...268435456).contains(asset.size), let digest = asset.digest else {
            throw URLError(.cannotParseResponse)
        }
        let url = URL(string:"https://github.com/\(repo)/releases/download/\(tag)/\(asset.name)")!
        let (temporary, result) = try await session.download(from:url)
        defer { try? FileManager.default.removeItem(at:temporary) }
        guard (result as? HTTPURLResponse)?.statusCode == 200, result.url?.scheme == "https",
              try temporary.resourceValues(forKeys:[.fileSizeKey]).fileSize == asset.size else {
            throw URLError(.badServerResponse)
        }
        let data = try Data(contentsOf:temporary, options:.mappedIfSafe)
        guard data.starts(with:[80,75,3,4]),
              "sha256:" + SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined() == digest else {
            throw URLError(.cannotDecodeContentData)
        }
        let target = folder.appendingPathComponent(asset.name)
        for i in 0...99 {
            let file = i == 0 ? target : folder.appendingPathComponent(String(asset.name.dropLast(4))+" (\(i)).zip")
            do {
                try FileManager.default.moveItem(at:temporary,to:file)
                return (file,digest)
            } catch CocoaError.fileWriteFileExists { continue }
        }
        throw CocoaError(.fileWriteFileExists)
    }
}

enum ReleaseCheck {
    static let installed = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.8.18"
    struct Release: Decodable {
        let tag_name: String
        let draft: Bool
        let prerelease: Bool
        let body: String?
    }
    static func rank(_ tag:String) -> [Int]? {
        guard let m = tag.wholeMatch(of:#/v?([0-9]+)\.([0-9]+)\.([0-9]+)/#),
              let a = Int(m.1), let b = Int(m.2), let c = Int(m.3) else {return nil}
        return [a,b,c]
    }
    static func newer(_ tag:String, than current:String = installed) -> Bool {
        guard let local = rank(current), let remote = rank(tag) else {return false}
        return local.lexicographicallyPrecedes(remote)
    }
    static func fetch() async throws -> Release {
        let url = URL(string:"https://api.github.com/repos/kaoskinkae/MagicEFIPlus/releases?per_page=100")!
        var request = URLRequest(url:url,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:10)
        request.setValue("MagicEFIPlus",forHTTPHeaderField:"User-Agent")
        let session = URLSession(configuration:.ephemeral)
        defer { session.invalidateAndCancel() }
        let (data,response) = try await session.data(for:request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {throw URLError(.badServerResponse)}
        let items = try JSONDecoder().decode([Release].self,from:data)
        return stableRelease(items) ?? Release(tag_name:installed, draft:false, prerelease:false, body:nil)
    }
    static func stableRelease(_ items:[Release]) -> Release? {
        items.filter { !$0.draft && !$0.prerelease && rank($0.tag_name) != nil }
            .max { rank($0.tag_name)!.lexicographicallyPrecedes(rank($1.tag_name)!) }
    }
}

enum LoaderRelease: String, CaseIterable {
    case oc = "OpenCore", clover = "Clover"
    var repo: String { self == .oc ? "acidanthera/OpenCorePkg" : "CloverHackyColor/CloverBootloader" }
    var page: URL { URL(string:"https://github.com/"+repo+"/releases/latest")! }
    func rank(_ tag:String) -> [Int]? {
        if self == .oc { return ReleaseCheck.rank(tag) }
        guard let match = tag.wholeMatch(of:#/[rv]?([0-9]{3,6})/#), let n = Int(match.1) else {return nil}
        return [n]
    }
    func newer(_ tag:String, than labels:[String]) -> Bool {
        guard let remote = rank(tag) else {return false}
        let prefix = rawValue+" "
        return labels.contains { label in
            guard label.hasPrefix(prefix), let local = rank(String(label.dropFirst(prefix.count))) else {return false}
            return local.lexicographicallyPrecedes(remote)
        }
    }
    func fetch() async throws -> String {
        var request = URLRequest(url:URL(string:"https://api.github.com/repos/"+repo+"/releases/latest")!,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:10)
        request.setValue("MagicEFIPlus",forHTTPHeaderField:"User-Agent")
        let session = URLSession(configuration:.ephemeral)
        defer { session.invalidateAndCancel() }
        let (data,response) = try await session.data(for:request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {throw URLError(.badServerResponse)}
        let item = try JSONDecoder().decode(ReleaseCheck.Release.self,from:data)
        guard !item.draft, !item.prerelease, rank(item.tag_name) != nil else {throw URLError(.cannotParseResponse)}
        return item.tag_name
    }
}

private struct LoaderDot: View {
    let title: String
    let url: URL
    @Environment(\.accessibilityReduceMotion) var reduced
    @State private var dim = false
    var body: some View {
        Link(destination:url) {
            Circle().fill(Color.orange).frame(width:7,height:7)
                .opacity(reduced || !dim ? 1 : 0.3)
                .padding(2).contentShape(Rectangle())
        }
        .help(title).accessibilityLabel(title)
        .onAppear {
            if !reduced { withAnimation(.easeInOut(duration:0.9).repeatForever(autoreverses:true)) { dim = true } }
        }
    }
}

@MainActor final class Updates: ObservableObject {
    static let shared = Updates()
    @Published var loaderTags = [LoaderRelease:String]()
    private var loading = Set<LoaderRelease>()
    private var lastLoaderCheck = [LoaderRelease:Date]()
    func resetLoaderDates() { lastLoaderCheck.removeAll() }
    func checkLoaders(force:Bool = false) {
        for loader in LoaderRelease.allCases {
            if !force, let last = lastLoaderCheck[loader], Date().timeIntervalSince(last) < 21600 {continue}
            guard loading.insert(loader).inserted else {continue}
            Task {
                defer { loading.remove(loader) }
                if let tag = try? await loader.fetch() {
                    loaderTags[loader] = tag
                    lastLoaderCheck[loader] = Date()
                } else {
                    loaderTags.removeValue(forKey:loader)
                    lastLoaderCheck.removeValue(forKey:loader)
                }
            }
        }
    }
    @Published var checking = false
    @Published var failed = false
    @Published var latestTag = ""
    var available: Bool { ReleaseCheck.newer(latestTag) }
    @Published var downloading = false
    @Published var downloaded = ""
    @Published var downloadError = ""
    func download(_ tag:String) {
        guard ReleaseCheck.newer(tag), !downloading, downloaded != tag else { return }
        downloading = true
        downloadError = ""
        Task {
            defer { downloading = false; finishIfReady() }
            do {
                let folder = try FileManager.default.url(for:.downloadsDirectory, in:.userDomainMask, appropriateFor:nil, create:true)
                let (file,digest) = try await DirectUpdate.save(tag, in:folder)
                UserDefaults.standard.set(digest,forKey:"updateDigest")
                UserDefaults.standard.set(file.path, forKey:"updateFile")
                UserDefaults.standard.set(tag, forKey:"updateTag")
                downloaded = tag
            } catch {
                downloadError = tag
                if approvedTag == tag {
                    approvedTag = nil
                    NSAlert(error:error).runModal()
                }
            }
        }
    }
    private var automatic: Bool { UserDefaults.standard.object(forKey:"checkAtLaunch") as? Bool ?? true }
    private var retry: Task<Void,Never>?
    // Run only on explicit request, while the menu has no pending disk operations.
    private func install() {
        let defaults = UserDefaults.standard
        let fm = FileManager.default
        let app = Bundle.main.bundleURL
        let parent = app.deletingLastPathComponent()
        let stage = parent.appendingPathComponent(".MagicEFIPlus-" + UUID().uuidString)
        do {
            guard available, downloaded == latestTag, !checking, !downloading,
                  defaults.string(forKey:"updateTag") == latestTag,
                  let path = defaults.string(forKey:"updateFile"),
                  let digest = defaults.string(forKey:"updateDigest"),
                  app.pathExtension == "app", fm.isWritableFile(atPath:parent.path)
            else { throw CocoaError(.fileWriteNoPermission) }
            try fm.createDirectory(at:stage,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
            let zip = stage.appendingPathComponent("update.zip")
            let data = try Data(contentsOf:URL(fileURLWithPath:path))
            guard "sha256:" + SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined() == digest
            else { throw URLError(.cannotDecodeContentData) }
            try data.write(to:zip)
            let version = latestTag.hasPrefix("v") ? String(latestTag.dropFirst()) : latestTag
            let verify = Process()
            verify.executableURL = URL(fileURLWithPath:"/bin/bash")
            verify.arguments = ["-ec", #"""
            cd "$1"
            /usr/bin/ditto -x -k update.zip .
            app=MagicEFIPlus.app
            plist="$app/Contents/Info.plist"
            test ! -L "$app"
            test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" = "$2"
            test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" = "$3"
            test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")" = MagicEFIPlus
            test -x "$app/Contents/MacOS/MagicEFIPlus"
            /usr/bin/codesign --verify --deep --strict "$app"
            """#, "verify", stage.path, Bundle.main.bundleIdentifier ?? "", version]
            try verify.run()
            verify.waitUntilExit()
            guard verify.terminationStatus == 0 else { throw CocoaError(.fileReadCorruptFile) }
            try fm.removeItem(at:zip)
            let helper = Process()
            helper.executableURL = URL(fileURLWithPath:"/bin/bash")
            helper.arguments = ["-c", #"""
            trap '' HUP
            for ((i=0;i<150;i++)); do
                kill -0 "$1" 2>/dev/null || break
                /bin/sleep 0.1
            done
            kill -0 "$1" 2>/dev/null && exit 1
            backup="$3/Previous.app"
            /bin/mv "$2" "$backup" || { /usr/bin/open "$2"; exit 1; }
            if /bin/mv "$3/MagicEFIPlus.app" "$2"; then
                if /usr/bin/open -n "$2" --args --updated "${3##*.MagicEFIPlus-}"; then
                    for ((i=0;i<150;i++)); do
                        test -f "$3/ready" && exit 0
                        /bin/sleep 0.1
                    done
                fi
                /bin/mv "$2" "$3/Failed.app" || exit 1
            fi
            /bin/mv "$backup" "$2" && /usr/bin/open "$2"
            """#, "relaunch", String(ProcessInfo.processInfo.processIdentifier), app.path, stage.path]
            try helper.run()
            NSApp.terminate(nil)
        } catch {
            try? fm.removeItem(at:stage)
            downloaded = ""
            defaults.removeObject(forKey:"updateTag")
            NSAlert(error:error).runModal()
        }
    }
    func downloadIfEnabled() {
        let prefs = UserDefaults.standard
        guard available else { return }
        if prefs.string(forKey:"updateTag") == latestTag,
           let path = prefs.string(forKey:"updateFile"), FileManager.default.fileExists(atPath:path) {
            downloaded = latestTag
            return
        }
        guard automatic, prefs.bool(forKey:"autoDownloadZIP") else { return }
        downloaded = ""
        download(latestTag)
    }
    private var daily: Timer?
    func start() {
        daily?.invalidate()
        daily = Timer.scheduledTimer(withTimeInterval:86400, repeats:true) { _ in
            Task { @MainActor in
                if self.automatic { self.check(retries:2, scheduled:true) }
            }
        }
        if automatic { check(retries:2, scheduled:true); checkLoaders() }
    }
    func check(retries:Int = 0, scheduled:Bool = false) {
        guard !checking, !presenting, !downloading, approvedTag == nil else {return}
        retry?.cancel()
        checking = true
        failed = false
        Task {
            do {
                let release = try await ReleaseCheck.fetch()
                checking = false
                guard !scheduled || automatic else { return }
                latestTag = release.tag_name
                notes = release.body?.trimmingCharacters(in:.whitespacesAndNewlines) ?? ""
                UserDefaults.standard.set(Date(),forKey:"lastSuccessfulUpdateCheck")
                downloadIfEnabled()
                if available { offer() }
            } catch {
                checking = false
                failed = true
                if retries > 0 && automatic {
                    retry = Task {
                        try? await Task.sleep(nanoseconds: retries == 2 ? 30_000_000_000 : 120_000_000_000)
                        if !Task.isCancelled && automatic { check(retries:retries-1, scheduled:true) }
                    }
                }
            }
        }
    }
    private var notes = ""
    private var presenting = false
    private var approvedTag: String?
    private var diskOperations = 0

    func beginDiskOperation() { diskOperations += 1 }
    func endDiskOperation() {
        diskOperations -= 1
        finishIfReady()
    }
    private func localized(_ key:String) -> String {
        Languages.value(key, UserDefaults.standard.string(forKey:"language") ?? "auto")
    }
    func offer() {
        guard available, !presenting, approvedTag == nil, !checking else { return }
        presenting = true
        defer { presenting = false }
        let tag = latestTag
        let alert = NSAlert()
        alert.messageText = localized("Update available") + " · MagicEFI Plus " + tag
        alert.informativeText = ReleaseCheck.installed + " → " + tag + "\n\n" + localized("Update explanation")
        let scroll = NSScrollView(frame:NSRect(x:0,y:0,width:360,height:160))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        let text = NSTextView(frame:NSRect(origin:.zero,size:scroll.contentSize))
        text.isEditable = false
        text.isVerticallyResizable = true
        text.autoresizingMask = [.width]
        text.textContainer?.widthTracksTextView = true
        text.textContainerInset = NSSize(width:6,height:6)
        text.font = .systemFont(ofSize:13)
        text.string = notes.isEmpty ? localized("No release notes") : notes
        scroll.documentView = text
        alert.accessoryView = scroll
        alert.addButton(withTitle:localized("Update now"))
        alert.addButton(withTitle:localized("Later")).keyEquivalent = "\u{1b}"
        NSApp.activate(ignoringOtherApps:true)
        guard alert.runModal() == .alertFirstButtonReturn, tag == latestTag else { return }
        approvedTag = tag
        if downloaded == tag { finishIfReady() }
        else { download(tag) }
    }
    private func finishIfReady() {
        guard approvedTag == latestTag, downloaded == latestTag, !downloading,
              diskOperations == 0, !checking else { return }
        approvedTag = nil
        install()
    }
}

struct SettingsReturn {
    private var closedAt: ContinuousClock.Instant?

    mutating func close(inSettings: Bool, at now: ContinuousClock.Instant = .now) {
        closedAt = inSettings ? now : nil
    }

    mutating func reopen(at now: ContinuousClock.Instant = .now) -> Bool {
        defer { closedAt = nil }
        guard let closedAt else { return false }
        return closedAt.duration(to: now) < .seconds(10)
    }
}

private struct DriveGlass: ViewModifier {
    let enabled: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder func body(content: Content) -> some View {
        if enabled && !reduceTransparency {
            if #available(macOS 26.0, *) {
                content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 10))
            } else {
                content.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
        } else {
            content
        }
    }
}

struct MainView: View {
    @MainActor private static var settingsReturn = SettingsReturn()
    @ObservedObject private var updates = Updates.shared
    @AppStorage("autoDownloadZIP") var autoDownloadZIP = false
    @AppStorage("checkAtLaunch") var checkAtLaunch = true
    @AppStorage("language") var language = "auto"
    @AppStorage("watchDisks") var watchDisks = true
    @AppStorage("glassRows") private var glassRows = false
    @AppStorage("highlightBoot") var highlightBoot = true
    @StateObject private var watcher = DiskWatcher()
    @State private var pending = false
    @State private var bootUUID: String?
    func tr(_ key:String) -> String { Languages.value(key,language) }
    func isBoot(_ d:Drive) -> Bool {
        highlightBoot && !d.uuid.isEmpty && d.uuid.uppercased() == bootUUID && drives.filter { $0.uuid.uppercased() == bootUUID }.count == 1
    }
    func translated(_ label:String) -> String {
        label.replacingOccurrences(of:" · active",with:" · "+tr("active")).replacingOccurrences(of:"(label)",with:"("+tr("label")+")")
    }
    @AppStorage("showDescriptions") var descriptions = false
    @State private var loginStatus = SMAppService.Status.notRegistered
    @State private var loginError = ""
    private func changeLogin(_ enabled: Bool) {
        loginError = ""
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch { loginError = error.localizedDescription }
        loginStatus = SMAppService.mainApp.status
    }
    @AppStorage("showCredits") var credits = true
    @State var settings = false
    @State var drives = [Drive]()
    @State var busy = false
    @State var message = ""
    @AppStorage("openAfterMount") var openAfterMount = false
    @AppStorage("favoriteEFIs") var favorites = ""
    @State private var backingUp = false

    func favorite(_ d:Drive) -> Bool {
        !d.uuid.isEmpty && favorites.split(separator:",").contains(Substring(d.uuid))
    }
    func toggleFavorite(_ d:Drive) {
        var ids = Set(favorites.split(separator:",").map(String.init))
        if favorite(d) {ids.remove(d.uuid)} else {ids.insert(d.uuid)}
        favorites = ids.sorted().joined(separator:",")
    }
    var ordered:[Drive] { drives.filter(favorite) + drives.filter { !favorite($0) } }
    func height(_ d:Drive) -> CGFloat {
        (descriptions ? 62 : 54) + (d.contents.total > 0 ? 17 : 0)
    }
    func information(_ d:Drive) {
        let alert = NSAlert()
        alert.messageText = d.model
        var lines = [d.id, d.uuid, translated(d.label), d.mounted ? d.mount : tr("Not mounted")]
        for (name,bytes) in d.space { lines.append(name+" · "+tr("Free")+" "+ByteCountFormatter.string(fromByteCount:bytes,countStyle:.file)) }
        if d.contents.readOnly {lines.append(tr("Read-only"))}
        if d.contents.total > 0 { lines.append("EFI · "+tr("Free")+" · "+d.contents.available+" / "+ByteCountFormatter.string(fromByteCount:d.contents.total,countStyle:.file)) }
        if isBoot(d) {lines.append(tr("Boot EFI"))}
        if d.mounted {lines += d.contents.displayLoaders}
        else if !d.previousLoader.isEmpty {lines.append(d.cachedLabel+" · "+tr("cached"))}
        else if d.oc {lines.append("OpenCore · "+tr("cached"))}
        alert.informativeText = lines.filter{!$0.isEmpty}.joined(separator:"\n")
        NSApp.activate(ignoringOtherApps:true)
        alert.runModal()
    }
    @MainActor func backup(_ d:Drive) {
        guard !backingUp, d.mounted, d.contents.hasFolder else {return}
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.title = tr("Back up EFI…")
        panel.message = tr("Choose a folder outside the EFI partition.")
        NSApp.activate(ignoringOtherApps:true)
        guard panel.runModal() == .OK, let destination = panel.url else {return}
        updates.beginDiskOperation()
        backingUp = true
        Task {
            defer {backingUp = false; updates.endDiskOperation()}
            do {
                let archive = try await Task.detached {
                    _ = try Disks.validated(d)
                    return try EFIBackup.save(root:URL(fileURLWithPath:d.mount),directory:destination,model:d.model,id:d.id)
                }.value
                NSWorkspace.shared.activateFileViewerSelecting([archive])
            } catch {
                let alert = NSAlert()
                alert.messageText = tr("Backup failed. Check the source and destination.")
                alert.informativeText = (error as? EFIBackup.Failure) == .invalidDestination ? tr("Choose a folder outside the EFI partition.") : tr(error.localizedDescription)
                alert.runModal()
            }
        }
    }
    @ViewBuilder func actions(_ d:Drive) -> some View {
        if !d.uuid.isEmpty {
            Menu(tr("Drive icons")) {
                ForEach(["","macOS-teal","Windows-11-blue","Tux-orange","Arch-blue","Debian-red","Fedora-blue","Mint-green","Ubuntu-orange","APFS-blue","NTFS-blue","exFAT-orange","HFSPlus-silver"], id: \.self) { value in
                    Button {
                        UserDefaults.standard.set(value,forKey:"overrideIcon." + d.uuid)
                        refresh()
                    } label: {
                        let name = value.isEmpty ? tr("Automatic") : value == "Tux-orange" ? "Linux" : String(value.split(separator:"-").first ?? "")
                        Text((d.overrideIcon == value ? "✓ " : "") + name)
                    }
                }
            }
        }
        if d.mounted {
            Button(tr("Open in Finder")) { NSWorkspace.shared.open(URL(fileURLWithPath:d.mount)) }
            let oc = URL(fileURLWithPath:d.mount).appendingPathComponent("EFI/OC")
            if d.oc || d.contents.hasConfig {
                Button(tr("Open OC folder")) { NSWorkspace.shared.open(oc) }
            }
            if d.contents.hasConfig {
                Button(tr("Show config.plist in Finder")) { NSWorkspace.shared.activateFileViewerSelecting([oc.appendingPathComponent("config.plist")]) }
            }
            Button(tr("Back up EFI…")) { backup(d) }.disabled(!d.contents.hasFolder || d.uuid.isEmpty || backingUp)
        } else {
            Button(tr("Mount EFI")) {refresh(d)}
            Button(tr("Mount read-only")) {refresh(d,readOnly:true)}
        }
        Divider()
        Button(tr("Disk information")) {information(d)}
        Button(tr("Copy disk identifier")) {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(d.id,forType:.string)
        }
        Button(tr(favorite(d) ? "Remove from favorites" : "Add to favorites")) {toggleFavorite(d)}.disabled(d.uuid.isEmpty)
        if d.mounted {
            Divider()
            Button(role: .destructive) { refresh(d) } label: {
                Label(tr("Unmount EFI"), systemImage: "eject.fill")
                    .foregroundStyle(Color(nsColor: .systemRed))
            }.disabled(backingUp || busy)
        }
    }
    func refresh(_ drive: Drive? = nil, readOnly:Bool = false) {
        if backingUp && drive != nil {return}
        guard !busy else {pending = true; return}
        let detailed = descriptions
        updates.beginDiskOperation()
        busy = true
        message = ""
        Task {
            defer {
                busy = false
                watcher.ready = true
                if pending { pending = false; refresh() }
                updates.endDiskOperation()
            }
            bootUUID = BootSource.read()
            do {
                drives = try await Task.detached {
                    if let drive { try Disks.toggle(drive,readOnly:readOnly) }
                    // Publish once, after APFS detection confirms the active macOS icon.
                    return try Disks.scan(descriptions:detailed)
                }.value
                if let drive, !drive.mounted, openAfterMount,
                   let mounted = drives.first(where: {$0.uuid == drive.uuid && $0.id == drive.id && $0.mounted}) {
                    NSWorkspace.shared.open(URL(fileURLWithPath:mounted.mount))
                }
            } catch { message = error.localizedDescription }
        }
    }
    private static let thumbnails = NSCache<NSString, CGImage>()
    private func artwork(_ name: String) -> Image {
        if let cg = Self.thumbnails.object(forKey:name as NSString) { return Image(decorative:cg,scale:2) }
        let options: [CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,
            kCGImageSourceThumbnailMaxPixelSize:108, kCGImageSourceShouldCacheImmediately:true]
        guard let url = Bundle.main.url(forResource:name, withExtension:"png"),
              let source = CGImageSourceCreateWithURL(url as CFURL,nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(source,0,options as CFDictionary) else {
            return Image(systemName:"externaldrive.fill")
        }
        Self.thumbnails.setObject(cg,forKey:name as NSString)
        return Image(decorative:cg,scale:2)
    }
    @ViewBuilder private func loaderIndicators(_ d: Drive) -> some View {
        let labels = d.mounted ? d.contents.loaders : [d.previousLoader]
        ForEach(LoaderRelease.allCases,id: \.self) { loader in
            if let tag = updates.loaderTags[loader], loader.newer(tag,than:labels) {
                LoaderDot(title:tr("Update available")+" · "+loader.rawValue+" "+tag,url:loader.page)
            }
        }
    }
    func row(_ d: Drive) -> some View {
        HStack(spacing: 9) {
            artwork(d.icon).renderingMode(.original).resizable().interpolation(.high).scaledToFit().frame(width: 54,height: 54).layoutPriority(2).help(translated(d.label)).accessibilityLabel(translated(d.label))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing:4) {
                    if favorite(d) { Image(systemName:"star.fill").foregroundStyle(.yellow) }
                    if isBoot(d) { Image(systemName:"flag.fill").foregroundStyle(.blue).help(tr("Boot EFI")).accessibilityLabel(tr("Boot EFI")) }
                    if d.isUSB {
                        Text(verbatim: "USB")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color(nsColor: .systemTeal))
                            .padding(.horizontal, 4).padding(.vertical, 1)
                            .background(Color.teal.opacity(0.14), in: RoundedRectangle(cornerRadius: 4))
                            .fixedSize()
                    }
                    Text(d.model).font(.system(size: 12,weight: .semibold)).lineLimit(1).truncationMode(.middle).help(d.model)
                }
                if descriptions { Text(d.label == "EFI" && busy ? tr("Loading details…") : translated(d.label)).font(.system(size: 11)).lineLimit(1).foregroundStyle(.secondary) }
                HStack(spacing: 5) {
                    loaderIndicators(d)
                    Text(d.id).monospacedDigit().foregroundStyle(.secondary)
                    if d.contents.readOnly { Image(systemName:"lock.fill").help(tr("Read-only")) }
                    if !d.contents.loaders.isEmpty {
                        Text(d.contents.displayLoaders.joined(separator:" · ")).foregroundStyle(d.oc ? Color.green : Color.primary).bold()
                            .help(d.contents.displayLoaders.joined(separator:" · "))
                    } else if !d.mounted && !d.previousLoader.isEmpty {
                        Text(d.cachedLabel+" · "+tr("cached")).help(d.cachedLabel+" · "+tr("cached")).foregroundStyle(d.oc ? Color.green : Color.secondary).bold()
                    } else if d.oc {
                        Text(d.mounted ? "OpenCore" : "OpenCore · " + tr("cached")).foregroundStyle(.green).bold()
                    } else {
                        Text(tr(d.mounted ? "Mounted" : "Not mounted")).foregroundStyle(.secondary)
                    }
                }.font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.8)
                if d.contents.total > 0 {
                    HStack(spacing:5) {
                        ProgressView(value:d.contents.used).progressViewStyle(.linear)
                            .tint(d.contents.used > 0.9 ? .orange : .accentColor).frame(maxWidth:64)
                        Text("EFI · "+tr("Free")+" "+d.contents.available).font(.system(size:10)).lineLimit(1).minimumScaleFactor(0.75)
                    }
                }
            }
            Spacer(minLength: 0)
            if d.mounted {
                Button { NSWorkspace.shared.open(URL(fileURLWithPath:d.mount)) } label: {
                    Image(systemName:"folder").frame(width: 22,height: 26)
                }.help(tr("Open in Finder"))
            } else {
                Button { refresh(d) } label: {
                    Image(systemName: "arrow.up.circle")
                        .font(.system(size: 16)).frame(width: 26,height: 28)
                }
                .accessibilityLabel(tr("Mount EFI"))
                .help(tr("Mount EFI")).disabled(backingUp)
            }
        }.buttonStyle(.borderless).padding(.horizontal,8).frame(height:height(d))
        .background(d.oc ? Color.green.opacity(0.10) : Color.primary.opacity(0.045),in: RoundedRectangle(cornerRadius:10))
        .modifier(DriveGlass(enabled: glassRows))
        .overlay(RoundedRectangle(cornerRadius:10).stroke(isBoot(d) ? Color.blue : d.oc ? Color.green.opacity(0.65) : Color.clear))
        .contentShape(Rectangle())
        .contextMenu { actions(d) }
    }

    private static let profileURL = URL(string:"https://github.com/kaoskinkae")!
    private static let projectURL = URL(string:"https://github.com/kaoskinkae/MagicEFIPlus")!
    private static let iconsURL = URL(string:"https://github.com/kgp-macPro/Tahoe-Drive-Icons-Pack")!
    private static let originalURL = URL(string:"https://plvxt.github.io/magicefi/")!

    func externalLink(_ title:String, _ url:URL) -> some View {
        Link(destination:url) {
            HStack(spacing:4) {
                Text(title).fontWeight(.semibold)
                Image(systemName:"arrow.up.right").imageScale(.small)
            }.contentShape(Rectangle())
        }.help(url.absoluteString)
    }

    func credit(_ role:String,_ name:String,_ url:URL) -> some View {
        HStack {
            Text(tr(role)).foregroundStyle(.secondary)
            Spacer(minLength:4)
            externalLink(name,url)
        }.font(.system(size:12)).lineLimit(1).minimumScaleFactor(0.75)
    }
    var about: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApplication.shared.applicationIconImage).resizable().scaledToFit().frame(width:62,height:62)
            Text("MagicEFI Plus · "+ReleaseCheck.installed).font(.headline)
            Text(architecture)
            VStack(spacing:6) {
                credit("Original MagicEFI creator","plvxt",Self.originalURL)
                credit("Drive icons","KGP (kgp-macPro)",Self.iconsURL)
                credit("MagicEFI Plus creator","kaoskinkae",Self.projectURL)
            }
        }.multilineTextAlignment(.center).font(.callout).padding(10)
    }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 7) {
                Text("MagicEFI Plus "+ReleaseCheck.installed).font(.system(size:12,weight:.bold)).lineLimit(1).minimumScaleFactor(0.85)
                Spacer()
                if busy || backingUp { ProgressView().controlSize(.small) }
                if !settings {
                    Button { refresh() } label: { Image(systemName:"arrow.clockwise") }.disabled(busy).help(tr("Refresh"))
                }
                Button {
                    settings.toggle(); if settings { loginStatus = SMAppService.mainApp.status }
                } label: { Image(systemName: settings ? "chevron.backward" : "gearshape") }
                .help(settings ? tr("Back to drives") : tr("Settings and credits"))
            }.buttonStyle(.borderless).padding(.horizontal,5)
            if updates.available {
                let done = updates.downloaded == updates.latestTag
                let failed = updates.downloadError == updates.latestTag
                Button { updates.offer() } label: {
                    HStack {
                        if updates.downloading { ProgressView().controlSize(.small) }
                        else { Image(systemName:done ? "checkmark.circle.fill" : "arrow.down.circle.fill") }
                        Text(tr(updates.downloading ? "Downloading…" : done ? "Install and relaunch" : failed ? "Download failed · Retry" : "Update available")+" · "+updates.latestTag)
                    }
                    .font(.callout.bold()).frame(maxWidth:.infinity).padding(.vertical,6)
                    .foregroundStyle(done ? Color.green : failed ? Color.orange : Color.accentColor)
                    .background(Color.accentColor.opacity(0.12),in:RoundedRectangle(cornerRadius:8))
                }.buttonStyle(.plain).disabled(updates.downloading || busy || backingUp || updates.checking)
            }
            if settings {
                ScrollView {
                    VStack(alignment:.leading, spacing:10) {
                        Picker(tr("Language"),selection:$language) {
                            Text(tr("Automatic")).tag("auto")
                            ForEach(Languages.codes.indices,id: \.self) { i in Text(Languages.names[i]).tag(Languages.codes[i]) }
                        }.pickerStyle(.menu)
                        Toggle(tr("Check for updates at launch"),isOn:$checkAtLaunch)
                            .onChange(of:checkAtLaunch) { enabled in if enabled {updates.check(); updates.checkLoaders()} else {updates.loaderTags.removeAll(); updates.resetLoaderDates()} }
                        Toggle(tr("Download ZIP automatically"),isOn:$autoDownloadZIP)
                            .disabled(!checkAtLaunch)
                            .onChange(of:autoDownloadZIP) { enabled in if enabled { updates.downloadIfEnabled() } }
                        HStack {
                            Button(tr("Check for updates")) {updates.check(); updates.checkLoaders(force:true)}.disabled(updates.checking)
                            Spacer()
                            if updates.checking { Text(tr("Checking…")) }
                            else if updates.failed { Text(tr("Check failed")).foregroundStyle(.orange) }
                            else if !updates.latestTag.isEmpty && !updates.available { Text(tr("Up to date")).foregroundStyle(.green) }
                        }.font(.caption)
                        Toggle(tr("Launch at login"), isOn: Binding(
                            get: { loginStatus == .enabled || loginStatus == .requiresApproval },
                            set: { changeLogin($0) }
                        ))
                        if loginStatus == .requiresApproval || !loginError.isEmpty {
                            Text(loginError.isEmpty ? tr("Approval required in System Settings.") : loginError)
                                .font(.caption).foregroundStyle(.orange).fixedSize(horizontal:false,vertical:true)
                            Button(tr("Open Login Items")) { SMAppService.openSystemSettingsLoginItems() }
                        }
                        Toggle(tr("Watch drive changes"),isOn:$watchDisks)
                            .onChange(of:watchDisks) { enabled in
                                if enabled { watcher.start(); refresh() } else { watcher.stop() }
                            }
                        Toggle(tr("Highlight boot EFI"),isOn:$highlightBoot)
                        if highlightBoot && !drives.contains(where:isBoot) && !busy {
                            Text(tr("Boot EFI unconfirmed")).font(.caption).foregroundStyle(.secondary)
                        }
                        Toggle(tr("Open Finder after mounting"),isOn:$openAfterMount)
                        Toggle(tr("Glass appearance"), isOn: $glassRows)
                        Toggle(tr("Show credits at launch"),isOn:$credits)
                        Toggle(tr("Show drive details"),isOn:$descriptions)
                            .disabled(busy)
                            .onChange(of:descriptions) { enabled in
                                if enabled { refresh() }
                            }
                        Text(tr("Hide details for faster scans. Saved icons are reused."))
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
                        Divider()
                        Link(destination:Self.profileURL) {
                            HStack(spacing:6) {
                                Text("kaoskinkae · GitHub")
                                Image(systemName:"arrow.up.right.square")
                            }
                            .font(.system(size:13,weight:.semibold))
                            .frame(maxWidth:.infinity,minHeight:32)
                            .background(Color.accentColor.opacity(0.10),in:RoundedRectangle(cornerRadius:8))
                            .overlay(RoundedRectangle(cornerRadius:8).stroke(Color.accentColor.opacity(0.55)))
                            .contentShape(Rectangle())
                        }.help(Self.profileURL.absoluteString)
                    }.toggleStyle(.switch).controlSize(.small).padding(.horizontal,4)
                about
                }.frame(height:min(630, (NSScreen.main?.visibleFrame.height ?? 760) - 160))
            } else {
                if !message.isEmpty { Text(tr(message)).font(.caption).foregroundStyle(.red) }
                if drives.isEmpty {
                    Text(busy ? tr("Scanning drives…") : tr("No EFI partitions found.")).padding()
                } else {
                    ScrollView {
                        VStack(spacing: 5) { ForEach(ordered) { d in row(d) } }
                    }.frame(height: ordered.prefix(6).reduce(CGFloat(-5)) { $0 + height($1) + 5 }).disabled(busy)
                }
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "© 2026 kaoskinkae").fontWeight(.semibold)
                    Text(tr("All rights reserved."))
                }
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                Spacer()
                Button { NSApp.terminate(nil) } label: {
                    Text(tr("Quit"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(nsColor: .systemRed))
                        .frame(minWidth: 68, minHeight: 28)
                        .background(Color.red.opacity(0.09), in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.red.opacity(0.85), lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(busy)
                .disabled(backingUp)
                .opacity(busy || backingUp ? 0.55 : 1)
            }.font(.caption).padding(.horizontal,4)
        }.padding(12).frame(width:350)
        .onReceive(NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification)) { event in
            // Native menus may discard the SwiftUI label's foreground style.
            guard let menu = event.object as? NSMenu,
                  let item = menu.item(withTitle: tr("Unmount EFI")), item.isEnabled else { return }
            item.attributedTitle = NSAttributedString(string: item.title,
                attributes: [.foregroundColor: NSColor.systemRed])
            item.image = NSImage(systemSymbolName: "eject.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(paletteColors: [.systemRed]))
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if settings { loginStatus = SMAppService.mainApp.status }
        }
        .onReceive(watcher.events.debounce(for:.milliseconds(220),scheduler:RunLoop.main)) { _ in
            if watchDisks { refresh() }
        }
        .onDisappear {
            Self.settingsReturn.close(inSettings: settings)
            watcher.stop()
        }
        .onAppear {
            settings = Self.settingsReturn.reopen()
            if settings { loginStatus = SMAppService.mainApp.status }
            if checkAtLaunch { updates.checkLoaders() }
            if watchDisks { watcher.start() }
            refresh()

        }
    }
}
// Silueta vectorial del banner de kaoskinkae.
struct MantaIcon {
    static let image: NSImage = {
        var p = Path()
        p.move(to: CGPoint(x: 420, y: 558))
        p.addQuadCurve(to: CGPoint(x: 386, y: 496), control: CGPoint(x: 438, y: 522))
        p.addCurve(to: CGPoint(x: 85, y: 113), control1: CGPoint(x: 182, y: 385), control2: CGPoint(x: 351, y: 251))
        p.addQuadCurve(to: CGPoint(x: 112, y: 103), control: CGPoint(x: 65, y: 101))
        p.addCurve(to: CGPoint(x: 892, y: 318), control1: CGPoint(x: 385, y: 128), control2: CGPoint(x: 481, y: 366))
        p.addCurve(to: CGPoint(x: 1156, y: 161), control1: CGPoint(x: 970, y: 309), control2: CGPoint(x: 958, y: 290))
        p.addCurve(to: CGPoint(x: 971, y: 386), control1: CGPoint(x: 979, y: 284), control2: CGPoint(x: 925, y: 303))
        p.addCurve(to: CGPoint(x: 1579, y: 781), control1: CGPoint(x: 1084, y: 561), control2: CGPoint(x: 1513, y: 565))
        p.addCurve(to: CGPoint(x: 929, y: 708), control1: CGPoint(x: 1290, y: 598), control2: CGPoint(x: 1250, y: 816))
        p.addQuadCurve(to: CGPoint(x: 751, y: 745), control: CGPoint(x: 809, y: 668))
        p.addQuadCurve(to: CGPoint(x: 592, y: 788), control: CGPoint(x: 669, y: 820))
        p.addCurve(to: CGPoint(x: 613, y: 742), control1: CGPoint(x: 556, y: 771), control2: CGPoint(x: 580, y: 739))
        p.addQuadCurve(to: CGPoint(x: 684, y: 720), control: CGPoint(x: 655, y: 746))
        p.addQuadCurve(to: CGPoint(x: 460, y: 607), control: CGPoint(x: 541, y: 718))
        p.addQuadCurve(to: CGPoint(x: 473, y: 691), control: CGPoint(x: 433, y: 637))
        p.addCurve(to: CGPoint(x: 401, y: 686), control1: CGPoint(x: 503, y: 754), control2: CGPoint(x: 432, y: 745))
        p.addQuadCurve(to: CGPoint(x: 391, y: 590), control: CGPoint(x: 380, y: 643))
        p.addQuadCurve(to: CGPoint(x: 420, y: 558), control: CGPoint(x: 397, y: 565))
        p.closeSubpath()
        let icon = NSImage(size: NSSize(width: 29, height: 16), flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.scaleBy(x: 0.018, y: 0.020)
            ctx.translateBy(x: -25, y: -50)
            ctx.setLineJoin(.round)
            ctx.setLineWidth(38)
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.setStrokeColor(NSColor.black.cgColor)
            ctx.addPath(p.cgPath)
            ctx.drawPath(using: .fillStroke)
            return true
        }
        icon.isTemplate = true
        return icon
    }()
}

private struct CreditManta: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0
    let atLaunch: Bool

    var body: some View {
        Group {
            if atLaunch && !reduceMotion && progress < 1 {
                Canvas { context, size in
                    context.withCGContext { Self.draw($0, size.width, progress) }
                }
            } else {
                Image(nsImage: NSApplication.shared.applicationIconImage).resizable().scaledToFit()
            }
        }
        .frame(width:104,height:104)
        .accessibilityHidden(true)
        .task(id: reduceMotion) {
            guard atLaunch, !reduceMotion else { progress = 1; return }
            // Allow the panel to appear before starting the one-shot animation.
            do { try await Task.sleep(nanoseconds: 450_000_000) } catch { return }
            var last = ProcessInfo.processInfo.systemUptime
            var elapsed = 0.0
            while progress < 1 && !Task.isCancelled {
                let now = ProcessInfo.processInfo.systemUptime
                // Avoid skipping the whole swim if login stalls the main thread.
                elapsed += min(now - last, 0.08)
                last = now
                let u = min(1, elapsed / 3.5)
                progress = u * u * (3 - 2 * u)
                if progress >= 1 { return }
                do { try await Task.sleep(nanoseconds: 33_333_333) } catch { return }
            }
        }
    }

    // Same vector artwork as Tools/Icon.swift, in top-left canvas coordinates.
    static func draw(_ c: CGContext, _ width: CGFloat, _ t: CGFloat) {
        let k = width / 1024
        c.scaleBy(x:k,y:k)
        let space = CGColorSpace(name:CGColorSpace.sRGB)!
        func color(_ n:Int, _ alpha:Double=1)->CGColor {
         CGColor(colorSpace:space,components:[CGFloat(n>>16)/255,CGFloat((n>>8)&255)/255,CGFloat(n&255)/255,alpha])!
        }
         func grad(_ colors:[CGColor],_ a:CGPoint,_ b:CGPoint){
         c.drawLinearGradient(CGGradient(colorsSpace:space,colors:colors as CFArray,locations:nil)!,start:a,end:b,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
         }
         let tile=CGPath(roundedRect:CGRect(x:100,y:100,width:824,height:824),cornerWidth:188,cornerHeight:188,transform:nil)
         c.saveGState()
         c.setShadow(offset:CGSize(width:0,height:-12*k),blur:20*k,color:color(0x001333,0.36))
         c.addPath(tile);c.fillPath();c.restoreGState()
         c.addPath(tile);c.clip()
         grad([color(0x047a9e),color(0x083b75),color(0x091644),color(0x190f48)],CGPoint(x:270,y:80),CGPoint(x:620,y:930))
         func glow(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ hex:Int,_ alpha:Double){
         let pt=CGPoint(x:x,y:y)
         c.drawRadialGradient(CGGradient(colorsSpace:space,colors:[color(hex,alpha),color(hex,0)] as CFArray,locations:nil)!,startCenter:pt,startRadius:0,endCenter:pt,endRadius:r,options:[])
         }
         glow(210,90,560,0x21fffb,0.58);glow(920,830,460,0x5c4aff,0.66)
         for i in 0...2 {
         let d=CGFloat(i)*47 + 36 * sin(t*10+CGFloat(i)) * sin(.pi*t)
         c.beginPath();c.move(to:CGPoint(x:30,y:610+d))
         c.addCurve(to:CGPoint(x:990,y:610-d),control1:CGPoint(x:480,y:1090+d),control2:CGPoint(x:660,y:480+d))
         c.addLine(to:CGPoint(x:1050,y:1050));c.addLine(to:CGPoint(x:0,y:1050));c.closePath()
         c.setFillColor(color(0x29bfff,0.09));c.fillPath()
         }
         c.addPath(tile);c.setStrokeColor(color(0xc0ffff,0.42));c.setLineWidth(10);c.strokePath()
         let travel = min(t / 0.8, 1)
         let displacement = t < 0.8 ? 800 - 1600 * travel : 0
         if t >= 0.8 {
             c.setAlpha(min(1,(t - 0.8) * 5))
             c.beginTransparencyLayer(auxiliaryInfo:nil)
         }
         let beat = sin(6 * .pi * t) * sin(.pi * t)
         let zoom = 1 - 0.35 * min(1, abs(displacement) / 550)
         c.translateBy(x:512 + displacement, y:505 - displacement * 0.88)
         c.scaleBy(x:zoom,y:zoom)
         c.scaleBy(x:0.476,y:0.64);c.translateBy(x:-825,y:-454)
                var p = Path()
                p.move(to: CGPoint(x: 420, y: 558))
                p.addQuadCurve(to: CGPoint(x: 386, y: 496), control: CGPoint(x: 438, y: 522))
                p.addCurve(to: CGPoint(x: 85 + 55 * beat, y: 113 - 115 * beat), control1: CGPoint(x: 182 + 55 * beat, y: 385 - 115 * beat), control2: CGPoint(x: 351 + 55 * beat, y: 251 - 115 * beat))
                p.addQuadCurve(to: CGPoint(x: 112 + 55 * beat, y: 103 - 115 * beat), control: CGPoint(x: 65 + 55 * beat, y: 101 - 115 * beat))
                p.addCurve(to: CGPoint(x: 892, y: 318), control1: CGPoint(x: 385 + 55 * beat, y: 128 - 115 * beat), control2: CGPoint(x: 481, y: 366))
                p.addCurve(to: CGPoint(x: 1156, y: 161), control1: CGPoint(x: 970, y: 309), control2: CGPoint(x: 958, y: 290))
                p.addCurve(to: CGPoint(x: 971, y: 386), control1: CGPoint(x: 979, y: 284), control2: CGPoint(x: 925, y: 303))
                p.addCurve(to: CGPoint(x: 1579 + 55 * beat, y: 781 - 115 * beat), control1: CGPoint(x: 1084, y: 561), control2: CGPoint(x: 1513 + 55 * beat, y: 565 - 115 * beat))
                p.addCurve(to: CGPoint(x: 929, y: 708), control1: CGPoint(x: 1290 + 55 * beat, y: 598 - 115 * beat), control2: CGPoint(x: 1250, y: 816))
                p.addQuadCurve(to: CGPoint(x: 751, y: 745), control: CGPoint(x: 809, y: 668))
                p.addQuadCurve(to: CGPoint(x: 592, y: 788), control: CGPoint(x: 669, y: 820))
                p.addCurve(to: CGPoint(x: 613, y: 742), control1: CGPoint(x: 556, y: 771), control2: CGPoint(x: 580, y: 739))
                p.addQuadCurve(to: CGPoint(x: 684, y: 720), control: CGPoint(x: 655, y: 746))
                p.addQuadCurve(to: CGPoint(x: 460, y: 607), control: CGPoint(x: 541, y: 718))
                p.addQuadCurve(to: CGPoint(x: 473, y: 691), control: CGPoint(x: 433, y: 637))
                p.addCurve(to: CGPoint(x: 401, y: 686), control1: CGPoint(x: 503, y: 754), control2: CGPoint(x: 432, y: 745))
                p.addQuadCurve(to: CGPoint(x: 391, y: 590), control: CGPoint(x: 380, y: 643))
                p.addQuadCurve(to: CGPoint(x: 420, y: 558), control: CGPoint(x: 397, y: 565))
                p.closeSubpath()
         c.setLineCap(.round); c.setLineJoin(.round)
         c.saveGState()
         c.setShadow(offset:CGSize(width:0,height:-18*k),blur:22*k,color:color(0x020632,0.8))
         c.addPath(p.cgPath);c.setFillColor(color(0x65fff8));c.fillPath()
         c.restoreGState()
         c.saveGState();c.addPath(p.cgPath);c.clip()
         grad([color(0xffffff),color(0x9ffff6),color(0x12e6e5),color(0x3384ff)],CGPoint(x:500,y:160),CGPoint(x:900,y:830))
         glow(460,575,400,0xf1ffed,0.9)
         c.move(to:CGPoint(x:80,y:100));c.addCurve(to:CGPoint(x:720,y:390),control1:CGPoint(x:400,y:140),control2:CGPoint(x:210,y:480))
         c.addQuadCurve(to:CGPoint(x:430,y:580),control:CGPoint(x:535,y:430))
         c.addLine(to:CGPoint(x:80,y:100));c.setFillColor(color(0x016cc1,0.36));c.fillPath()
         c.move(to:CGPoint(x:708,y:726));c.addCurve(to:CGPoint(x:1580,y:785),control1:CGPoint(x:830,y:438),control2:CGPoint(x:1280,y:756))
         c.addLine(to:CGPoint(x:1580,y:900));c.addLine(to:CGPoint(x:700,y:800));c.setFillColor(color(0x0752be,0.48));c.fillPath()
         do {
         c.setLineWidth(13); c.setStrokeColor(color(0xf5ffff,0.85))
         c.move(to:CGPoint(x:194,y:141));c.addCurve(to:CGPoint(x:495,y:333),control1:CGPoint(x:371,y:223),control2:CGPoint(x:280,y:301));c.strokePath()
         c.move(to:CGPoint(x:722,y:657));c.addCurve(to:CGPoint(x:1310,y:636),control1:CGPoint(x:905,y:422),control2:CGPoint(x:1070,y:600));c.strokePath()
         for (x,y) in [(491,332),(731,649),(570,355),(624,358),(805,540),(856,496)] {
         c.fillEllipse(in:CGRect(x:x-12,y:y-12,width:24,height:24))
         }
         }
         c.restoreGState()
         c.setLineWidth(10);c.setStrokeColor(color(0xd8ffff));c.addPath(p.cgPath);c.strokePath()
         for (x,y) in [(413,583),(723,724)] { c.setFillColor(color(0x003157));c.fillEllipse(in:CGRect(x:x-17,y:y-20,width:34,height:40)) }
        if t >= 0.8 { c.endTransparencyLayer() }
    }
}

@MainActor
private final class LaunchCredits: NSObject, NSApplicationDelegate {
    private var panel: NSPanel?

    static func isLoginLaunch(_ event: NSAppleEventDescriptor?) -> Bool {
        guard let event, event.eventClass == AEEventClass(kCoreEventClass),
              event.eventID == AEEventID(kAEOpenApplication) else { return false }
        let login = AEKeyword(keyAELaunchedAsLogInItem)
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == login
            || event.paramDescriptor(forKeyword: login)?.booleanValue == true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of:"--updated"), i + 1 < args.count,
           let id = UUID(uuidString:args[i+1]) {
            let stage = Bundle.main.bundleURL.deletingLastPathComponent()
                .appendingPathComponent(".MagicEFIPlus-" + id.uuidString)
            try? Data().write(to:stage.appendingPathComponent("ready"),options:.withoutOverwriting)
        }
        let defaults = UserDefaults.standard
        defaults.register(defaults: ["showCredits": true])
        guard Self.isLoginLaunch(NSAppleEventManager.shared().currentAppleEvent),
              defaults.bool(forKey: "showCredits") else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 7) { [weak self] in
            self?.showIfEnabled()
        }
    }

    private func showIfEnabled() {
        guard UserDefaults.standard.bool(forKey: "showCredits"), panel == nil else { return }
        let window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.moveToActiveSpace, .transient]
        let view = NSHostingView(rootView: DesktopCredits { [weak self] in self?.dismiss() })
        window.contentView = view
        window.setContentSize(view.fittingSize)
        window.center()
        panel = window
        window.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in self?.dismiss() }
    }

    private func dismiss() {
        panel?.close()
        panel = nil
    }
}

private struct DesktopCredits: View {
    @AppStorage("language") var language = "auto"
    let dismiss: () -> Void
    var body: some View {
        VStack(spacing: 10) {
            CreditManta(atLaunch: true)
            Text("MagicEFI Plus").font(.title2.bold())
            Text(ReleaseCheck.installed).font(.caption).foregroundStyle(.secondary)
            Divider()
            credit("Original MagicEFI creator", "plvxt")
            credit("Drive icons", "KGP (kgp-macPro)")
            credit("MagicEFI Plus creator", "kaoskinkae")
            Text("© 2026 kaoskinkae").font(.caption).foregroundStyle(.secondary)
        }
        .padding(22).frame(width: 380)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
        .overlay(alignment: .topTrailing) {
            Button(action: dismiss) { Image(systemName: "xmark.circle.fill").font(.title3) }
                .buttonStyle(.plain).accessibilityLabel(Text(NSLocalizedString("Close", comment: ""))).padding(14)
        }
        .contentShape(Rectangle()).onTapGesture(perform: dismiss)
    }

    private func credit(_ key: String, _ name: String) -> some View {
        HStack {
            Text(Languages.value(key, language)).foregroundStyle(.secondary)
            Spacer(minLength: 6)
            Text(name).fontWeight(.semibold)
        }.font(.system(size: 12)).lineLimit(1).minimumScaleFactor(0.75)
    }
}

@main struct MagicEFIPlus: App {
    @NSApplicationDelegateAdaptor(LaunchCredits.self) private var launchCredits
    init() {
        if CommandLine.arguments.contains("--enable-login") || CommandLine.arguments.contains("--login-status") {
            let service = SMAppService.mainApp
            if CommandLine.arguments.contains("--enable-login"), service.status != .enabled, service.status != .requiresApproval {
                do { try service.register() } catch { print(error.localizedDescription) }
            }
            switch service.status {
            case .enabled: print("enabled")
            case .requiresApproval: print("requiresApproval")
            case .notFound: print("notFound")
            default: print("notRegistered")
            }
            exit(0)
        }
        if CommandLine.arguments.contains("--preview-rows") {
            let view = MainView()
            let samples = [("HFSPlus-silver","HFS+"),("macOS-teal","macOS Tahoe"),("Windows-11-blue","Windows · NTFS"),("macOS-green","macOS Tahoe · active"),("exFAT-orange","exFAT")]
            let renderer = ImageRenderer(content: VStack(spacing:5) {
                ForEach(samples.indices, id: \.self) { i in
                    view.row(Drive(id:"disk\(i)s1",model:"Sample drive \(i+1)",mount:"",uuid:"",external:false,kind:samples[i].0,label:samples[i].1))
                }
            }.frame(width:326).padding(12).background(Color.white).environment(\.colorScheme,.light))
            renderer.scale = 2
            guard let cg = renderer.cgImage, let data = NSBitmapImageRep(cgImage:cg).representation(using:.png,properties:[:]) else {exit(1)}
            FileHandle.standardOutput.write(data)
            exit(0)
        }
        if CommandLine.arguments.contains("--test-loader-updates") {
            guard LoaderRelease.oc.newer("1.0.10",than:["OpenCore 1.0.8"]),
                  !LoaderRelease.oc.newer("1.0.8",than:["OpenCore 1.0.8"]),
                  !LoaderRelease.oc.newer("1.0.9-beta",than:["OpenCore 1.0.8"]),
                  !LoaderRelease.oc.newer("1.0.9",than:["OpenCore"]),
                  LoaderRelease.clover.newer("5176",than:["Clover r5175"]),
                  !LoaderRelease.clover.newer("5176",than:["Clover r5176"]),
                  !LoaderRelease.clover.newer("5176",than:["Clover r5177"]) else {exit(1)}
            Task {
                do {
                    for loader in LoaderRelease.allCases {print(loader.rawValue,try await loader.fetch())}
                    exit(0)
                } catch {print(error);exit(1)}
            }
            RunLoop.main.run()
        }
        if CommandLine.arguments.contains("--test-release") || CommandLine.arguments.contains("--test-versions") {
            let fixtures = #"[{"tag_name":"v1.0.0","draft":false,"prerelease":false},{"tag_name":"v1.1.0","draft":false,"prerelease":false,"body":"Changes"},{"tag_name":"v1.2.0","draft":true,"prerelease":false},{"tag_name":"v2.0.0","draft":false,"prerelease":true}]"#
            guard let releases = try? JSONDecoder().decode([ReleaseCheck.Release].self,from:Data(fixtures.utf8)),
                  ReleaseCheck.stableRelease(releases)?.body == "Changes",
                  ReleaseCheck.rank(ReleaseCheck.installed) != nil,
                  ReleaseCheck.newer("v0.8.17",than:"0.8.16"),
                  ReleaseCheck.newer("1.10.0",than:"1.9.9"),
                  !ReleaseCheck.newer(ReleaseCheck.installed),
                  !ReleaseCheck.newer("v1.0.0",than:"2.0.0"),
                  !ReleaseCheck.newer("v2.0.0-beta",than:"1.0.0"),
                  !ReleaseCheck.newer("invalid") else {exit(1)}
            if CommandLine.arguments.contains("--test-versions") { exit(0) }
            Task {
                do {
                    let tag = try await ReleaseCheck.fetch().tag_name
                    print(ReleaseCheck.installed,tag,ReleaseCheck.newer(tag))
                    exit(0)
                } catch {print(error);exit(1)}
            }
            RunLoop.main.run()
        }
        if CommandLine.arguments.contains("--check-locales") {
            guard let reference = Languages.bundles[Languages.index("en")]?.url(forResource:"Localizable",withExtension:"strings"),
                  let english = NSDictionary(contentsOf:reference), english.count >= 62 else { exit(1) }
            for code in Languages.codes {
                let b = Languages.bundles[Languages.index(code)]
                guard let url = b?.url(forResource:"Localizable",withExtension:"strings"),
                      let t = NSDictionary(contentsOf:url), t.count == english.count, english.allKeys.allSatisfy({ t[$0] != nil }) else {print("Missing",code);exit(1)}
                print(code,Languages.value("Language",code),Languages.value("MagicEFI Plus creator",code))
            }
            let sample = "01234567-89AB-CDEF-0123-456789ABCDEF"
            guard BootSource.extract("HD(1,GPT,"+sample+",0x28,0xFF)") == sample, BootSource.extract("unknown") == nil else {exit(1)}
            print("Boot EFI path available:",BootSource.read() != nil)
            exit(0)
        }
        if CommandLine.arguments.contains("--check-icon") {
            guard let data = MantaIcon.image.tiffRepresentation, let rep = NSBitmapImageRep(data: data),
                  let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
            FileHandle.standardOutput.write(png)
            exit(0)
        }
        if CommandLine.arguments.contains("--test-menu") {
            let start = ContinuousClock.Instant.now
            var state = SettingsReturn()
            for ms in [0, 9999, 10000, 10001] {
                state.close(inSettings: true, at: start)
                guard state.reopen(at: start.advanced(by: .milliseconds(ms))) == (ms < 10000) else { exit(1) }
            }
            let event = NSAppleEventDescriptor(eventClass: AEEventClass(kCoreEventClass), eventID: AEEventID(kAEOpenApplication), targetDescriptor:nil, returnID: -1, transactionID:0)
            guard !LaunchCredits.isLoginLaunch(nil), !LaunchCredits.isLoginLaunch(event) else { exit(1) }
            event.setParam(NSAppleEventDescriptor(enumCode: AEKeyword(keyAELaunchedAsLogInItem)), forKeyword: AEKeyword(keyAEPropData))
            var drive = Drive(id:"sample",model:"USB",mount:"",uuid:"",external:true,transport:"Thunderbolt")
            guard LaunchCredits.isLoginLaunch(event), !drive.isUSB else { exit(1) }
            drive.transport = " usb "
            guard drive.isUSB else { exit(1) }
            print("PASS: Settings timeout, login event, USB transport")
            exit(0)
        }
        if CommandLine.arguments.contains("--test-windows") {
            func icon(_ detail: Disks.Info, recovery: Bool = true, id: String = "disk47s3") -> String {
                var layout: [Disks.Info] = [["Content":"EFI"], ["Content":"Microsoft Reserved"],
                    ["Content":"Microsoft Basic Data", "DeviceIdentifier":id, "Size":999300000000, "VolumeName":"Windows"]]
                if recovery { layout.append(["Content":"Windows Recovery"]) }
                return Disks.identify(layout, [], nil) { $0 == id ? detail : [:] }.0
            }
            guard icon(["FilesystemType":"UFSD_NTFS"]) == "Windows-11-blue",
                  icon(["FilesystemType":"ufsd", "FilesystemName":"UFSD_NTFS"], id:"disk82s7") == "Windows-11-blue",
                  icon(["FilesystemPersonality":"UFSD_NTFS"]) == "Windows-11-blue",
                  icon(["FilesystemType":"ntfs"]) == "Windows-11-blue",
                  icon(["FilesystemType":"UFSD_NTFS"], recovery:false) == "NTFS-blue",
                  icon(["FilesystemType":"ntfs"], recovery:false) == "NTFS-blue",
                  icon(["FilesystemType":"exfat"]) == "exFAT-orange" else { exit(1) }
            print("PASS: Windows GPT, alternate identifiers, native and UFSD NTFS, data drives and exFAT")
            exit(0)
        }
        if CommandLine.arguments.contains("--test-compact-icons") {
            let suite = "MagicEFIPlus.tests." + UUID().uuidString
            guard let cache = UserDefaults(suiteName:suite) else { exit(1) }
            do {
                let linux = Disks.identify([["Content":"Linux Filesystem","DeviceIdentifier":"fixture"]],[],nil)
                guard linux.0 == "Tux-orange", Bundle.main.url(forResource:linux.0,withExtension:"png") != nil else {exit(1)}
                let cold = try Disks.scan(descriptions:false, iconCache:cache)
                for d in cold where d.icon.hasPrefix("macOS-") && !d.uuid.isEmpty {
                    cache.set("APFS-blue",forKey:"driveIcon."+d.uuid)
                }
                let warm = try Disks.scan(descriptions:false, iconCache:cache)
                let detailed = try Disks.scan(descriptions:true, iconCache:cache)
                cache.removePersistentDomain(forName:suite)
                guard !cold.isEmpty, cold.count == detailed.count, cold.count == warm.count else { exit(1) }
                for d in detailed {
                    guard let a = cold.first(where: { $0.id == d.id }),
                          let b = warm.first(where: { $0.id == d.id }),
                          a.icon == d.icon, b.icon == d.icon,
                          a.label == d.label,
                          Bundle.main.url(forResource:a.icon,withExtension:"png") != nil else { exit(1) }
                    print(a.model, a.icon, b.icon, d.icon, d.label, d.space.count)
                }
                exit(0)
            } catch { cache.removePersistentDomain(forName:suite); print(error); exit(1) }
        }
        if CommandLine.arguments.contains("--scan") {
            do {
                print(architecture)
                for d in try Disks.scan(descriptions: !CommandLine.arguments.contains("--compact")) { print(d.id,d.model,d.label,d.icon,!d.uuid.isEmpty,d.mounted,Bundle.main.path(forResource:d.icon,ofType:"png") != nil) }
                exit(0)
            } catch {print(error);exit(1)}
        }
        Task { @MainActor in Updates.shared.start() }
    }
    var body: some Scene {
        MenuBarExtra {
            MainView()
        } label: {
            Image(nsImage: MantaIcon.image).accessibilityLabel("MagicEFI Plus")
        }.menuBarExtraStyle(.window)
    }
}
