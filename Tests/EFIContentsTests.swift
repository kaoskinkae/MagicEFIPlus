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
        precondition(c.productName == nil)
        let config = root.appendingPathComponent("EFI/OC/config.plist")
        for (model, automatic) in [("iMac19,1",true),("iMac17,1",true),("iMacPro1,1",false),("iMac1,1",true),("invalid",true)] {
            let platform: [String:Any] = ["Automatic":automatic,
                "Generic":["SystemProductName":automatic ? model : "iMac20,2","SystemSerialNumber":"PRIVATE"],
                "SMBIOS":["SystemProductName":automatic ? "iMac18,2" : model]]
            let data = try PropertyListSerialization.data(fromPropertyList:["PlatformInfo":platform],format:automatic ? .xml : .binary,options:0)
            try data.write(to: config)
            var found = EFIContents.inspect(root)
            precondition(found.productName == (model == "invalid" ? nil : model))
            found.loaders[0] = "OpenCore 1.0.8"
            precondition(found.displayLoaders[0] == "OpenCore 1.0.8" + (model == "invalid" ? "" : " · " + model))
            precondition(found.displayLoaders[1] == "Clover")
            let after = try Data(contentsOf:config)
            precondition(data == after)
        }
        let usb = tmp.appendingPathComponent("USB EFI")
        try fm.copyItem(at:root,to:usb)
        for (disk, name) in [(root,"iMac19,1"),(usb,"iMac17,1")] {
            let bytes = try PropertyListSerialization.data(fromPropertyList:["PlatformInfo":["Generic":["SystemProductName":name]]],format:.xml,options:0)
            try bytes.write(to:disk.appendingPathComponent("EFI/OC/config.plist"))
        }
        precondition(EFIContents.inspect(usb).productName == "iMac17,1")
        precondition(EFIContents.inspect(root).productName == "iMac19,1")
        print("PASS independent internal and USB EFI folders")
        try fm.removeItem(at:config)
        precondition(EFIContents.inspect(root).productName == nil)
        try write("OC/config.plist")
        print("PASS: SMBIOS XML, binary, manual mode, missing and malformed configs, unchanged files")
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
