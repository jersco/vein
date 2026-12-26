# A link that opens your app

`https://example.com/recipes/5` opens your app at that recipe, on an iPhone, a Mac and Android. Someone without the app
gets your site.

## 1. Give your places addresses

With [addresses](components.md#addresses), an app needs one line for links:

```blood
vein.addresses(mut v, s.here()) { a => .Go(Place.place(a)) }
```

A link is shown, never obeyed: anybody can write one and send it, so what it leads to must not delete, pay or sign in.

## 2. Name the site in `app.json`

```json
{
  "bundle": "com.example.recipes",
  "domains": ["example.com"],
  "links": ["recipes"],
  "apple_team": "ABCDE12345",
  "android": { "sha256": ["14:6D:E9:83:…:E5"] }
}
```

| Key | What it is |
|---|---|
| `domains` | The sites whose links are the app's. |
| `links` | A scheme of your own: `recipes://recipes/5`. It needs no site, and any other app may claim the same one. |
| `apple_team` | The ten letters and digits of your Apple team, under Membership details at developer.apple.com/account. |
| `android.sha256` | The fingerprint of the key you sign with: `keytool -list -v -keystore my.keystore` prints it. With Google Play, add the one Play Console shows under App signing. |

From `domains`, Vein builds the claim into the app: associated domains (`applinks:example.com` and
`webcredentials:example.com`) on Apple's platforms, which takes the paid Apple Developer Program, and an intent filter
that Android verifies.

## 3. Put the two files on the site

The site has to say that the app is its own. `vein build web` writes what says so into the web app, from `apple_team`
and `android.sha256`:

```text
.well-known/apple-app-site-association
.well-known/assetlinks.json
```

Both also say that the site and the app share sign-ins, so that a phone offers the site's saved passwords in the app and
passkeys work: Apple's names the app under `webcredentials` as well as `applinks`, and Android's has the relation
`delegate_permission/common.get_login_creds` beside `handle_all_urls`. A file you wrote yourself needs those too.

Host the folder at `https://example.com`, or copy the two files to the site you have. Both must be answered from the
root of the site with status 200 and no redirect, and Apple's as `application/json`, which the `_headers` file tells
Cloudflare Pages and Netlify. For GitHub Pages say `"github_pages": true`. A web app in a folder says
`"web_base": "/app/"`, and then only links under `/app/` open the app.

## 4. Check that it works

The site, from any computer:

```sh
curl -i https://example.com/.well-known/apple-app-site-association
curl -i https://example.com/.well-known/assetlinks.json
```

**iPhone.** Phones get Apple's copy of the file, which can be hours behind:
`curl https://app-site-association.cdn-apple.com/a/v1/example.com`. Then install the app and tap the link in Notes or
Messages. A link typed into Safari's address bar stays in Safari.

**Android.** Install the app, then ask what Android made of the site. It should say `verified`:

```sh
adb shell pm get-app-links com.example.recipes
adb shell am start -a android.intent.action.VIEW -d "https://example.com/recipes/5"
```

**Your own scheme** needs no site: `xcrun simctl openurl booted "recipes://recipes/5"` for a simulator, or the
`adb shell am start` line for Android.

**In a test**, `p.open_link` hands the app a link as a phone does:

```blood
p.open_link(mut app, "https://example.com/recipes/5", ["example.com"], ["recipes"])
assert p.address() == "/recipes/5"
```

## Sharing a place

`address().on` is the whole link to a place, for the [share sheet](device.md) or the clipboard:

```blood
let _ = share.link(mut cmds, s.here().address().on("example.com"))
```
