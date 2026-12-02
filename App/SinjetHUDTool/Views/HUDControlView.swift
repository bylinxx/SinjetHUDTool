import SwiftUI
import UIKit

struct HUDControlView: View {
    @EnvironmentObject private var store: HUDStore

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: HUDDesign.sectionSpacing) {
                    axelaOSDSection
                    hudThemeSection
                    hudTimeSection
                }
                .padding(.horizontal, HUDDesign.pageHorizontalPadding)
                .padding(.vertical, 14)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("HUD 操控")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HUDToolbarConnectionPill(state: store.connectionState)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - HUD OSD 按键遥控

    private var axelaOSDSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HUDSectionHeader(title: "OSD 菜单遥控")

            HUDCard {
                HStack(spacing: 12) {
                    HoldableHUDButton(
                        title: "上",
                        systemImage: "chevron.up",
                        prominent: false,
                        disabled: !store.connectionState.isConnected,
                        onPressChanged: { pressed in
                            store.setAxelaButtonPressed(.up, pressed: pressed)
                        }
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 68)

                    HoldableHUDButton(
                        title: "确认 OK",
                        systemImage: "checkmark.circle.fill",
                        prominent: true,
                        disabled: !store.connectionState.isConnected,
                        onPressChanged: { pressed in
                            store.setAxelaButtonPressed(.ok, pressed: pressed)
                        }
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 68)

                    HoldableHUDButton(
                        title: "下",
                        systemImage: "chevron.down",
                        prominent: false,
                        disabled: !store.connectionState.isConnected,
                        onPressChanged: { pressed in
                            store.setAxelaButtonPressed(.down, pressed: pressed)
                        }
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 68)
                }
            }
        }
    }

    // MARK: - HUD 主题切换（上一套 / 下一套）

    private var hudThemeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HUDSectionHeader(title: "HUD 主题切换")

            HUDCard(spacing: 10) {
                HStack(spacing: 12) {
                    panelActionCard(
                        title: "上一套主题",
                        systemImage: "chevron.left.circle.fill",
                        prominent: false
                    ) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        store.stepTheme(next: false)
                    }

                    panelActionCard(
                        title: "下一套主题",
                        systemImage: "chevron.right.circle.fill",
                        prominent: true
                    ) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        store.stepTheme(next: true)
                    }
                }
            }
        }
    }

    private func panelActionCard(
        title: String,
        systemImage: String,
        prominent: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let isDisabled = !store.connectionState.isConnected
        let foregroundColor: Color = isDisabled ? .secondary : (prominent ? .accentColor : .primary)
        let fillColor: Color = isDisabled
            ? Color(.tertiarySystemFill)
            : (prominent ? Color.accentColor.opacity(0.16) : Color(.tertiarySystemGroupedBackground))
        let borderColor: Color = isDisabled
            ? .clear
            : (prominent ? Color.accentColor.opacity(0.35) : Color.primary.opacity(0.08))

        return Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(foregroundColor)
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundColor(foregroundColor)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 68)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(fillColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .opacity(isDisabled ? 0.55 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }

    // MARK: - HUD 时钟同步

    private var hudTimeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HUDSectionHeader(title: "HUD 时钟校准")

            HUDCard(padding: 14) {
                HStack(spacing: 12) {
                    HUDIconBadge(systemImage: "clock.arrow.2.circlepath", color: .blue, size: 36)

                    Text("同步手机时间")
                        .font(.subheadline.weight(.semibold))

                    Spacer()

                    Button("立即同步") {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        store.syncTimeNow()
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(!store.connectionState.isConnected)
                }
            }
        }
    }
}

/// 基于原生 UIControl 直接跟踪 touchDown / touchUpInside / touchUpOutside / touchCancel，
/// 严格对齐原厂 AxelaSettingGestureViewController（按下发 1、抬起发 0，绝不补发 2 导致双重点击）
private struct HoldableHUDButton: UIViewRepresentable {
    let title: String
    let systemImage: String
    let prominent: Bool
    let disabled: Bool
    let onPressChanged: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPressChanged: onPressChanged)
    }

    func makeUIView(context: Context) -> HUDKeyControl {
        let control = HUDKeyControl(title: title, systemImage: systemImage, prominent: prominent)
        control.setContentHuggingPriority(.defaultLow, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .vertical)
        control.onPressStateChanged = { [weak coordinator = context.coordinator] pressed in
            coordinator?.handlePressChange(pressed)
        }
        control.isEnabled = !disabled
        return control
    }

    func updateUIView(_ uiView: HUDKeyControl, context: Context) {
        context.coordinator.onPressChanged = onPressChanged
        uiView.update(title: title, systemImage: systemImage, prominent: prominent, disabled: disabled)
    }

    static func dismantleUIView(_ uiView: HUDKeyControl, coordinator: Coordinator) {
        uiView.releaseIfNeeded()
    }

    final class Coordinator {
        var onPressChanged: (Bool) -> Void

        init(onPressChanged: @escaping (Bool) -> Void) {
            self.onPressChanged = onPressChanged
        }

        func handlePressChange(_ pressed: Bool) {
            onPressChanged(pressed)
        }
    }
}

private final class HUDKeyControl: UIControl {
    var onPressStateChanged: ((Bool) -> Void)?

    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private var isKeyPressed = false
    private var isProminent = false
    private let feedback = UIImpactFeedbackGenerator(style: .light)

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: 68)
    }

    init(title: String, systemImage: String, prominent: Bool) {
        self.isProminent = prominent
        super.init(frame: .zero)
        isExclusiveTouch = true
        layer.cornerRadius = 14
        layer.cornerCurve = .continuous
        layer.masksToBounds = true
        layer.borderWidth = 1

        iconView.contentMode = .scaleAspectFit
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)

        titleLabel.font = UIFont.preferredFont(forTextStyle: .caption1).withBoldWeight()
        titleLabel.textAlignment = .center

        let stack = UIStackView(arrangedSubviews: [iconView, titleLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 5
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 6),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -6),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 64)
        ])

        addTarget(self, action: #selector(handleTouchDown), for: .touchDown)
        addTarget(self, action: #selector(handleTouchEnd), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        update(title: title, systemImage: systemImage, prominent: prominent, disabled: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(title: String, systemImage: String, prominent: Bool, disabled: Bool) {
        self.isProminent = prominent
        titleLabel.text = title
        iconView.image = UIImage(systemName: systemImage)
        isEnabled = !disabled
        if disabled {
            releaseIfNeeded()
        }
        refreshAppearance()
    }

    func releaseIfNeeded() {
        guard isKeyPressed else { return }
        isKeyPressed = false
        animateScale(pressed: false)
        refreshAppearance()
        onPressStateChanged?(false)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            releaseIfNeeded()
        }
    }

    override func tintColorDidChange() {
        super.tintColorDidChange()
        refreshAppearance()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        refreshAppearance()
    }

    @objc private func handleTouchDown() {
        guard isEnabled, !isKeyPressed else { return }
        isKeyPressed = true
        feedback.impactOccurred()
        animateScale(pressed: true)
        refreshAppearance()
        onPressStateChanged?(true)
    }

    @objc private func handleTouchEnd() {
        releaseIfNeeded()
    }

    private func animateScale(pressed: Bool) {
        UIView.animate(withDuration: 0.12, delay: 0, options: [.allowUserInteraction, .curveEaseOut]) {
            self.transform = pressed ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
        }
    }

    private func refreshAppearance() {
        let accent = tintColor ?? .systemBlue
        if !isEnabled {
            backgroundColor = UIColor.tertiarySystemFill
            layer.borderColor = UIColor.clear.cgColor
            iconView.tintColor = .secondaryLabel
            titleLabel.textColor = .secondaryLabel
            alpha = 0.55
        } else if isKeyPressed {
            backgroundColor = accent
            layer.borderColor = accent.cgColor
            iconView.tintColor = .white
            titleLabel.textColor = .white
            alpha = 1.0
        } else if isProminent {
            backgroundColor = accent.withAlphaComponent(0.16)
            layer.borderColor = accent.withAlphaComponent(0.35).cgColor
            iconView.tintColor = accent
            titleLabel.textColor = accent
            alpha = 1.0
        } else {
            backgroundColor = UIColor.tertiarySystemGroupedBackground
            layer.borderColor = UIColor.label.withAlphaComponent(0.08).cgColor
            iconView.tintColor = .label
            titleLabel.textColor = .label
            alpha = 1.0
        }
    }
}

private extension UIFont {
    func withBoldWeight() -> UIFont {
        guard let descriptor = fontDescriptor.withSymbolicTraits(.traitBold) else { return self }
        return UIFont(descriptor: descriptor, size: pointSize)
    }
}
