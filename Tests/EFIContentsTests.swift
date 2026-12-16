import Foundation
@main struct Tests {
    static func main() throws {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {try? fm.removeItem(at:tmp)}
        let root = tmp.appendingPathComponent("Mounted Disk")
        func write(_ name:String) throws {
            let url = root.appendingPathComponent("EFI/"+name)
            try fm.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
            try Data(name.utf8).write(to:url)
        }
        try write("BOOT/BOOTX64.efi")
        try write("Microsoft/Boot/bootmgfw.efi")
        precondition(EFIContents.inspect(root).loaders == ["Windows Boot Manager"])
        let names = ["OC/OpenCore.efi","OC/config.plist","CLOVER/CLOVERX64.efi","ubuntu/grubx64.efi","refind/refind_x64.efi","OC/.hidden"]
        for n in names {try write(n)}
        let c = EFIContents.inspect(root)
        precondition(c.hasConfig && c.loaders == ["OpenCore","Clover","Windows Boot Manager","GRUB","rEFInd"])
        precondition(c.linuxIcons == ["Ubuntu-orange"])
        try write("fedora/grubx64.efi")
        precondition(EFIContents.inspect(root).linuxIcons == ["Ubuntu-orange","Fedora-blue"])
        if let location = CommandLine.arguments.dropFirst().first {
            let probe = EFIContents.inspect(URL(fileURLWithPath:location))
            print(probe.loaders)
            precondition(probe.loaders == ["OpenCore 1.0.8","Clover r5176"])
        }
        precondition(c.total > 0 && c.free > 0)
        do {
            _ = try EFIBackup.save(root:root,directory:root.appendingPathComponent("EFI"),model:"Test",id:"disk0s1")
            fatalError("archive inside EFI")
        } catch EFIBackup.Failure.invalidDestination {}
        let zip = try EFIBackup.save(root:root,directory:tmp,model:"Test / SSD",id:"disk0s1")
        let out = tmp.appendingPathComponent("Restored")
        try EFIBackup.run("/usr/bin/ditto",["-x","-k",zip.path,out.path])
        for n in names {
            let bytes = try Data(contentsOf:out.appendingPathComponent("EFI/"+n))
            precondition(bytes == Data(n.utf8))
        }
        print("PASS: 5 loaders, capacity, protected destination, verified ZIP, extracted files")
    }
}
