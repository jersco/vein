// Android phones only: other browsers have no way to make a device tap, and ignore it.
const buzz = (p) => { navigator.vibrate?.(p) }
const taps = { light: 8, medium: 14, heavy: 22, soft: 6, rigid: 12 }
const outcomes = { success: [10, 60, 16], warning: [16, 90, 10], error: [12, 50, 12, 50, 20] }

export default {
    // A desktop browser takes the call and shakes nothing.
    here: () => ({ here: navigator.vibrate && matchMedia('(pointer: coarse)').matches ? 'yes' : 'noneHere' }),
    tap({ weight }) { buzz(taps[weight]) },
    tick() { buzz(4) },
    outcome({ how }) { buzz(outcomes[how]) },
}
