import UIKit

private let evergreen = UIColor(red: 0.09, green: 0.34, blue: 0.25, alpha: 1)
private let paper = UIColor(red: 0.985, green: 0.983, blue: 0.957, alpha: 1)

final class MeadowViewController: UIViewController {
    private let stage = AnimalStage()
    private let slider = UISlider()
    private let stepper = UIStepper()
    private let sceneSwitch = UISwitch()
    private let tempoSwitch = UISwitch()
    private let sceneValue = UILabel()
    private let modeValue = UILabel()
    private let playButton = UIButton(type: .system)
    private var offsets = [Double](repeating: 0, count: 5)
    private var playing = false

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.overrideUserInterfaceStyle = .light
        view.tintColor = evergreen
        view.backgroundColor = paper
        stage.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stage)
        buildPanel()
        loadScene()
        updateTempoMode()
    }

    private func buildPanel() {
        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = paper
        panel.layer.cornerRadius = 22
        panel.layer.cornerCurve = .continuous
        panel.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        view.addSubview(panel)

        let speedTitle = rowTitle("速度")
        speedTitle.setContentHuggingPriority(.required, for: .horizontal)
        slider.minimumValue = 0.25
        slider.maximumValue = 1.75
        slider.value = 1
        slider.isContinuous = false
        slider.accessibilityIdentifier = "speedSlider"
        slider.accessibilityLabel = "动画速度"
        slider.addTarget(self, action: #selector(sliderChanged), for: .valueChanged)
        stepper.minimumValue = 0.25
        stepper.maximumValue = 1.75
        stepper.stepValue = 0.25
        stepper.value = 1
        stepper.accessibilityIdentifier = "speedStepper"
        stepper.accessibilityLabel = "微调速度"
        stepper.addTarget(self, action: #selector(stepperChanged), for: .valueChanged)
        let speedRow = UIStackView(arrangedSubviews: [speedTitle, slider, stepper])
        speedRow.alignment = .center
        speedRow.spacing = 14
        speedRow.heightAnchor.constraint(greaterThanOrEqualToConstant: 43).isActive = true

        sceneSwitch.accessibilityIdentifier = "sceneSwitch"
        sceneSwitch.accessibilityLabel = "小鸟森林场景"
        sceneSwitch.addTarget(self, action: #selector(sceneChanged), for: .valueChanged)
        tempoSwitch.accessibilityIdentifier = "randomSpeedSwitch"
        tempoSwitch.accessibilityLabel = "随机速度"
        tempoSwitch.addTarget(self, action: #selector(updateTempoMode), for: .valueChanged)
        sceneValue.accessibilityIdentifier = "sceneValue"
        modeValue.accessibilityIdentifier = "modeValue"
        let sceneRow = switchRow("场景", value: sceneValue, control: sceneSwitch)
        let tempoRow = switchRow("播放节奏", value: modeValue, control: tempoSwitch)
        playButton.accessibilityIdentifier = "playbackButton"
        playButton.addTarget(self, action: #selector(togglePlayback), for: .touchUpInside)
        playButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 47).isActive = true

        let stack = UIStackView(arrangedSubviews: [
            speedRow, divider(), sceneRow, divider(), tempoRow, playButton
        ])
        stack.axis = .vertical
        stack.spacing = 4
        stack.setCustomSpacing(10, after: tempoRow)
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(stack)
        let width = stack.widthAnchor.constraint(equalTo: panel.safeAreaLayoutGuide.widthAnchor,
                                                 constant: -40)
        width.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stage.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stage.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stage.topAnchor.constraint(equalTo: view.topAnchor),
            stage.bottomAnchor.constraint(equalTo: panel.topAnchor, constant: 23),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            stack.centerXAnchor.constraint(equalTo: panel.safeAreaLayoutGuide.centerXAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 520),
            width
        ])
    }

    private func rowTitle(_ text: String) -> UILabel {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = .label
        label.text = text
        return label
    }

    private func switchRow(_ title: String, value: UILabel, control: UISwitch) -> UIStackView {
        value.textColor = evergreen
        value.font = .systemFont(ofSize: 15, weight: .medium)
        value.textAlignment = .right
        control.onTintColor = evergreen
        let row = UIStackView(arrangedSubviews: [rowTitle(title), value, control])
        row.alignment = .center
        row.spacing = 12
        row.heightAnchor.constraint(greaterThanOrEqualToConstant: 42).isActive = true
        return row
    }

    private func divider() -> UIView {
        let line = UIView()
        line.backgroundColor = evergreen.withAlphaComponent(0.15)
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }

    private func loadScene() {
        let birds = sceneSwitch.isOn
        let prefix = birds ? "bird" : "rabbit"
        let count = birds ? 8 : 20
        let frames = (1...count).map { index -> UIImage in
            let key = prefix + String(format: "%02d", index)
            guard let image = UIImage(named: key) else {
                preconditionFailure("Missing frame \(key)")
            }
            return image
        }
        stage.showsBirds = birds
        stage.photo.image = UIImage(named: birds ? "forest" : "grass")
        sceneValue.text = birds ? "小鸟森林" : "兔子草坪"
        for (index, animal) in stage.animals.enumerated() {
            animal.stopAnimating()
            animal.image = frames[0]
            animal.animationImages = frames
            animal.accessibilityLabel = "\(birds ? "小鸟" : "兔子") \(index + 1)"
        }
        stage.setNeedsLayout()
    }

    @objc private func sceneChanged() {
        loadScene()
        applyTiming()
    }

    @objc private func updateTempoMode() {
        if tempoSwitch.isOn {
            // A different delay for each companion makes four distinct rhythms visible.
            offsets = [0] + (2...9).shuffled().prefix(4).map { Double($0) / 10 }
            modeValue.text = "随机速度"
        } else {
            offsets = Array(repeating: 0, count: stage.animals.count)
            modeValue.text = "一致速度"
        }
        applyTiming()
    }

    @objc private func sliderChanged() {
        stepper.value = Double(slider.value)
        playing = true
        applyTiming()
    }

    @objc private func stepperChanged() {
        slider.value = Float(stepper.value)
        playing = true
        applyTiming()
    }

    private func applyTiming() {
        let base = 2 - Double(slider.value)
        stage.rate.text = String(format: "%.2f 次/秒", locale: AnimalStage.numberLocale, 1 / base)
        for (index, animal) in stage.animals.enumerated() {
            animal.stopAnimating()
            animal.layer.speed = 1
            animal.layer.timeOffset = 0
            animal.layer.beginTime = 0
            animal.animationDuration = base + offsets[index]
            if playing { animal.startAnimating() }
        }
        showPlaybackState()
    }

    @objc private func togglePlayback() {
        playing.toggle()
        let now = CACurrentMediaTime()
        for animal in stage.animals {
            let layer = animal.layer
            if !playing {
                // Holding the layer's local time keeps the current picture visible during a pause.
                let localTime = layer.convertTime(now, from: nil)
                layer.speed = 0
                layer.timeOffset = localTime
            } else if layer.speed == 0 {
                let pausedTime = layer.timeOffset
                layer.speed = 1
                layer.timeOffset = 0
                layer.beginTime = 0
                layer.beginTime = layer.convertTime(now, from: nil) - pausedTime
            } else {
                animal.startAnimating()
            }
        }
        showPlaybackState()
    }

    private func showPlaybackState() {
        let title = playing ? "暂停" : "播放"
        var style = UIButton.Configuration.filled()
        style.baseBackgroundColor = evergreen
        style.baseForegroundColor = .white
        style.cornerStyle = .capsule
        style.image = UIImage(systemName: playing ? "pause.fill" : "play.fill")
        style.imagePadding = 8
        style.title = title
        playButton.configuration = style
        playButton.accessibilityLabel = title
        for animal in stage.animals {
            let active = animal.isAnimating && animal.layer.speed != 0
            let seconds = String(format: "%.3f", locale: AnimalStage.numberLocale,
                                 animal.animationDuration)
            animal.accessibilityValue = "\(active ? "playing" : "stopped"):\(seconds)"
        }
    }
}

private final class AnimalStage: UIView {
    static let numberLocale = Locale(identifier: "en_US_POSIX")
    let photo = UIImageView()
    let rate = UILabel()
    let animals = (0..<5).map { _ in UIImageView() }
    var showsBirds = false
    private let shade = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        backgroundColor = .black
        photo.contentMode = .scaleAspectFill
        photo.clipsToBounds = true
        photo.alpha = 0.88
        addSubview(photo)
        shade.colors = [UIColor.black.withAlphaComponent(0.64).cgColor, UIColor.clear.cgColor]
        layer.addSublayer(shade)
        for index in animals.indices.reversed() {
            let animal = animals[index]
            animal.contentMode = .scaleAspectFit
            animal.isAccessibilityElement = true
            animal.accessibilityIdentifier = "animal\(index + 1)"
            addSubview(animal)
        }

        let title = UILabel()
        title.font = .systemFont(ofSize: 14, weight: .medium)
        title.textColor = .white
        title.text = "最快节奏"
        rate.font = .monospacedDigitSystemFont(ofSize: 18, weight: .semibold)
        rate.textColor = .white
        rate.accessibilityIdentifier = "speedValue"
        let readout = UIStackView(arrangedSubviews: [title, rate])
        readout.alignment = .firstBaseline
        readout.spacing = 9
        readout.translatesAutoresizingMaskIntoConstraints = false
        addSubview(readout)
        NSLayoutConstraint.activate([
            readout.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 20),
            readout.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 9)
        ])
    }

    required init?(coder: NSCoder) { fatalError("Storyboard initialization is unsupported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        photo.frame = bounds
        let top = safeAreaInsets.top + 48
        shade.frame = CGRect(x: 0, y: 0, width: bounds.width, height: top + 58)
        let area = CGRect(x: 0, y: top, width: bounds.width,
                          height: max(0, bounds.height - top - 33))
        // Rabbits are bottom-aligned in their transparent hopping frames. Birds flap
        // around their frame centers, so their V formation uses center positions.
        let x: [CGFloat] = showsBirds ? [0.82, 0.48, 0.48, 0.175, 0.175]
                                      : [0.33, 0.71, 0.16, 0.50, 0.84]
        let y: [CGFloat] = showsBirds ? [0.50, 0.34, 0.66, 0.17, 0.83]
                                      : [0.96, 0.92, 0.47, 0.40, 0.49]
        let sizes: [CGFloat] = showsBirds ? [0.34, 0.31, 0.31, 0.28, 0.28]
                                          : [0.51, 0.48, 0.33, 0.35, 0.32]
        let scale = min(area.width, area.height * (showsBirds ? 1.32 : 0.96))
        for (index, animal) in animals.enumerated() {
            let size = scale * sizes[index]
            let center = area.minX + area.width * x[index]
            let anchor = area.minY + area.height * y[index]
            animal.frame = CGRect(x: center - size / 2,
                                  y: anchor - (showsBirds ? size / 2 : size),
                                  width: size, height: size)
        }
    }
}
