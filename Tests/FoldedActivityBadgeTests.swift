import XCTest
import SwiftUI
@testable import Codenotch

/// **Which agent is in use, with the notch folded.** The badge lists the
/// providers whose agent is working or waiting, once each, only while the
/// notch is folded and the setting is on — and sits over the pill, or beside
/// the display's hole when the notch is folded into it.
@MainActor
final class FoldedActivityBadgeTests: XCTestCase {
    private struct Notched: ScreenDescribing {
        var frameValue = CGRect(x: 0, y: 0, width: 1800, height: 1169)
        var visibleFrameValue = CGRect(x: 0, y: 0, width: 1800, height: 1169)
        var hardwareNotch: HardwareNotch? { HardwareNotch(width: 220, height: 38) }
        var displayIdentifier: String? { nil }
    }

    private func snapshot(_ id: String, glyph: ProviderGlyph = .claude,
                          source: String? = nil) -> ProviderSnapshot {
        var s = ProviderSnapshot(id: id, displayName: id, glyph: glyph,
                                 fidelity: .official, status: .ok, windows: [])
        s.sourceProviderID = source
        return s
    }

    private func session(_ id: String, _ state: AgentSession.State) -> AgentSession {
        AgentSession(id: id, name: id, detail: "", state: state, waitingFor: nil,
                     since: Date(timeIntervalSince1970: 0))
    }

    private func model(_ snapshots: [ProviderSnapshot], on: Bool = true,
                       open: Bool = false) -> NotchViewModel {
        let m = NotchViewModel()
        m.edge = .right
        m.snapshots = snapshots
        m.showsActiveAgentWhenFolded = on
        m.isExpanded = open
        return m
    }

    // MARK: - Setting

    func testSettingIsOffByDefaultAndSurvivesARelaunch() {
        let name = "FoldedActivityBadgeTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }

        XCTAssertFalse(Preferences(defaults: defaults).showsActiveAgentWhenFolded)
        Preferences(defaults: defaults).showsActiveAgentWhenFolded = true
        XCTAssertTrue(Preferences(defaults: UserDefaults(suiteName: name)!).showsActiveAgentWhenFolded)
    }

    // MARK: - Which providers

    func testWorkingAndWaitingShowIdleAndFinishedDoNot() {
        let m = model([snapshot("a"), snapshot("b", glyph: .cursor),
                       snapshot("c"), snapshot("d")])
        m.sessions = ["a": [session("1", .busy)],
                      "b": [session("2", .waiting)],
                      "c": [session("3", .success)],
                      "d": [session("4", .idle)]]

        let items = m.foldedActivity
        XCTAssertEqual(items.map(\.id), ["a", "b"])
        XCTAssertEqual(items.map(\.waiting), [false, true])
        XCTAssertEqual(items[1].glyph, .cursor)
    }

    func testNothingWhenTheSettingIsOff() {
        let m = model([snapshot("a")], on: false)
        m.sessions = ["a": [session("1", .busy)]]
        XCTAssertTrue(m.foldedActivity.isEmpty)
    }

    func testNothingWhileTheNotchIsOpen() {
        let m = model([snapshot("a")], open: true)
        m.sessions = ["a": [session("1", .busy)]]
        XCTAssertTrue(m.foldedActivity.isEmpty)
    }

    func testNothingWhenNoAgentIsActive() {
        let m = model([snapshot("a")])
        XCTAssertTrue(m.foldedActivity.isEmpty)
        XCTAssertNil(m.foldedBadgeFrame(count: 0))
    }

    /// Two accounts of one provider share its sessions; the glyph shows once.
    func testOneGlyphPerProviderAcrossItsAccounts() {
        let m = model([snapshot("claude-work", source: "claude"),
                       snapshot("claude-home", source: "claude")])
        m.sessions = ["claude": [session("1", .busy)]]
        XCTAssertEqual(m.foldedActivity.map(\.id), ["claude"])
    }

    func testCappedAtTheLimit() {
        let ids = (0..<6).map { "p\($0)" }
        let m = model(ids.map { snapshot($0) })
        m.sessions = Dictionary(uniqueKeysWithValues: ids.map { ($0, [session($0, .busy)]) })
        XCTAssertEqual(m.foldedActivity.count, NotchViewModel.foldedActivityLimit)
        XCTAssertEqual(m.foldedActivity.map(\.id), ["p0", "p1", "p2", "p3"])
    }

    // MARK: - Geometry

    /// Away from the hole the badge is centred on the folded pill, at least as
    /// long as it, deeper than it, and flush with the bezel.
    func testOverThePillCentredAndDeeper() throws {
        let m = model([snapshot("a")])
        m.sizeScale = 1
        let pill = m.cellWing
        let badge = try XCTUnwrap(m.foldedBadgeFrame(count: 1))
        typealias M = NotchViewModel.FoldedBadgeMetrics

        XCTAssertEqual(badge.lead + badge.length / 2, pill.lead + pill.length / 2, accuracy: 0.001)
        XCTAssertGreaterThanOrEqual(badge.length, pill.length)
        XCTAssertEqual(badge.depth, M.depth, accuracy: 0.001)
        XCTAssertGreaterThan(badge.depth, NotchLayout.pillWidth)
        XCTAssertEqual(badge.across, m.edgeGap, accuracy: 0.001)
        XCTAssertEqual(badge.tuck, 0)
    }

    /// Longer with more glyphs once the glyphs outgrow the pill.
    func testGrowsWithTheGlyphCount() throws {
        let m = model([snapshot("a")])
        m.sizeScale = 1
        let one = try XCTUnwrap(m.foldedBadgeFrame(count: 1)).length
        let four = try XCTUnwrap(m.foldedBadgeFrame(count: 4)).length
        typealias M = NotchViewModel.FoldedBadgeMetrics
        let content = 4 * M.glyph + 3 * M.spacing + 2 * M.padding
        XCTAssertEqual(four, max(one, content), accuracy: 0.001)
    }

    /// Folded into the display's hole there is no pill: the badge starts just
    /// inside the hole's wall, as deep as the hole.
    func testBesideTheHoleWhenFoldedIntoIt() throws {
        let m = NotchViewModel()
        m.edge = .top
        m.snapshots = (0..<3).map { snapshot("p\($0)") }
        m.adopt(screen: Notched())
        m.isExpanded = false
        try XCTSkipUnless(m.mergesWithCutout, "this screen should fold into the hole")
        let cutout = try XCTUnwrap(m.cutout)

        let badge = try XCTUnwrap(m.foldedBadgeFrame(count: 2))
        let middle = (m.cutoutSpan(cellCount: 3) + 2 * m.slack) / 2
        typealias M = NotchViewModel.FoldedBadgeMetrics

        XCTAssertEqual(badge.depth, cutout.depth, accuracy: 0.001)
        XCTAssertEqual(badge.tuck, M.tuck)
        // Glyphs in plain points: the joined notch's own scale is far smaller.
        XCTAssertEqual(badge.contentScale, 1)
        XCTAssertEqual(badge.length, 2 * M.glyph + M.spacing + 2 * M.padding + M.tuck, accuracy: 0.001)
        if m.carriedOnTheLeft {
            XCTAssertEqual(badge.lead + badge.length, middle - cutout.width / 2 + M.tuck, accuracy: 0.001)
            XCTAssertFalse(badge.tuckAtLead)
        } else {
            XCTAssertEqual(badge.lead, middle + cutout.width / 2 - M.tuck, accuracy: 0.001)
            XCTAssertTrue(badge.tuckAtLead)
        }
    }

    // MARK: - Shape

    func testOnlyTheCornersAwayFromTheBezelRound() {
        let top = FoldedActivityBadge.radii(edge: .top, radius: 8, all: false)
        XCTAssertEqual([top.topLeading, top.topTrailing, top.bottomLeading, top.bottomTrailing], [0, 0, 8, 8])
        let right = FoldedActivityBadge.radii(edge: .right, radius: 8, all: false)
        XCTAssertEqual([right.topLeading, right.bottomLeading, right.topTrailing, right.bottomTrailing], [8, 8, 0, 0])
        let floating = FoldedActivityBadge.radii(edge: .bottom, radius: 8, all: true)
        XCTAssertEqual([floating.topLeading, floating.topTrailing, floating.bottomLeading, floating.bottomTrailing], [8, 8, 8, 8])
    }

    // MARK: - Drawn

    /// The arithmetic can be right and still paint nothing: render the folded
    /// notch and look past the pill's own depth, where only the badge reaches.
    func testTheBadgeIsPaintedBeyondThePill() throws {
        func rendered(active: Bool) throws -> (NSBitmapImageRep, NotchViewModel) {
            let m = model([snapshot("a"), snapshot("b", glyph: .cursor)])
            m.surfaceStyle = .solid
            m.sizeScale = 1
            if active { m.sessions = ["a": [session("1", .busy)], "b": [session("2", .waiting)]] }
            let size = m.panelSize
            let renderer = ImageRenderer(content: NotchRootView(model: m)
                .frame(width: size.width, height: size.height)
                .environment(\.codenotchHeadlessGlass, true)
                .environment(\.colorScheme, .dark))
            renderer.scale = 1
            let image = try XCTUnwrap(renderer.cgImage)
            return (NSBitmapImageRep(cgImage: image), m)
        }

        let (idle, m) = try rendered(active: false)
        let (busy, _) = try rendered(active: true)
        let place = NotchPlacement(edge: m.edge, panelSize: m.panelSize)
        let pill = m.cellWing
        // Halfway between the pill's own depth and the badge's.
        let across = (NotchLayout.pillWidth + NotchViewModel.FoldedBadgeMetrics.depth) / 2
        let point = place.point(along: pill.lead + pill.length / 2, across: across)
        func alpha(_ rep: NSBitmapImageRep) -> CGFloat {
            rep.colorAt(x: Int(point.x), y: Int(point.y))?.alphaComponent ?? 0
        }

        XCTAssertLessThan(alpha(idle), 0.1, "nothing beyond the pill while no agent works")
        XCTAssertGreaterThan(alpha(busy), 0.9, "the badge paints beyond the pill")
    }
}
