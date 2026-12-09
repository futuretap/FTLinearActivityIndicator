import XCTest
@testable import FTLinearActivityIndicator

final class CircularIndicatorTests: XCTestCase {
    func testSwitchingBetweenCircularAndLinearAnimations() {
        let indicator = FTLinearActivityIndicator(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
        indicator.circular = true
        indicator.startAnimating()
        XCTAssertNotNil(indicator.circularGradientLayer.animation(forKey: "sweep"))
        XCTAssertEqual(indicator.reverseCircularGradientLayer.animation(forKey: "sweep")?.timeOffset, indicator.duration * 1.25 * 5 / 12)
        XCTAssertTrue(indicator.leftGradientLayer.isHidden)
        indicator.circularRotation = .pi / 2
        let sweep = indicator.circularGradientLayer.animation(forKey: "sweep") as? CABasicAnimation
        XCTAssertEqual(sweep?.duration, indicator.duration * 1.25 * 5 / 6)
        XCTAssertEqual(sweep?.fromValue as? Double ?? 0, Double.pi / 3, accuracy: 0.001)

        indicator.frame = CGRect(x: 0, y: 0, width: 40, height: 4.5)
        indicator.circular = false
        XCTAssertNil(indicator.circularGradientLayer.animation(forKey: "sweep"))
        XCTAssertNil(indicator.reverseCircularGradientLayer.animation(forKey: "sweep"))
        XCTAssertNotNil(indicator.leftGradientLayer.animation(forKey: "leftAnimation"))
        XCTAssertFalse(indicator.leftGradientLayer.isHidden)

        indicator.stopAnimating()
        XCTAssertNil(indicator.leftGradientLayer.animation(forKey: "leftAnimation"))
    }
}
