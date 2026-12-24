import UIKit

final class PrintingModule: Module {
    private struct Sheet {
        let width: CGFloat, height: CGFloat, margin: CGFloat
        var paper: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }
        var inside: CGRect { paper.insetBy(dx: margin, dy: margin) }
        init(_ a: PacketReader) { width = max(1, a.num()); height = max(1, a.num()); margin = max(0, a.num()) }
    }

    override func setup() {
        on("page") { [unowned self] call in
            let controller = try dialog()
            let layout = Layout()
            layout.addPrintFormatter(UIMarkupTextPrintFormatter(markupText: call.args.text()), startingAtPageAt: 0)
            controller.printPageRenderer = layout
            try show(controller, call)
        }
        on("file") { [unowned self] call in
            let path = call.args.text(), url = BloodFiles.url(path)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
            guard UIPrintInteractionController.canPrint(url) else { throw Failure(.failed, "\(path) cannot be printed.") }
            let controller = try dialog()
            controller.printingItem = url
            try show(controller, call)
        }
        on("pdf") { call in
            let html = call.args.text(), path = call.args.text(), sheet = Sheet(call.args)
            let layout = Layout((sheet.paper, sheet.inside))
            layout.addPrintFormatter(UIMarkupTextPrintFormatter(markupText: html), startingAtPageAt: 0)
            let data = NSMutableData()
            UIGraphicsBeginPDFContextToData(data, sheet.paper, nil)
            let pages = max(1, layout.numberOfPages)
            for page in 0..<pages {
                UIGraphicsBeginPDFPage()
                layout.drawPage(at: page, in: UIGraphicsGetPDFContextBounds())
            }
            UIGraphicsEndPDFContext()
            try PrintingModule.keep(data as Data, at: path)
            call.reply("made") { $0.text(path); $0.int(pages) }
        }
        on("pictures") { call in
            let paths = call.args.list { call.args.text() }, path = call.args.text(), sheet = Sheet(call.args)
            guard !paths.isEmpty else { throw Failure(.failed, "There are no pictures to put in it.") }
            let pictures = try paths.map { name in
                guard let picture = UIImage(contentsOfFile: BloodFiles.url(name).path) else { throw Failure(.missing, "There is no picture \(name).") }
                return picture
            }
            let data = UIGraphicsPDFRenderer(bounds: sheet.paper).pdfData { context in
                for picture in pictures {
                    context.beginPage()
                    let fit = min(sheet.inside.width / picture.size.width, sheet.inside.height / picture.size.height)
                    let size = CGSize(width: picture.size.width * fit, height: picture.size.height * fit)
                    picture.draw(in: CGRect(x: sheet.inside.midX - size.width / 2, y: sheet.inside.midY - size.height / 2, width: size.width, height: size.height))
                }
            }
            try PrintingModule.keep(data, at: path)
            call.reply("made") { $0.text(path); $0.int(pictures.count) }
        }
    }

    /// Lays out HTML. It can be told how large the paper is, which a renderer outside the print dialog does not know,
    /// and it leaves out the empty sheet that UIKit's formatter for HTML adds at the end.
    private final class Layout: UIPrintPageRenderer {
        private let fixed: (paper: CGRect, inside: CGRect)?
        private var counted: (size: CGSize, pages: Int)?
        init(_ fixed: (paper: CGRect, inside: CGRect)? = nil) { self.fixed = fixed; super.init() }
        override var paperRect: CGRect { fixed?.paper ?? super.paperRect }
        override var printableRect: CGRect { fixed?.inside ?? super.printableRect }

        override var numberOfPages: Int {
            let all = super.numberOfPages, size = paperRect.size
            if all < 2 { return all }
            if let counted, counted.size == size { return counted.pages }
            // Drawing the last sheet asks for the count again.
            counted = (size, all)
            let pages = blank(all - 1) ? all - 1 : all
            counted = (size, pages)
            return pages
        }

        /// Nothing but white comes out of drawing this sheet, small.
        private func blank(_ page: Int) -> Bool {
            let width = Int(paperRect.width / 4) + 1, height = Int(paperRect.height / 4) + 1
            var dots = [UInt8](repeating: 255, count: width * height)
            dots.withUnsafeMutableBytes { bytes in
                guard let ink = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return }
                ink.translateBy(x: 0, y: CGFloat(height))
                ink.scaleBy(x: 0.25, y: -0.25)
                UIGraphicsPushContext(ink)
                prepare(forDrawingPages: NSRange(location: page, length: 1))
                drawPage(at: page, in: paperRect)
                UIGraphicsPopContext()
            }
            return dots.allSatisfy { $0 == 255 }
        }
    }

    private static func keep(_ data: Data, at path: String) throws {
        let url = BloodFiles.url(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    private func dialog() throws -> UIPrintInteractionController {
        guard UIPrintInteractionController.isPrintingAvailable else { throw Failure(.unavailable, "This device cannot print.") }
        let controller = UIPrintInteractionController.shared
        controller.printingItem = nil
        controller.printPageRenderer = nil
        return controller
    }
    private func show(_ controller: UIPrintInteractionController, _ call: Call) throws {
        let done: UIPrintInteractionController.CompletionHandler = { _, completed, error in
            MainActor.assumeIsolated {
                if let error { call.fail(error) } else { call.reply("printed") { $0.flag(completed) } }
            }
        }
        // An iPad wants to know what the dialog points at.
        if UIDevice.current.userInterfaceIdiom == .pad, let view = screen?.view {
            controller.present(from: CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1), in: view, animated: true, completionHandler: done)
        } else {
            controller.present(animated: true, completionHandler: done)
        }
    }
}
