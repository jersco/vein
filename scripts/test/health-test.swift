// What `health.sync` takes out of Health and writes to it: pkg/plugins/health/HealthPlan.swift. The same cases as
// health-test.kt.
import Foundation

@main struct Test {
    typealias Held = HealthHeld<String>
    typealias Wanted = HealthWanted<String>

    static func main() {
        let may: Set = ["protein", "calories", "weight"]
        func check(_ name: String, _ held: [Held], _ wanted: [Wanted], _ may: Set<String>, remove: [Int], write: [Int]) {
            let plan = healthPlan(held: held, wanted: wanted, may: may)
            precondition(plan.remove == remove && plan.write == write, "\(name): removes \(plan.remove) and writes \(plan.write), not \(remove) and \(write)")
        }
        let lunch = Held(id: "lunch", mark: 1, kinds: ["protein", "calories"])
        let wanted = Wanted(id: "lunch", mark: 1, kinds: ["protein", "calories"])
        check("new", [], [wanted], may, remove: [], write: [0])
        check("right is left alone", [lunch], [wanted], may, remove: [], write: [])
        check("an edited meal", [lunch], [Wanted(id: "lunch", mark: 2, kinds: ["protein", "calories"])], may, remove: [0], write: [0])
        check("gone from the app", [lunch], [], may, remove: [0], write: [])
        check("a duplicate", [lunch, lunch], [wanted], may, remove: [1], write: [])
        check("one that lost a part", [Held(id: "lunch", mark: 1, kinds: ["protein"])], [wanted], may, remove: [0], write: [0])
        check("what `save` wrote", [Held(id: "", mark: 0, kinds: ["weight"])], [], may, remove: [0], write: [])
        check("another app's, at the same time with the same mark", [Held(id: "lunch", mark: 1, kinds: ["protein", "calories"], mine: false)], [wanted], may, remove: [], write: [0])
        check("another app's alone", [Held(id: "", mark: 0, kinds: ["protein"], mine: false)], [], may, remove: [], write: [])

        // Protein refused after it was written: it stays where it is, and nothing is written again for it.
        let less: Set = ["calories", "weight"]
        check("a refused kind", [Held(id: "lunch", mark: 1, kinds: ["calories"])], [wanted], less, remove: [], write: [])
        check("a refused kind, edited", [Held(id: "lunch", mark: 1, kinds: ["calories"])], [Wanted(id: "lunch", mark: 2, kinds: ["protein", "calories"])], less, remove: [0], write: [0])
        // Allowed again: the entry lacks it, so it is written again.
        check("allowed again", [Held(id: "lunch", mark: 1, kinds: ["calories"])], [wanted], may, remove: [0], write: [0])
        check("all refused", [Held(id: "lunch", mark: 1, kinds: [])], [wanted], [], remove: [], write: [])

        // Five thousand, of which every hundredth was edited and every thousandth removed.
        let many = (0..<5000).map { Held(id: "\($0)", mark: 1, kinds: ["weight"]) }
        let now = (0..<5000).filter { $0 % 1000 != 999 }.map { Wanted(id: "\($0)", mark: $0 % 100 == 0 ? 2 : 1, kinds: ["weight"]) }
        let started = Date()
        let plan = healthPlan(held: many, wanted: now, may: may)
        precondition(plan.remove.count == 55 && plan.write.count == 50, "5,000: \(plan.remove.count) removed, \(plan.write.count) written")
        print("✓ health rules, iPhone (5,000 entries in \(Int(Date().timeIntervalSince(started) * 1000)) ms)")
    }
}
