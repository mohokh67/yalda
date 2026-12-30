/// The color of each kind of light. The arc of the Sun and the lists below it use the same colors.
struct LightColors {
    let golden = RGB(0xFFA51F)
    let blue: RGB
    let nautical: RGB
    let astronomical: RGB
    let fullDarkness: RGB

    static let light = LightColors(
        blue: RGB(0x2F62E8), nautical: RGB(0x5A63B4), astronomical: RGB(0x3E4680), fullDarkness: RGB(0x1F2747)
    )
    static let dark = LightColors(
        blue: RGB(0x5B8CFF), nautical: RGB(0x6F78C8), astronomical: RGB(0x5A609C), fullDarkness: RGB(0x4A5172)
    )
}
