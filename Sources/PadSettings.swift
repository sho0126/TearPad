import SwiftUI

enum GridStyle: String, CaseIterable {
    case grid = "方眼"
    case ruled = "横罫"
    case blank = "無地"
}

enum PageCount: Int, CaseIterable {
    case forty = 40
    case eighty = 80
    case oneTwenty = 120

    var label: String { "\(rawValue)" }
}

class PadSettings: ObservableObject {
    @Published var gridStyle: GridStyle = .grid
    @Published var pageCount: PageCount = .eighty
}
