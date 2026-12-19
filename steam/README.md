# Putting 青川剑影 on Steam

Everything Steam needs from the game lives here, next to the steps only you (the
owner of the Steamworks account) can take. The 3D game (`godot/`) is the one that goes
on Steam.

| What | Where |
| --- | --- |
| Store text, Chinese and English | `store_zh.txt`, `store_en.txt` |
| Capsule art in every size Steam asks for | `capsules/` (made by `tools/make_capsules.py`) |
| Screenshots, 1920×1080 | `screenshots/` |
| 43 achievements: names, descriptions, icons | `achievements/`, `achievements.csv`, from `godot/data/achievements.json` |
| Answers for the AI disclosure | below |
| The Steam build | `.github/workflows/steam.yml` |

## What the game already does on Steam

- **Achievements.** `godot/scripts/steam_bridge.gd` unlocks them. It reads each rule in
  `godot/data/achievements.json` off the save, so a player's earlier progress counts on
  their first Steam launch. Outside Steam (web, phones, the free downloads) it does nothing.
- **Language.** On the first run the game follows the language the player chose for it in
  Steam (Simplified or Traditional Chinese gives Chinese, anything else English). The
  in-game setting still overrides it.
- **The overlay** (Shift+Tab) works, because the game runs Steam's callbacks.
- **Controller prompts.** As soon as a gamepad is touched, the skill bar, the help line
  and the tips name its buttons (A, B, X, Y, LB, RB, the d-pad), and switch back when a key
  is pressed. A Steam Deck starts with gamepad prompts. Checked at the Deck's 1280×800.
- **The Steam build** is the normal game plus the GodotSteam extension (MIT licence; it
  carries Valve's Steamworks libraries). The workflow downloads GodotSteam while it builds,
  so Valve's files never enter this public repository.

## Your steps, in order

### 1. Before anything is sold
- **The repository stays public (decided December 2026).** Anyone can still download the
  whole game for free here, and the free web versions stay up. Steam buyers pay for the
  convenience, achievements and updates. To change this later: Settings → General → Danger
  Zone → Change visibility. A private repository gets 2,000 free Actions minutes a month,
  and each 3D build takes about 25 minutes.

### 2. Steamworks account (about a week, then a 30-day wait)
1. Sign up at <https://partner.steamgames.com> and pay the Steam Direct fee: US$100 per game,
   paid back once the game earns US$1,000.
2. Complete the identity check, the tax interview and your bank details. The tax interview
   decides how much US tax Valve withholds from US sales; as far as I know Malaysia has no
   income tax treaty with the US, so check the rate with your tax adviser.
3. Steam makes you wait 30 days from paying the fee before the first game can be released.
   Do the rest while you wait.

### 3. Create the app
1. Steamworks → Create new app. Note the **App ID**.
2. In GitHub → Settings → Secrets and variables → Actions → **Variables**, add
   `STEAM_APP_ID` with that number.
3. Steamworks → SteamPipe → Depots: make three depots and set the operating system on each.
   - App ID + 1: Windows
   - App ID + 2: Linux and SteamOS
   - App ID + 3: macOS
4. Installation → General → Launch options, one per system:
   - Windows: `QingchuanJianying.exe`
   - Linux: `QingchuanJianying.x86_64`
   - macOS: the `.app` folder the build makes (open the build artifact to see its exact name)
5. Make a branch called `beta` (SteamPipe → Builds → Manage branches). The workflow sets new
   uploads live there. You put a build on the default branch yourself, in Steamworks.

### 4. Let GitHub upload builds
Valve recommends a second Steam account that can only upload builds.

1. Make a new Steam account, add it to your Steamworks group, and give it only the "Edit app
   metadata" and "Publish app changes to Steam" permissions for this app.
2. On your own computer, install SteamCMD, run `steamcmd +login <that account>` once and
   enter the Steam Guard code from the email.
3. Copy the file `config/config.vdf` from the SteamCMD folder and turn it into base64:
   - macOS: `base64 -i config.vdf | pbcopy`
   - Linux: `base64 -w0 config.vdf`
   - Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("config.vdf"))`
4. In GitHub → Settings → Secrets and variables → Actions → **Secrets**, add:
   - `STEAM_USERNAME`: the builder account's name
   - `STEAM_CONFIG_VDF`: the base64 text
5. Actions → "Steam - build and upload the 3D game" → Run workflow. Without the secrets it
   still builds and leaves the Windows, Linux and Mac builds to download; with them it
   also uploads them and sets them live on `beta`.

### 5. Achievements
Steamworks → your app → Stats & Achievements → Achievements. For each row of
`achievements.csv`:
- **API name**: the `id` column. It must match exactly, because the game unlocks achievements by this name.
- **Display name and description**: English, then add the Simplified Chinese ones under the
  language drop-down.
- **Hidden**: the nine endings are marked hidden so they don't spoil the story.
- **Icons**: `achievements/<id>.png` for "achieved" and `<id>_locked.png` for "unachieved".

Then press **Publish** on the Publish tab. Achievements stay invisible until you publish them.

### 6. Store page
- **Text:** paste from `store_en.txt` and `store_zh.txt`, the English as the default and
  Chinese under Simplified Chinese.
- **Images:** upload `capsules/` and at least five of `screenshots/`. Each file name says
  which slot it goes in.
- **Trailer:** Steam strongly prefers one. It is the main thing still missing; see
  "Still to do".
- **Content survey:**
  - Mature content: frequent violence (sword fighting, blood that can be switched off); no
    sexual content, no gambling.
  - AI disclosure: see below.
- **"Coming Soon":** once the page passes review, publish it as Coming Soon. It must be up
  for at least two weeks before release. Longer is better, because wishlists are what Steam
  uses to show the game to people at launch.
- **Release:** "Release my game" only appears once the store page and a build have both
  been reviewed.

### 7. Price
A first indie game of this size usually sells at US$4.99–9.99. The equivalent in Malaysia
is RM 17–32, but Steam proposes regional prices for you. A free demo in a Steam Next Fest
(held every February, June and October) is the cheapest way to gather wishlists.

## AI disclosure (Content survey → AI generated content)

Steam asks how AI was used and requires an honest answer; it does not reject games for using
AI. Review this draft and change anything that doesn't match how you made the game.

> **Pre-generated content:** The game's code was written with the help of an AI coding
> assistant, directed and reviewed by the developer. The 3D characters, buildings and
> scenery are built by that code from simple shapes, together with free CC0 models and
> textures from Poly Haven and Quaternius. The music (Kevin MacLeod, CC BY 4.0) and sound
> effects (CC0 packs from OpenGameArt) were made by people. The spear animations were
> captured from reference video with our own pose-tracking tool. The story is the
> developer's own, and the English translation was produced with AI assistance.
>
> **Live-generated content:** None. Nothing is generated by AI while the game runs.

## Still to do before release

| | Who | Notes |
| --- | --- | --- |
| Trailer, 30–90 s | Claude can record gameplay clips from the game; a person should cut the final edit | The store page converts much better with one |
| Test on a real Windows PC and a Steam Deck | You | The builds have only been tested by the automated checks on Linux. On the Deck, play through Bamboo Sea with the gamepad before ticking "Full controller support" |
| Chinese screenshots | Claude | Steam can show different screenshots per language; the ones here are English |
| macOS signing | You, if you want macOS at launch | Needs an Apple Developer account (US$99 a year) to notarise; otherwise leave macOS out at launch and add it later |
| Version number | Claude | The export presets say 0.1; set 1.0 for launch |
| Playtest length and difficulty | You and testers | Buyers expect 2–4 hours or more for a paid game |
