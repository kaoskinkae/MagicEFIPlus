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

struct EFIHistory {
    enum Action: String, Codable {
        case mount = "Mounted"
        case readOnly = "Mounted read-only"
        case unmount = "Unmounted"
    }
    struct Entry: Codable {
        let date: Date
        let action: Action
    }
    let defaults: UserDefaults
    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }
    func entries(_ uuid: UUID) -> [Entry] {
        guard let data = defaults.data(forKey: "efiHistory." + uuid.uuidString) else { return [] }
        return (try? PropertyListDecoder().decode([Entry].self, from: data)) ?? []
    }
    func record(_ uuid: UUID, _ action: Action) {
        let recent = [Entry(date: Date(), action: action)] + entries(uuid).prefix(99)
        if let data = try? PropertyListEncoder().encode(Array(recent)) {
            defaults.set(data, forKey: "efiHistory." + uuid.uuidString)
        }
    }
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
    static func spotlightBlockedUnmount(_ reason:String) -> Bool {
        let line = reason.lowercased().components(separatedBy:"dissenter parent").first ?? ""
        return line.contains("failed to unmount") && line.contains("dissented by pid") &&
            line.range(of:#"/(mds_stores|mds|mdworker|mdworker_shared)\)"#,options:.regularExpression) != nil
    }

    static func run(_ args: [String], admin: Bool = false) throws -> Data {
        if admin { return try privileged("/usr/sbin/diskutil " + args.joined(separator:" ")) }
        return try execute(args,admin:false)
    }
    private static func privileged(_ command:String) throws -> Data {
        // Pass the script as data, never interpolate a volume name into AppleScript.
        try execute(["-e","on run argv","-e","do shell script (item 1 of argv) with administrator privileges","-e","end run",command],admin:true)
    }
    private static func execute(_ args:[String], admin:Bool) throws -> Data {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: admin ? "/usr/bin/osascript" : "/usr/sbin/diskutil")
        p.arguments = args
        p.standardOutput = pipe
        p.standardError = admin ? pipe : FileHandle.nullDevice
        try p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else {
            if admin && String(decoding:data,as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines).hasSuffix("(-128)") {
                throw CancellationError()
            }
            let reason = String(decoding:data.prefix(500),as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)
            throw DiskError(admin && !reason.isEmpty ? reason : "The disk operation failed or was canceled.")
        }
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
                let mount = (details?[kDADiskDescriptionVolumePathKey] as? URL)?.path
                    ?? extra?["MountPoint"] as? String ?? part["MountPoint"] as? String ?? ""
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
    static func protectedMount(_ drive:Drive) throws -> String {
        guard drive.id.wholeMatch(of:#/disk[0-9]+s[0-9]+/#) != nil,
              let uuid = UUID(uuidString:drive.uuid), !drive.mounted else {
            throw DiskError("The drive changed or has no UUID. Refresh the list.")
        }
        // Verify the live partition both before mounting and before changing Spotlight.
        return #"""
        disk=/dev/\#(drive.id)
        field() { /usr/bin/plutil -extract "$1" raw -o - -; }
        matches() {
            [ "$(printf '%s' "$info" | field DiskUUID | /usr/bin/tr a-f A-F)" = "\#(uuid.uuidString)" ] &&
            [ "$(printf '%s' "$info" | field Content)" = EFI ]
        }
        info=$(/usr/sbin/diskutil info -plist "$disk") && matches || exit 1
        /usr/sbin/diskutil mount "$disk" || exit 1
        protect() {
            info=$(/usr/sbin/diskutil info -plist "$disk") && matches || return 1
            path=$(printf '%s' "$info" | field MountPoint) || return 1
            case "$path" in /Volumes/?*) ;; *) return 1 ;; esac
            info=$(/usr/sbin/diskutil info -plist "$path") && matches || return 1
            [ "$(printf '%s' "$info" | field DeviceNode)" = "$disk" ] || return 1
            [ "$(printf '%s' "$info" | field MountPoint)" = "$path" ] || return 1
            /usr/bin/mdutil -d "$path"
        }
        protect || echo MAGIC_EFI_SPOTLIGHT_FAILED
        """#
    }
    static func toggle(_ d:Drive, readOnly:Bool, protect:Bool) throws {
        let current = try validated(d)
        let uuid = UUID(uuidString: current.uuid)
        if current.mounted {
            // Target only the selected partition. Never force or eject the whole drive.
            _ = try run(["unmount",current.id],admin:true)
            let result = try info(["info","-plist",current.id])
            guard (result["MountPoint"] as? String ?? "").isEmpty else {
                throw DiskError("The disk operation failed or was canceled.")
            }
        } else if protect && !readOnly {
            let result = try privileged(protectedMount(current))
            if String(decoding:result,as:UTF8.self).contains("MAGIC_EFI_SPOTLIGHT_FAILED") {
                // Mount succeeded even though the indexing exclusion failed.
                if let uuid { EFIHistory().record(uuid, .mount) }
                throw DiskError("Mounted without Spotlight protection")
            }
        } else {
            _ = try run(readOnly ? ["mount","readOnly",current.id] : ["mount",current.id],admin:true)
        }
        if let uuid {
            EFIHistory().record(uuid, current.mounted ? .unmount : (readOnly ? .readOnly : .mount))
        }
    }
}
import CryptoKit

enum DirectUpdate {
    struct Asset: Decodable {
        let name: String
        let size: Int
        let digest: String?
        func build(for tag:String) -> Int? {
            guard let m = name.wholeMatch(of:#/MagicEFIPlus-([0-9]+\.[0-9]+\.[0-9]+)-build([0-9]+)-Universal\.zip/#),
                  m.1 == tag.drop(while: { $0 == "v" }), let n = Int(m.2), n > 0 else { return nil }
            return n
        }
    }
    static func save(_ tag:String, asset:Asset, in folder:URL) async throws -> (URL,String) {
        guard ReleaseCheck.rank(tag) != nil, asset.build(for:tag) != nil,
              (1...268435456).contains(asset.size), let digest = asset.digest else {
            throw URLError(.cannotParseResponse)
        }
        let repo = "kaoskinkae/MagicEFIPlus"
        let session = URLSession(configuration:.ephemeral)
        defer { session.invalidateAndCancel() }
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
    static let installed = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.8.25"
    static let build = Int(Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String ?? "") ?? 0
    static let display = installed + " (" + String(build) + ")"
    struct Release: Decodable {
        let tag_name: String
        let draft: Bool
        let prerelease: Bool
        let body: String?
        let assets: [DirectUpdate.Asset]?
        var package: DirectUpdate.Asset? {
            assets?.filter { $0.build(for:tag_name) != nil && $0.digest?.hasPrefix("sha256:") == true }
                .max { ($0.build(for:tag_name) ?? 0) < ($1.build(for:tag_name) ?? 0) }
        }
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
    static func isUpgrade(_ tag:String, _ number:Int, from version:String = installed, buildNumber:Int = build) -> Bool {
        guard let remote = rank(tag), let local = rank(version), number > 0 else { return false }
        return local == remote ? number > buildNumber : local.lexicographicallyPrecedes(remote)
    }
    static func fetch() async throws -> Release {
        let items = try await history()
        guard let release = items.first, release.package != nil else { throw URLError(.cannotParseResponse) }
        return release
    }
    static func history() async throws -> [Release] {
        let url = URL(string:"https://api.github.com/repos/kaoskinkae/MagicEFIPlus/releases?per_page=100")!
        var request = URLRequest(url:url,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:10)
        request.setValue("MagicEFIPlus",forHTTPHeaderField:"User-Agent")
        let session = URLSession(configuration:.ephemeral)
        defer { session.invalidateAndCancel() }
        let (data,response) = try await session.data(for:request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {throw URLError(.badServerResponse)}
        let items = try JSONDecoder().decode([Release].self,from:data)
        return stableHistory(items)
    }
    static func stableHistory(_ items:[Release]) -> [Release] {
        items.filter { !$0.draft && !$0.prerelease && rank($0.tag_name) != nil }
            .sorted { rank($1.tag_name)!.lexicographicallyPrecedes(rank($0.tag_name)!) }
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
    private var package: DirectUpdate.Asset?
    var latestBuild: Int { package?.build(for:latestTag) ?? 0 }
    var latestDisplay: String { latestTag + " (" + String(latestBuild) + ")" }
    var available: Bool { ReleaseCheck.isUpgrade(latestTag,latestBuild) }
    @Published var downloading = false
    @Published private(set) var awaitingInstall = false
    @Published var downloadError = ""
    private var verifiedFile: URL?
    private func download(_ tag:String) {
        guard available, tag == latestTag, let package, !downloading else { return }
        downloading = true
        downloadError = ""
        Task {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("MagicEFIPlus-" + UUID().uuidString)
            do {
                try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
                let (file,_) = try await DirectUpdate.save(tag,asset:package,in:folder)
                verifiedFile = file
                awaitingInstall = true
                downloading = false
                finishIfReady()
            } catch {
                try? FileManager.default.removeItem(at:folder)
                downloading = false
                downloadError = tag
                approvedTag = nil
                NSApp.activate(ignoringOtherApps:true)
                NSAlert(error:error).runModal()
            }
        }
    }
    private var automatic: Bool { UserDefaults.standard.object(forKey:"checkAtLaunch") as? Bool ?? true }
    private var retry: Task<Void,Never>?
    // Run only on explicit request, while the menu has no pending disk operations.
    private func install(_ file:URL) {
        let fm = FileManager.default
        let app = Bundle.main.bundleURL
        let parent = app.deletingLastPathComponent()
        let stage = parent.appendingPathComponent(".MagicEFIPlus-" + UUID().uuidString)
        do {
            guard available, !checking, !downloading, let digest = package?.digest,
                  app.pathExtension == "app", fm.isWritableFile(atPath:parent.path)
            else { throw CocoaError(.fileWriteNoPermission) }
            try fm.createDirectory(at:stage,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
            let zip = stage.appendingPathComponent("update.zip")
            let data = try Data(contentsOf:file)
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
            test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist")" = "$4"
            test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")" = MagicEFIPlus
            test -x "$app/Contents/MacOS/MagicEFIPlus"
            /usr/bin/codesign --verify --deep --strict "$app"
            """#, "verify", stage.path, Bundle.main.bundleIdentifier ?? "", version, String(latestBuild)]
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
            try? fm.removeItem(at:file.deletingLastPathComponent())
            NSApp.terminate(nil)
        } catch {
            try? fm.removeItem(at:stage)
            try? fm.removeItem(at:file.deletingLastPathComponent())
            awaitingInstall = false
            downloadError = latestTag
            NSApp.activate(ignoringOtherApps:true)
            NSAlert(error:error).runModal()
        }
    }
    private var timer: Timer?
    private var lastAttempt: Date?
    private var deferredID: String {
        get { UserDefaults.standard.string(forKey:"deferredRelease") ?? "" }
        set { UserDefaults.standard.set(newValue,forKey:"deferredRelease") }
    }
    private var deferredUntil: Date {
        get { UserDefaults.standard.object(forKey:"deferredUntil") as? Date ?? .distantPast }
        set { UserDefaults.standard.set(newValue,forKey:"deferredUntil") }
    }
    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval:900, repeats:true) { _ in
            Task { @MainActor in self.checkIfDue() }
        }
        checkIfDue()
        if automatic { checkLoaders() }
    }
    func checkIfDue() {
        guard automatic, Date().timeIntervalSince(lastAttempt ?? .distantPast) >= 60 else { return }
        check(retries:2,scheduled:true)
    }
    func check(retries:Int = 0, scheduled:Bool = false) {
        guard !checking, !presenting, !downloading, approvedTag == nil else {return}
        retry?.cancel()
        lastAttempt = Date()
        checking = true
        failed = false
        Task {
            do {
                let items = try await ReleaseCheck.history()
                guard let release = items.first, release.package != nil else { throw URLError(.cannotParseResponse) }
                checking = false
                guard !scheduled || automatic else { return }
                package = release.package
                latestTag = release.tag_name
                history = items
                UserDefaults.standard.set(Date(),forKey:"lastSuccessfulUpdateCheck")
                if available {
                    let prefs = UserDefaults.standard
                    if scheduled {
                        guard prefs.string(forKey:"skippedRelease") != latestDisplay,
                              deferredID != latestDisplay || Date() >= deferredUntil else { return }
                        if prefs.bool(forKey:"installFutureUpdates") && downloadError != latestTag {
                            approvedTag = latestTag
                            download(latestTag)
                            return
                        }
                    }
                    offer()
                } else if !scheduled {
                    showHistory()
                }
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
    private var history = [ReleaseCheck.Release]()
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
    private func bulletNotes(_ item:ReleaseCheck.Release) -> String {
        let spanish = Languages.index(UserDefaults.standard.string(forKey:"language") ?? "auto") == Languages.index("es")
        let changes:[String]
        switch (item.tag_name,item.package?.build(for:item.tag_name)) {
        case ("v0.8.25",41):
            changes = spanish ? ["Haz clic derecho en el disco para ver el historial de esta EFI.", "Se guardan en el Mac los últimos 100 montajes, montajes en solo lectura y desmontajes con fecha y hora."] :
                ["Right-click a drive to view its EFI mount history.", "The last 100 mounts, read-only mounts and unmounts are saved locally with dates and times."]
        case ("v0.8.24",40):
            changes = spanish ? ["El aviso identifica la EFI que Spotlight está usando.", "Puedes reintentar el desmontaje sin forzarlo o dejar la EFI montada."] :
                ["The alert identifies the EFI in use by Spotlight.", "Retry a normal unmount or leave the EFI mounted."]
        case ("v0.8.23",39):
            changes = spanish ? ["Detección de OpenCore 1.0.9 X64 RELEASE oficial.", "Aviso naranja en la EFI montada si existe una versión estable más reciente. Sin descargas de OpenCore."] :
                ["Recognizes the official OpenCore 1.0.9 X64 RELEASE binary.", "Orange notice on mounted EFIs when a newer stable version is available. No OpenCore downloads."]
        case ("v0.8.22",38):
            changes = spanish ? ["Nueva ventana con historial de versiones y novedades.", "Puedes omitir esta versión, aplazar el aviso 24 horas o instalar ahora.", "Instalación automática opcional para futuras actualizaciones."] :
                ["New update window with release history.", "Skip this build, get a reminder in 24 hours or install now.", "Optional automatic installation for future updates."]
        case ("v0.8.21",37):
            changes = spanish ? ["Protección opcional frente a Spotlight en las EFI que montes con escritura.", "Historial de novedades por versión en Ajustes y en el aviso de actualización."] :
                ["Optional Spotlight protection for writable EFI mounts.", "Release history grouped by version in Settings and update alerts."]
        case ("v0.8.20",36):
            changes = spanish ? ["Actualización automática tras confirmar, sin gestionar el ZIP.", "Botón rojo para desmontar la EFI junto a Finder.", "Pulsa la manta en Ajustes para ver los créditos animados."] :
                ["Automatic installation after approval, with no ZIP to manage.", "Red EFI unmount button beside Finder.", "Click the manta in Settings to replay the animated credits."]
        case ("v0.8.19",35):
            changes = spanish ? ["El aviso muestra las versiones y sus compilaciones.", "Se detectan nuevas compilaciones de la misma versión."] :
                ["The update window shows versions and build numbers.", "New builds of the same version are detected."]
        case ("v0.8.18",34):
            changes = spanish ? ["Nueva manta en la aplicación y la barra de menús.", "Puedes revisar los cambios y elegir cuándo actualizar."] :
                ["New manta icon in the app and menu bar.", "Review changes and choose when to update."]
        case ("v0.8.17",32):
            changes = spanish ? ["El disco activo de macOS conserva su icono verde al abrir y actualizar la lista."] :
                ["The active macOS drive keeps its green icon during refresh."]
        default:
            changes = (item.body ?? "").components(separatedBy:.newlines).compactMap { line in
                var clean = line.trimmingCharacters(in:.whitespaces).replacingOccurrences(of:"**",with:"")
                for prefix in ["- ","* ","• ","### ","## ","# "] where clean.hasPrefix(prefix) {
                    clean.removeFirst(prefix.count)
                    break
                }
                return clean.isEmpty ? nil : clean
            }
        }
        return changes.isEmpty ? localized("No release notes") : changes.map { "• " + $0 }.joined(separator:"\n")
    }
    func offer() {
        guard available else { return }
        showHistory()
    }

    private func showHistory() {
        guard !presenting, approvedTag == nil, !checking, !downloading else { return }
        presenting = true
        defer { presenting = false }
        let tag = latestTag
        let entries = history.map { item in
            UpdateEntry(version:String(item.tag_name.drop(while: { $0 == "v" })),
                        changes:bulletNotes(item).components(separatedBy:"\n"))
        }
        let panel = UpdatePanel()
        let choice = panel.show(UpdateContent(entries:entries,installed:ReleaseCheck.display,
                                             latest:latestDisplay,available:available))
        guard available, tag == latestTag else { return }
        let prefs = UserDefaults.standard
        if choice == .skip {
            prefs.set(latestDisplay, forKey:"skippedRelease")
        } else if choice == .install {
            prefs.removeObject(forKey:"skippedRelease")
            approvedTag = tag
            download(tag)
        } else {
            prefs.removeObject(forKey:"skippedRelease")
            deferredID = latestDisplay
            deferredUntil = Date().addingTimeInterval(86400)
        }
    }
    private func finishIfReady() {
        guard approvedTag == latestTag, let file = verifiedFile, !downloading,
              diskOperations == 0, !checking else { return }
        verifiedFile = nil
        install(file)
        approvedTag = nil
    }
}

private struct UpdateEntry {
    let version:String
    let changes:[String]
}

private enum UpdateChoice { case skip, later, install }

@MainActor private final class UpdatePanel: NSObject, NSWindowDelegate {
    private var choice = UpdateChoice.later
    func windowWillClose(_ notification:Notification) { NSApp.stopModal() }

    func show(_ content:UpdateContent) -> UpdateChoice {
        let window = NSWindow(contentRect:NSRect(x:0,y:0,width:600,height:660),
                              styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.title = "MagicEFI Plus"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        var view = content
        view.choose = { [weak self] value in
            self?.choice = value
            NSApp.stopModal()
        }
        let host = NSHostingView(rootView:view)
        host.sizingOptions = []
        window.contentView = host
        window.contentMinSize = NSSize(width:560,height:350)
        window.setContentSize(NSSize(width:600,height:min(660,(NSScreen.main?.visibleFrame.height ?? 740)-64)))
        window.center()
        window.level = .floating
        LaunchCredits.current?.dismiss()
        NSApp.activate(ignoringOtherApps:true)
        window.makeKeyAndOrderFront(nil)
        NSApp.runModal(for:window)
        window.delegate = nil
        window.orderOut(nil)
        return choice
    }
}

private struct UpdateContent: View {
    let entries:[UpdateEntry]
    let installed, latest:String
    let available:Bool
    var choose:(UpdateChoice)->Void = { _ in }
    @AppStorage("language") private var language = "auto"
    @AppStorage("installFutureUpdates") private var installFuture = false
    @AppStorage("checkAtLaunch") private var checks = true
    private func tr(_ key:String)->String { Languages.value(key,language) }
    private var heading: some View {
            HStack(spacing:12) {
                Image(nsImage:MantaIcon.artwork).resizable().scaledToFit().frame(width:58,height:58)
                VStack(alignment:.leading,spacing:6) {
                    Text(available ? tr("New MagicEFI Plus release") : "MagicEFI Plus · " + tr("Up to date")).font(.headline)
                    Text(verbatim:"\(tr("Latest version")) \(latest)   ·   \(tr("Installed version")) \(installed)")
                        .font(.system(size:12)).fixedSize(horizontal:false,vertical:true)
                }
            }
    }
    private var releaseList: some View {
            ScrollView {
                LazyVStack(alignment:.leading,spacing:16) {
                    ForEach(entries.indices,id:\.self) { i in
                        let item = entries[i]
                        VStack(alignment:.leading,spacing:3) {
                            Text(tr("What’s new in")+" MagicEFI Plus "+item.version)
                                .font(.system(size:15,weight:.bold)).padding(.bottom,7)
                            ForEach(item.changes.indices,id:\.self) { j in
                                HStack(alignment:.firstTextBaseline,spacing:7) {
                                    Text("•")
                                    Text(String(item.changes[j].drop(while:{ $0 == "•" || $0 == " " })))
                                        .fixedSize(horizontal:false,vertical:true)
                                }.padding(.leading,23)
                            }
                        }
                    }
                }.frame(maxWidth:.infinity,alignment:.leading).padding(11).textSelection(.enabled)
            }.background(Color.primary.opacity(0.025))
                .overlay(RoundedRectangle(cornerRadius:6).stroke(Color.secondary.opacity(0.35)))
    }
    private var preference: some View {
            Toggle(tr("Install future updates automatically"),isOn:Binding(
                get:{installFuture && checks},set:{ enabled in
                    if enabled { checks = true }
                    installFuture = enabled
                })).toggleStyle(.checkbox).font(.system(size:12))
    }
    private var actionShape: ButtonBorderShape {
        if #available(macOS 14, *) { return .capsule }
        return .roundedRectangle
    }
    private var actions: some View {
            HStack(spacing:12) {
                if available {
                    Button(tr("Skip this version")) { choose(.skip) }
                    Spacer(minLength:0)
                    Button(tr("Remind me later")) { choose(.later) }.keyboardShortcut(.cancelAction)
                    Button(tr("Install update")) { choose(.install) }.buttonStyle(.borderedProminent).tint(.blue).keyboardShortcut(.defaultAction)
                } else {
                    Spacer()
                    Button("OK") { choose(.later) }.keyboardShortcut(.defaultAction)
                }
            }.controlSize(.large).buttonBorderShape(actionShape)
    }
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            heading
            releaseList
            preference
            actions
        }.padding(.horizontal,20).padding(.bottom,16).padding(.top,6)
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
    @AppStorage("protectSpotlight") var protectSpotlight = false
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
    private func newerOpenCore(_ d:Drive) -> String? {
        guard d.mounted, let tag = updates.loaderTags[.oc],
              LoaderRelease.oc.newer(tag,than:d.contents.loaders) else { return nil }
        return tag
    }
    func height(_ d:Drive) -> CGFloat {
        (descriptions ? 62 : 54) + (d.contents.total > 0 ? 17 : 0) + (newerOpenCore(d) == nil ? 0 : 18)
    }
    func showHistory(_ d: Drive) {
        guard let uuid = UUID(uuidString: d.uuid) else { return }
        let entries = EFIHistory().entries(uuid)
        let alert = NSAlert()
        alert.messageText = tr("EFI mount history")
        alert.informativeText = d.model + " · " + d.id
        if entries.isEmpty {
            alert.informativeText += "\n\n" + tr("No operations recorded yet.")
        } else {
            let scroll = NSTextView.scrollableTextView()
            scroll.frame = NSRect(x: 0, y: 0, width: 430, height: min(280, 20 + 26 * entries.count))
            if let text = scroll.documentView as? NSTextView {
                text.isEditable = false
                text.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
                text.textContainerInset = NSSize(width: 6, height: 6)
                text.string = entries.map {
                    $0.date.formatted(date: .numeric, time: .standard) + "     " + tr($0.action.rawValue)
                }.joined(separator: "\n\n")
            }
            alert.accessoryView = scroll
        }
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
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
        Button { showHistory(d) } label: {
            Label(tr("EFI mount history"), systemImage: "clock.arrow.circlepath")
        }.disabled(UUID(uuidString: d.uuid) == nil)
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
        guard !busy else { if drive == nil { pending = true }; return }
        let protect = protectSpotlight
        let detailed = descriptions
        updates.beginDiskOperation()
        busy = true
        if drive != nil || !pending { message = "" }
        Task {
            var retryUnmount: Drive?
            defer {
                busy = false
                watcher.ready = true
                if let retryUnmount {
                    pending = false
                    // Re-enter toggle through validated() with the original mounted drive.
                    refresh(retryUnmount)
                } else if pending { pending = false; refresh() }
                updates.endDiskOperation()
            }
            bootUUID = BootSource.read()
            do {
                drives = try await Task.detached {
                    if let drive { try Disks.toggle(drive,readOnly:readOnly,protect:protect) }
                    // Publish once, after APFS detection confirms the active macOS icon.
                    return try Disks.scan(descriptions:detailed)
                }.value
                if checkAtLaunch && drives.contains(where: { $0.mounted && $0.oc }) {
                    updates.checkLoaders()
                }
                if let drive, !drive.mounted, openAfterMount,
                   let mounted = drives.first(where: {$0.uuid == drive.uuid && $0.id == drive.id && $0.mounted}) {
                    NSWorkspace.shared.open(URL(fileURLWithPath:mounted.mount))
                }
            } catch is CancellationError {
                return
            } catch {
                message = error.localizedDescription
                if let drive {
                    pending = true
                    let alert = NSAlert()
                    alert.alertStyle = .warning
                    let spotlight = drive.mounted && Disks.spotlightBlockedUnmount(message)
                    if spotlight {
                        message = "Spotlight is using this EFI"
                        alert.informativeText = drive.model + " · " + drive.id + "\n\n" + tr("Wait for Spotlight")
                        alert.addButton(withTitle:tr("Retry unmount"))
                        alert.addButton(withTitle:tr("Leave mounted")).keyEquivalent = "\u{1b}"
                    }
                    alert.messageText = tr(message)
                    NSApp.activate(ignoringOtherApps:true)
                    if alert.runModal() == .alertFirstButtonReturn && spotlight {
                        retryUnmount = drive
                    }
                }
            }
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
        ForEach([LoaderRelease.clover],id: \.self) { loader in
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
                if let version = newerOpenCore(d) {
                    Label("OpenCore "+version+" · "+tr("Update available"),systemImage:"arrow.up.circle.fill")
                        .foregroundStyle(.orange).font(.system(size:10,weight:.semibold))
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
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
                Button { refresh(d) } label: {
                    Image(systemName:"eject.fill").foregroundStyle(Color(nsColor:.systemRed))
                        .frame(width:22,height:26).contentShape(Rectangle())
                }
                .help(tr("Unmount EFI")).accessibilityLabel(tr("Unmount EFI"))
                .disabled(backingUp || busy)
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

    func externalLink(_ title:String, _ url:URL) -> some View {
        Link(destination:url) {
            HStack(spacing:4) {
                Text(title).fontWeight(.semibold)
                Image(systemName:"arrow.up.right").imageScale(.small)
            }.contentShape(Rectangle())
        }.help(url.absoluteString)
    }

    func credit(_ role:String,_ name:String,_ url:URL? = nil) -> some View {
        HStack {
            Text(tr(role)).foregroundStyle(.secondary)
            Spacer(minLength:4)
            if let url { externalLink(name,url) }
            else { Text(verbatim:name).fontWeight(.semibold).foregroundStyle(.secondary) }
        }.font(.system(size:12)).lineLimit(1).minimumScaleFactor(0.75)
    }
    var about: some View {
        VStack(spacing: 10) {
            Button {
                LaunchCredits.current?.show(replay:true)
            } label: {
                Image(nsImage:MantaIcon.artwork).resizable().scaledToFit().frame(width:62,height:62).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("MagicEFI Plus")
            Text("MagicEFI Plus · "+ReleaseCheck.installed).font(.headline)
            Text(architecture)
            VStack(spacing:6) {
                credit("Original MagicEFI creator","plvxt")
                credit("Drive icons","KGP (kgp-macPro)",Self.iconsURL)
                credit("MagicEFI Plus creator","kaoskinkae",Self.projectURL)
            }
        }.multilineTextAlignment(.center).font(.callout).padding(10)
    }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 7) {
                Text("MagicEFI Plus "+ReleaseCheck.display).font(.system(size:12,weight:.bold)).lineLimit(1).minimumScaleFactor(0.85)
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
                let done = updates.awaitingInstall
                let failed = updates.downloadError == updates.latestTag
                Button { updates.offer() } label: {
                    HStack {
                        if updates.downloading || done { ProgressView().controlSize(.small) }
                        else { Image(systemName:done ? "checkmark.circle.fill" : "arrow.down.circle.fill") }
                        Text(tr(updates.downloading ? "Downloading…" : done ? "Waiting for EFI operations…" : failed ? "Download failed · Retry" : "Update available")+" · "+updates.latestDisplay)
                    }
                    .font(.callout.bold()).frame(maxWidth:.infinity).padding(.vertical,6)
                    .foregroundStyle(done ? Color.green : failed ? Color.orange : Color.accentColor)
                    .background(Color.accentColor.opacity(0.12),in:RoundedRectangle(cornerRadius:8))
                }.buttonStyle(.plain).disabled(updates.downloading || done || busy || backingUp || updates.checking)
            }
            if settings {
                ScrollView {
                    VStack(alignment:.leading, spacing:10) {
                        Picker(tr("Language"),selection:$language) {
                            Text(tr("Automatic")).tag("auto")
                            ForEach(Languages.codes.indices,id: \.self) { i in Text(Languages.names[i]).tag(Languages.codes[i]) }
                        }.pickerStyle(.menu)
                        Toggle(tr("Check for updates at launch"),isOn:$checkAtLaunch)
                            .onChange(of:checkAtLaunch) { enabled in if enabled {updates.check(); updates.checkLoaders()} else {UserDefaults.standard.set(false,forKey:"installFutureUpdates"); updates.loaderTags.removeAll(); updates.resetLoaderDates()} }
                        HStack {
                            Button(tr("Check updates and history")) {updates.check(); updates.checkLoaders(force:true)}.disabled(updates.checking || updates.downloading || updates.awaitingInstall)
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
                        Toggle(tr("Protect EFIs from Spotlight"),isOn:$protectSpotlight)
                        Text(tr("Spotlight protection details"))
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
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
            if checkAtLaunch { updates.checkIfDue(); updates.checkLoaders() }
            if watchDisks { watcher.start() }
            refresh()

        }
    }
}
// Silueta vectorial del banner de kaoskinkae.
struct MantaIcon {
    static let artwork: NSImage = {
        guard let url = Bundle.main.url(forResource:"Manta",withExtension:"icns"),
              let image = NSImage(contentsOf:url) else { return NSImage(named:NSImage.applicationIconName) ?? NSImage() }
        return image
    }()
    static let image: NSImage = {
        // A simplified silhouette in the same orientation as the app artwork.
        let icon = NSImage(size:NSSize(width:21,height:18), flipped:true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.translateBy(x:1,y:0.5)
            ctx.scaleBy(x:0.19,y:0.17)
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.move(to:CGPoint(x:1,y:7))
            func curve(_ a:CGFloat,_ b:CGFloat,_ c:CGFloat,_ d:CGFloat,_ x:CGFloat,_ y:CGFloat) {
                ctx.addCurve(to:CGPoint(x:x,y:y),control1:CGPoint(x:a,y:b),control2:CGPoint(x:c,y:d))
            }
            curve(11,-5,42,12,56,8)
            curve(63,0,81,-2,79,5)
            curve(76,9,65,6,71,16)
            curve(78,25,85,23,85,14)
            curve(87,3,95,21,88,31)
            curve(82,46,105,73,97,95)
            curve(78,76,61,72,48,70)
            curve(40,70,37,67,33,65)
            curve(24,78,10,78,4,99)
            curve(3,83,17,75,27,60)
            curve(17,58,24,49,21,37)
            curve(18,19,10,14,1,7)
            ctx.closePath()
            ctx.fillPath()
            ctx.setBlendMode(.clear)
            ctx.setLineWidth(5)
            ctx.setLineCap(.round)
            for i in [CGFloat(0),11] {
                ctx.move(to:CGPoint(x:57-i,y:36+i))
                ctx.addQuadCurve(to:CGPoint(x:73-i,y:41+i),control:CGPoint(x:63-i,y:43+i))
                ctx.strokePath()
            }
            return true
        }
        icon.isTemplate = true
        return icon
    }()
}

private struct CreditManta: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var raised = false
    let atLaunch: Bool

    var body: some View {
        ZStack {
            TimelineView(.animation(minimumInterval:1.0/30,paused:reduceMotion)) { tick in
                Canvas { context,size in
                    let time = reduceMotion ? 0 : tick.date.timeIntervalSinceReferenceDate
                    for i in 0..<24 {
                        let phase = Double(i)*2.39996
                        let angle = phase + time*0.22
                        let x = size.width/2 + cos(angle) * (76 + 11*Double(i%5))
                        let y = size.height/2 + sin(angle) * (33 + 8*Double(i%4))
                        let r = 1.6 + sin(time*2.4 + phase)
                        let star = Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
                        context.fill(star, with:.color((i%3 == 0 ? Color.blue : Color.cyan).opacity(0.75)))
                    }
                }
            }
            Image(nsImage:MantaIcon.artwork)
                .resizable().scaledToFit().frame(width:124,height:124)
                .shadow(color:.cyan.opacity(0.30),radius:12)
                .offset(y: raised && !reduceMotion ? -6 : 0)
        }
        .frame(width:264,height:135)
        .accessibilityHidden(true)
        .onAppear {
            guard atLaunch, !reduceMotion else { return }
            withAnimation(.easeInOut(duration:1.5).repeatForever(autoreverses:true)) {
                raised = true
            }
        }
    }
}

@MainActor
private final class LaunchCredits: NSObject, NSApplicationDelegate {
    static weak var current: LaunchCredits?
    private var panel: NSPanel?

    static func isLoginLaunch(_ event: NSAppleEventDescriptor?) -> Bool {
        guard let event, event.eventClass == AEEventClass(kCoreEventClass),
              event.eventID == AEEventID(kAEOpenApplication) else { return false }
        let login = AEKeyword(keyAELaunchedAsLogInItem)
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == login
            || event.paramDescriptor(forKeyword: login)?.booleanValue == true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.current = self
        NSApp.applicationIconImage = MantaIcon.artwork
        let args = CommandLine.arguments
        if let i = args.firstIndex(of:"--updated"), i + 1 < args.count,
           let id = UUID(uuidString:args[i+1]) {
            let stage = Bundle.main.bundleURL.deletingLastPathComponent()
                .appendingPathComponent(".MagicEFIPlus-" + id.uuidString)
            try? Data().write(to:stage.appendingPathComponent("ready"),options:.withoutOverwriting)
        }
        let defaults = UserDefaults.standard
        defaults.register(defaults: ["showCredits": true])
        guard defaults.bool(forKey:"showCredits"), !args.contains("--updated") else { return }
        let delay = Self.isLoginLaunch(NSAppleEventManager.shared().currentAppleEvent) ? 7.0 : 0.4
        DispatchQueue.main.asyncAfter(deadline:.now()+delay) { [weak self] in
            guard UserDefaults.standard.bool(forKey:"showCredits"), NSApp.modalWindow == nil else { return }
            self?.show()
        }
    }

    func show(replay: Bool = false) {
        if replay { dismiss() }
        guard panel == nil else { return }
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self,weak window] in
            if self?.panel === window { self?.dismiss() }
        }
    }

    func dismiss() {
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
            guard LoaderRelease.oc.newer("1.0.9",than:["OpenCore 1.0.8"]),
                  !LoaderRelease.oc.newer("1.0.9",than:["OpenCore 1.0.9"]),
                  LoaderRelease.oc.newer("1.0.10",than:["OpenCore 1.0.8"]),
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
                  ReleaseCheck.stableHistory(releases).map({$0.tag_name}) == ["v1.1.0","v1.0.0"],
                  ReleaseCheck.isUpgrade("v0.8.18",34,from:"0.8.18",buildNumber:33),
                  !ReleaseCheck.isUpgrade("v0.8.18",34,from:"0.8.18",buildNumber:34),
                  !ReleaseCheck.isUpgrade("v0.8.18",33,from:"0.8.18",buildNumber:34),
                  !ReleaseCheck.isUpgrade("v0.8.17",99,from:"0.8.18",buildNumber:33),
                  ReleaseCheck.isUpgrade("v0.8.19",1,from:"0.8.18",buildNumber:34),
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
                    let release = try await ReleaseCheck.fetch()
                    let tag = release.tag_name
                    guard let build = release.package?.build(for:tag) else { exit(1) }
                    print(ReleaseCheck.display,tag,build,ReleaseCheck.isUpgrade(tag,build))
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
            let suite = "MagicEFIPlus.history.tests." + UUID().uuidString
            guard let store = UserDefaults(suiteName: suite) else { exit(1) }
            let history = EFIHistory(store), a = UUID(), b = UUID()
            for _ in 0..<50 {
                history.record(a, .mount)
                history.record(a, .unmount)
            }
            history.record(a, .readOnly)
            history.record(b, .mount)
            let saved = EFIHistory(store).entries(a)
            guard saved.count == 100, saved.prefix(3).map(\.action) == [.readOnly, .unmount, .mount],
                  saved[0].date >= saved[1].date, history.entries(b).map(\.action) == [.mount],
                  history.entries(UUID()).isEmpty else { exit(1) }
            store.removePersistentDomain(forName: suite)
            print("PASS: EFI history, isolation, timestamps, order and limit")
            let blocked = "7:75: execution error: Volume EFI on disk0s1 failed to unmount: dissented by PID 410 (/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/Metadata.framework/Versions/A/Support/mds_stores)\nDissenter parent PPID 1 (/sbin/launchd) (1)"
            guard Disks.spotlightBlockedUnmount(blocked),
                  !Disks.spotlightBlockedUnmount(blocked.replacingOccurrences(of:"mds_stores",with:"Finder")),
                  !Disks.spotlightBlockedUnmount("Volume EFI on disk3s1 failed to unmount") else { exit(1) }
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
