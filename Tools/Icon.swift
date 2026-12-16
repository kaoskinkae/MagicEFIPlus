import SwiftUI
import AppKit
let space = CGColorSpace(name:CGColorSpace.sRGB)!
func color(_ n:Int, _ alpha:Double=1)->CGColor {
 CGColor(colorSpace:space,components:[CGFloat(n>>16)/255,CGFloat((n>>8)&255)/255,CGFloat(n&255)/255,alpha])!
}
func draw(_ n:Int,_ file:String) {
 let c=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:0,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
 let k=CGFloat(n)/1024
 c.translateBy(x:0,y:CGFloat(n)); c.scaleBy(x:k,y:-k)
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
 let d=CGFloat(i)*47
 c.beginPath();c.move(to:CGPoint(x:30,y:610+d))
 c.addCurve(to:CGPoint(x:990,y:610-d),control1:CGPoint(x:480,y:1090+d),control2:CGPoint(x:660,y:480+d))
 c.addLine(to:CGPoint(x:1050,y:1050));c.addLine(to:CGPoint(x:0,y:1050));c.closePath()
 c.setFillColor(color(0x29bfff,0.09));c.fillPath()
 }
 c.addPath(tile);c.setStrokeColor(color(0xc0ffff,0.42));c.setLineWidth(10);c.strokePath()
 c.translateBy(x:512,y:505);c.scaleBy(x:0.476,y:0.64);c.translateBy(x:-825,y:-454)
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
 if n>=64 {
 c.setLineWidth(13); c.setStrokeColor(color(0xf5ffff,0.85))
 c.move(to:CGPoint(x:194,y:141));c.addCurve(to:CGPoint(x:495,y:333),control1:CGPoint(x:371,y:223),control2:CGPoint(x:280,y:301));c.strokePath()
 c.move(to:CGPoint(x:722,y:657));c.addCurve(to:CGPoint(x:1310,y:636),control1:CGPoint(x:905,y:422),control2:CGPoint(x:1070,y:600));c.strokePath()
 for (x,y) in [(491,332),(731,649),(570,355),(624,358),(805,540),(856,496)] {
 c.fillEllipse(in:CGRect(x:x-12,y:y-12,width:24,height:24))
 }
 }
 c.restoreGState()
 c.setLineWidth(n<64 ? 31:10);c.setStrokeColor(color(0xd8ffff));c.addPath(p.cgPath);c.strokePath()
 for (x,y) in [(413,583),(723,724)] { c.setFillColor(color(0x003157));c.fillEllipse(in:CGRect(x:x-17,y:y-20,width:34,height:40)) }
 let png=NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!
 try! png.write(to:URL(fileURLWithPath:file))
}
for size in [16,32,128,256,512] {
 for scale in [1,2] {
 draw(size*scale,"build/Manta.iconset/icon_\(size)x\(size)\(scale==2 ? "@2x":"").png")
 }
}
