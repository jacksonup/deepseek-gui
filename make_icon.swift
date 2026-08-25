import AppKit

// 用法: make_icon <svg> <out.png>
// 用系统 NSImage/CoreSVG 正确渲染 SVG（含弧线/相对坐标），
// 裁剪到鲸鱼实际内容，居中叠加到白色 squircle 上，输出 1024x1024。

let args = CommandLine.arguments
guard args.count >= 3 else {
    FileHandle.standardError.write("用法: make_icon <svg> <out.png>\n".data(using: .utf8)!)
    exit(1)
}
let svgPath = args[1]
let outPath = args[2]
let SIZE = 1024.0
let RENDER_SIZE = 2048.0   // SVG 高分辨率渲染，缩放后更清晰
let TARGET_WHALE_WIDTH = 880.0

func makeRep(_ w: Int, _ h: Int) -> NSBitmapImageRep {
    NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
}

// 超椭圆 squircle 路径
func squirclePath(center: NSPoint, a: CGFloat, n: Double) -> NSBezierPath {
    let path = NSBezierPath()
    let steps = 360
    for i in 0...steps {
        let t = Double(i) / Double(steps) * 2 * .pi
        let c = cos(t), s = sin(t)
        let x = pow(abs(c), 2 / n) * (c < 0 ? -1.0 : 1.0) * Double(a)
        let y = pow(abs(s), 2 / n) * (s < 0 ? -1.0 : 1.0) * Double(a)
        let p = NSPoint(x: center.x + CGFloat(x), y: center.y + CGFloat(y))
        if i == 0 { path.move(to: p) } else { path.line(to: p) }
    }
    path.close()
    return path
}

// 扫描位图，返回非透明内容包围盒（步长自适应，约 512 采样/维度）
func contentBounds(_ rep: NSBitmapImageRep) -> CGRect {
    let w = rep.pixelsWide, h = rep.pixelsHigh
    let step = max(1, Int(round(Double(w) / 512)))
    var minX = w, minY = h, maxX = -1, maxY = -1
    for y in stride(from: 0, to: h, by: step) {
        for x in stride(from: 0, to: w, by: step) {
            if let c = rep.colorAt(x: x, y: y), c.alphaComponent > 0.05 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
    }
    if maxX < minX || maxY < minY { return .zero }
    return CGRect(x: minX, y: minY, width: maxX - minX + step, height: maxY - minY + step)
}

// MARK: - 主流程
var svg = try! String(contentsOfFile: svgPath, encoding: .utf8)
// 去掉可能导致 CoreSVG 报错/干扰的元素，并把相对尺寸改成明确像素
svg = svg.replacingOccurrences(of: #"width="1em""#, with: "width=\"\(Int(RENDER_SIZE))\"")
svg = svg.replacingOccurrences(of: #"height="1em""#, with: "height=\"\(Int(RENDER_SIZE))\"")
svg = svg.replacingOccurrences(of: #"\s*style="[^"]*""#, with: "", options: .regularExpression)
svg = svg.replacingOccurrences(of: #"\s*<title>[^<]*</title>"#, with: "", options: .regularExpression)

guard let whale = NSImage(data: svg.data(using: .utf8)!) else {
    FileHandle.standardError.write("无法加载 SVG: \(svgPath)\n".data(using: .utf8)!)
    exit(1)
}

// 1. 渲染 SVG 到高分辨率位图
let whaleRep = makeRep(Int(RENDER_SIZE), Int(RENDER_SIZE))
whaleRep.size = NSSize(width: RENDER_SIZE, height: RENDER_SIZE)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: whaleRep)
NSGraphicsContext.current?.imageInterpolation = .high
whale.draw(in: NSRect(x: 0, y: 0, width: RENDER_SIZE, height: RENDER_SIZE))
NSGraphicsContext.restoreGraphicsState()

// 2. 裁剪鲸鱼实际内容
let crop = contentBounds(whaleRep)
guard crop.width > 1, crop.height > 1,
      let cropped = whaleRep.cgImage?.cropping(to: crop) else {
    FileHandle.standardError.write("SVG 内容为空: \(svgPath)\n".data(using: .utf8)!)
    exit(1)
}

// 3. 最终画布：白色 squircle + 居中鲸鱼
let final = makeRep(Int(SIZE), Int(SIZE))
final.size = NSSize(width: SIZE, height: SIZE)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: final)

NSColor.white.setFill()
squirclePath(center: NSPoint(x: SIZE / 2, y: SIZE / 2), a: SIZE / 2, n: 5.0).fill()

let scale = TARGET_WHALE_WIDTH / crop.width
let w = crop.width * scale
let h = crop.height * scale
let x = (SIZE - w) / 2
let y = (SIZE - h) / 2
NSGraphicsContext.current?.imageInterpolation = .high
NSImage(cgImage: cropped, size: NSSize(width: crop.width, height: crop.height))
    .draw(in: NSRect(x: x, y: y, width: w, height: h))

NSGraphicsContext.restoreGraphicsState()

let png = final.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: outPath))
print("OK -> \(outPath)")
