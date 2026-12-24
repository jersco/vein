#!/bin/sh
# Vein's own modules have no privileges. This takes three of them out of a copy of the framework (haptics, which is
# small; maps, which has a view; geofence, which has Android libraries and needs another module), adds them to an app
# from outside as anybody's plugin, and checks, tests and builds that app.
#
#   sh scripts/plugins-test.sh            check, test, web, and Android where its tools are
#   sh scripts/plugins-test.sh --mac      only what needs a Mac: the Mac app
#
# A failure here is a back door: something only a module inside the framework can do.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd -P)
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
fw=$work/vein
out=$work/outside
mkdir -p "$fw/.toolchain/bin" "$out"
for x in "$here"/*; do
    case $(basename "$x") in mons) ;; *) cp -R "$x" "$fw/" ;; esac
done
# The compiler and the tools are shared. The copy compiles a `vein` of its own.
for x in "$here"/.toolchain/*; do
    case $(basename "$x") in bin | cache) ;; *) ln -s "$x" "$fw/.toolchain/$(basename "$x")" ;; esac
done

moved="haptics maps geofence"
for m in $moved; do mv "$fw/pkg/modules/$m" "$out/$m"; done

cd "$work"
"$fw/vein" new shop
cd shop
for m in $moved; do "$fw/vein" add "../outside/$m"; done

cat >app.blood <<'EOF'
/// Uses all three plugins that came from outside.
namespace shop

pub enum Msg { Tap, Watch, Map(maps.Event), Fence(geofence.Event) }

pub struct App { said: str = "", system: sui.System = sui.System {} }

impl ui.App<Msg> for App {
    fn draw(s: Self, mut v: ui.View<Msg>) {
        let e = s.system.env(sui.Theme {})
        sui.navigation(mut v, e, "home", sui.Bar { title: "Shop" }, { _t => .Tap }) { mut v =>
            sui.section(mut v, e, "plugins", "", s.said) { mut v =>
                sui.button(mut v, e, "tap", "Tap", sui.ButtonSpec {}, .Tap)
                sui.button(mut v, e, "watch", "Watch", sui.ButtonSpec {}, .Watch)
                maps.map(mut v, "map", maps.Region { lat: 52.5, lon: 13.4 }, [maps.Pin { lat: 52.5, lon: 13.4, title: "Here" }], maps.Spec {}, .Fill, .Fixed(200.0), 12.0) { x => .Some(.Map(x)) }
            }
        }
    }
    fn system_event(mut s: Self, mut w: ui.Scene<Msg>, ev: ui.engine.HostEvent) { s.system.follow(mut w, ev) }
    fn on(mut s: Self, msg: Msg, mut cmds: ui.Cmds<Msg>) {
        match msg {
            .Tap => haptics.tap(mut cmds, .Light)
            .Watch => { let _ = geofence.add(mut cmds, geofence.Fence { id: "home", latitude: 52.5, longitude: 13.4 }) }
            .Map(_) => s.said = "map"
            .Fence(_) => s.said = "fence"
        }
    }
    fn reply(s: Self, id: u64, bytes: [u8]) -> Option<Msg> {
        let r = native.Reply.read(id, bytes)
        s.heard(mut r)
    }
}

pub fn App.heard(_s: App, mut r: native.Reply) -> Option<Msg> {
    if maps.said(mut r) is .Some(e) { return .Some(.Map(e.clone())) }
    if geofence.heard(mut r) is .Some(e) { return .Some(.Fence(e.clone())) }
    .None
}
EOF
cat >app_tests.blood <<'EOF'
namespace shop.app_tests

test "a screen with the plugins shows and answers" {
    let p = testing.phone<shop.Msg>()
    let app = shop.App { system: p.system }
    assert p.tap(mut app, "Tap") && p.tap(mut app, "Watch") && p.wait_for(mut app, "Watch")
}
EOF
if [ "${1:-}" = --mac ]; then
    "$fw/vein" build mac
else
    "$fw/vein" check
    "$fw/vein" test
    "$fw/vein" build web
    if [ -e "$here/.toolchain/android" ] || [ -n "${ANDROID_HOME:-}" ]; then "$fw/vein" build android
    else echo "No Android tools here: the Android build was not tried."; fi
fi
echo "Modules added from outside behave as they do inside."
