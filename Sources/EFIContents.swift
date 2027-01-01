import CryptoKit
import Foundation

struct EFIContents {
    var linuxIcons = Set<String>()
    static let distributions = ["arch":"Arch-blue","archlinux":"Arch-blue","debian":"Debian-red","fedora":"Fedora-blue","linuxmint":"Mint-green","mint":"Mint-green","ubuntu":"Ubuntu-orange"]
    // Official X64 RELEASE OpenCore.efi binaries. Unknown builds keep the plain name.
    static let versions = [
        "504ebfd4052cbfa7c9737dfabb4a6b89dbc70331c0322b1adda6c4bd61bcb44d":"1.0.9",
        "a78f699080543456c29551134b78f1bb59f69ec38bc94b59b3c04bb5f28bdd12":"1.0.5",
        "0a51419dda3f4555e4c472adc480a91310622194e1fdef3db536acf1ccb75ffe":"1.0.6",
        "8e83a3dd984a4196c1fd9e40d75a6550111a959e44c0668bd9e08098bf0a1ae6":"1.0.7",
        "9ef21f9d846a992c030fa5858736a6d9efa70a3b4ad88b8d747338bb457b14d4":"1.0.8"
    ]
    static func loader(_ name:String, _ url:URL) -> String {
        guard let attrs = try? url.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey]),
              attrs.isRegularFile == true, attrs.isSymbolicLink != true,
              let size = attrs.fileSize, size > 0, size <= 8_388_608,
              let handle = try? FileHandle(forReadingFrom:url) else {return name}
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount:size), data.count == size else { return name }
        if name == "OpenCore" {
            let hash = SHA256.hash(data:data).map { String(format:"%02x",$0) }.joined()
            if let version = versions[hash] {return name+" "+version}
        } else if let marker = data.range(of:Data("Clover revision: ".utf8)) {
            let tail = data[marker.upperBound...].prefix(7)
            let digits = tail.prefix { $0 >= 48 && $0 <= 57 }
            if (3...6).contains(digits.count), let end = tail.dropFirst(digits.count).first, [0,32,10,13].contains(end) {
                return "Clover r"+String(decoding:digits,as:UTF8.self)
            }
        }
        return name
    }
    var loaders = [String]()
    var productName: String?
    var displayLoaders: [String] {
        loaders.map { label in
            guard label.hasPrefix("OpenCore"), let productName else { return label }
            return label + " · " + productName
        }
    }

    private static func configuredModel(_ url: URL) -> String? {
        typealias Dict = [String: Any]
        let limit = 4 * 1024 * 1024
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: limit + 1), data.count <= limit,
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? Dict,
              let platform = plist["PlatformInfo"] as? Dict else { return nil }
        let manual = platform["Automatic"] as? Bool == false
        let section = platform[manual ? "SMBIOS" : "Generic"] as? Dict
        guard let model = (section?["SystemProductName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              model.wholeMatch(of: #/(?:iMacPro|iMac|MacBookPro|MacBookAir|MacBook|Macmini|MacPro|Mac|Xserve)[0-9]{1,3},[0-9]{1,3}/#) != nil else { return nil }
        return model
    }
    var hasFolder = false
    var hasConfig = false
    var free: Int64 = 0
    var total: Int64 = 0
    var readOnly = false
    var used: Double { total > 0 ? min(1,max(0,1 - Double(free)/Double(total))) : 0 }
    var available: String { ByteCountFormatter.string(fromByteCount:free,countStyle:.file) }

    static func inspect(_ root: URL) -> EFIContents {
        var result = EFIContents()
        if let values = try? root.resourceValues(forKeys:[.volumeAvailableCapacityKey,.volumeTotalCapacityKey,.volumeIsReadOnlyKey]) {
            result.total = Int64(values.volumeTotalCapacity ?? 0)
            result.free = Int64(values.volumeAvailableCapacity ?? 0)
            result.readOnly = values.volumeIsReadOnly == true
        }
        let folder = root.appendingPathComponent("EFI")
        guard (try? folder.resourceValues(forKeys:[.isDirectoryKey]).isDirectory) == true else {return result}
        result.hasFolder = true
        func file(_ path:String) -> Bool {
            let item = folder.appendingPathComponent(path)
            return (try? item.resourceValues(forKeys:[.isRegularFileKey]).isRegularFile) == true
        }
        result.hasConfig = file("OC/config.plist")
        if file("OC/OpenCore.efi") {
            result.loaders.append(loader("OpenCore",folder.appendingPathComponent("OC/OpenCore.efi")))
            if result.hasConfig { result.productName = configuredModel(folder.appendingPathComponent("OC/config.plist")) }
        }
        if let clover = ["CLOVER/CLOVERX64.efi","CLOVER/CLOVERIA32.efi"].first(where:file) {
            result.loaders.append(loader("Clover",folder.appendingPathComponent(clover)))
        }
        if file("Microsoft/Boot/bootmgfw.efi") { result.loaders.append("Windows Boot Manager") }
        // Only look one level down. A generic BOOTX64.efi does not prove which loader it is.
        let names = (try? FileManager.default.contentsOfDirectory(atPath:folder.path)) ?? []
        let files = Set(names.prefix(128).flatMap { name -> [String] in
            let dir = folder.appendingPathComponent(name)
            guard let attrs = try? dir.resourceValues(forKeys:[.isDirectoryKey,.isSymbolicLinkKey]),
                  attrs.isDirectory == true, attrs.isSymbolicLink != true else {return []}
            return ((try? FileManager.default.contentsOfDirectory(atPath:dir.path)) ?? []).compactMap {
                let lower = $0.lowercased()
                guard ["grubx64.efi","grubia32.efi","grubaa64.efi","refind_x64.efi","refind_ia32.efi","refind_aa64.efi"].contains(lower),
                      file(name+"/"+$0) else {return nil}
                if lower.hasPrefix("grub"), let icon = distributions[name.lowercased()] { result.linuxIcons.insert(icon) }
                return lower
            }
        })
        if files.contains(where:{$0.hasPrefix("grub")}) { result.loaders.append("GRUB") }
        if files.contains(where:{$0.hasPrefix("refind_")}) { result.loaders.append("rEFInd") }
        return result
    }
}

enum EFIBackup {
    enum Failure: Error { case invalidSource, invalidDestination, archiveFailed }
    static func run(_ command:String,_ args:[String]) throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath:command)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        p.standardInput = FileHandle.nullDevice
        try p.run()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else {throw Failure.archiveFailed}
    }
    static func save(root:URL, directory:URL, model:String, id:String) throws -> URL {
        let fm = FileManager.default
        let base = root.resolvingSymlinksInPath().standardizedFileURL
        let source = base.appendingPathComponent("EFI")
        let destination = directory.resolvingSymlinksInPath().standardizedFileURL
        guard destination.path != base.path, !destination.path.hasPrefix(base.path+"/") else {throw Failure.invalidDestination}
        let attrs = try source.resourceValues(forKeys:[.isDirectoryKey,.isSymbolicLinkKey])
        guard attrs.isDirectory == true, attrs.isSymbolicLink != true,
              !(try fm.contentsOfDirectory(atPath:source.path)).isEmpty else { throw Failure.invalidSource }
        let stamp = DateFormatter()
        stamp.locale = Locale(identifier:"en_US_POSIX")
        stamp.dateFormat = "yyyyMMdd-HHmmss"
        let name = String(model.replacingOccurrences(of:"[^A-Za-z0-9._-]+",with:"-",options:.regularExpression).prefix(50))
        let target = destination.appendingPathComponent("EFI-\(name)-\(id)-\(stamp.string(from:Date())).zip")
        let temp = destination.appendingPathComponent(".MagicEFI-\(UUID().uuidString).zip")
        defer { try? fm.removeItem(at:temp) }
        try run("/usr/bin/ditto",["-c","-k","--norsrc","--keepParent",source.path,temp.path])
        try run("/usr/bin/unzip",["-tqq",temp.path])
        try fm.moveItem(at:temp,to:target)
        return target
    }
}
