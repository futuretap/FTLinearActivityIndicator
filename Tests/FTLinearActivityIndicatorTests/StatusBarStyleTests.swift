import XCTest
@testable import FTLinearActivityIndicator

@available(iOS 13.0, *)
final class StatusBarStyleTests: XCTestCase {

    func testNilViewControllerReturnsDefault() {
        XCTAssertEqual(UIApplication.statusBarStyle(from: nil), .default)
    }

    func testPlainViewControllerReturnsDefault() {
        XCTAssertEqual(UIApplication.statusBarStyle(from: UIViewController()), .default)
    }

    func testLightContentViewControllerReturnsLightContent() {
        XCTAssertEqual(UIApplication.statusBarStyle(from: LightContentViewController()), .lightContent)
    }

    func testDarkContentViewControllerReturnsDarkContent() {
        XCTAssertEqual(UIApplication.statusBarStyle(from: DarkContentViewController()), .darkContent)
    }

    // UITabBarController defers to selectedViewController via childForStatusBarStyle.
    func testTabBarControllerForwardsToSelectedViewController() {
        let selected = LightContentViewController()
        let tab = UITabBarController()
        tab.viewControllers = [UIViewController(), selected]
        tab.selectedIndex = 1
        XCTAssertEqual(UIApplication.statusBarStyle(from: tab), .lightContent)
    }

    // Custom container using childForStatusBarStyle — mirrors the Streets RootViewController
    // pattern where the active child VC (e.g. SVPanoramaViewController) owns the bar style.
    func testCustomContainerForwardsViaChildForStatusBarStyle() {
        let child = LightContentViewController()
        let container = ContainerViewController(statusBarChild: child)
        XCTAssertEqual(UIApplication.statusBarStyle(from: container), .lightContent)
    }

    // Chains of containers are fully traversed: outerContainer → innerContainer → leaf VC.
    func testNestedContainerForwardsToLeafViewController() {
        let leaf = LightContentViewController()
        let inner = ContainerViewController(statusBarChild: leaf)
        let outer = ContainerViewController(statusBarChild: inner)
        XCTAssertEqual(UIApplication.statusBarStyle(from: outer), .lightContent)
    }
}

// MARK: - Helpers

@available(iOS 13.0, *)
private class LightContentViewController: UIViewController {
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
}

@available(iOS 13.0, *)
private class DarkContentViewController: UIViewController {
    override var preferredStatusBarStyle: UIStatusBarStyle { .darkContent }
}

@available(iOS 13.0, *)
private class ContainerViewController: UIViewController {
    private let statusBarChild: UIViewController

    init(statusBarChild: UIViewController) {
        self.statusBarChild = statusBarChild
        super.init(nibName: nil, bundle: nil)
        addChild(statusBarChild)
        statusBarChild.didMove(toParent: self)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var childForStatusBarStyle: UIViewController? { statusBarChild }
}
