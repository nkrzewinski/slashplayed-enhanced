# Slashplayed Enhanced

**World of Warcraft on iPad, with touch controls shaped by real play.**

<p align="center">
  <img src="docs/media/ipad-gameplay.gif" width="720" alt="Real iPad gameplay showing the touch joystick, circular action buttons, targeting, and combat with two character layouts">
  <br>
  <sub>Real iPad gameplay: two short combat excerpts with the on-screen touch controls. Guild chat is blurred.</sub>
</p>

Slashplayed Enhanced is a hands-on, polish-focused fork of
[Slashplayed by Paul Straw / Straw Dynamics](https://github.com/paulstraw/slashplayed).
It builds on that project's native Apple Silicon compatibility layer, with a focus on how the
whole experience feels during an actual play session: reaching abilities, moving and targeting,
managing bags, and adjusting your layout without breaking your flow.

The direction is deliberate UI and UX, refined on a real iPad: comfortable touch targets, clear
feedback, readable settings, and controls that stay where you put them. Each change should make
playing feel more natural and the interface more finished.

## What Enhanced adds

| Area | In this fork |
|---|---|
| **Touch action bars for Forever** | Circular spell buttons with independent assignments, movable and resizable controls, two spell sets, and separate Ctrl, Alt, and Shift layers. |
| **A practical utility bar** | Consumables, buffs, and mounts in a movable group, with configurable count, rows, size, spacing, and separate appearance settings. |
| **Layout editing** | A compact native inspector, selection feedback, sliders, a safe preview, session Undo, and options to hide unused slots or whole bars. |
| **Finishing details** | Adjustable outline colour, opacity, and glow; pressed-state feedback; and smooth set-switch arrows in a lightly tinted circle with a readable set number. |
| **Everyday interactions** | Independent Interact, Target, and Map buttons. Interact steps through quests one press at a time and waits for manual reward selection. |
| **Movement and input** | An analog touch joystick, a right-click modifier for finger or Apple Pencil input, and optional Ctrl, Alt, Shift, and Space controls. |
| **Controls that stay put** | Saved positions and sizes, hold-to-move feedback for the joystick and Space, and touch margins that help prevent accidental game taps. |
| **Clearer settings and display choices** | A category sidebar, persistent control instructions, and in-game resolution choices that adapt to the display and orientation. |
| **Bag management** | Bagnon and its required modules download from the publisher on first launch, then use a verified offline cache. |

The native input and settings improvements target iPad and iPhone. **SPTouchBars is for Forever**;
the other game clients retain their existing action bars. The foundation still supports Apple
Vision Pro. See the [player guide](docs/guide.md) and [touch-bar guide](addon/SPTouchBars/README.md)
for controls and configuration.

<details>
<summary><strong>See the touch-bar editor in action</strong></summary>

<p align="center">
  <img src="docs/media/touch-layout-editor.gif" width="800" alt="The native touch-bar inspector switching between utility and control settings, with selected controls highlighted in the game">
</p>

A short iPad recording of the native inspector and its selection feedback. The view is cropped to
keep the editor and action buttons visible; guild chat is blurred.

</details>

<details>
<summary><strong>Accept and turn in quests with Interact</strong></summary>

<p align="center">
  <img src="docs/media/npc-quest-interaction.gif" width="800" alt="Real iPad gameplay turning in a quest and accepting the next one with the Interact button">
</p>

Interact advances the NPC conversation one press at a time, including quest acceptance and
turn-in. Quests with a choice of rewards wait for you to select one manually before confirming.
Gameplay chat is blurred.

</details>

<details>
<summary><strong>Explore the enhanced settings interface</strong></summary>

<p align="center">
  <img src="docs/media/enhanced-settings.gif" width="760" alt="The enhanced iPad settings sidebar and keyboard-button controls, including individual toggles and button sizing">
</p>

The native settings sidebar keeps categories within reach. Keyboard controls have individual
toggles and a shared size slider, with instructions visible alongside the controls.

</details>

## Project status

This is active development, shaped by hands-on iPad play and automated addon, input, display, and
installation checks. A polished everyday experience is the goal; device coverage and broader
in-game testing are still growing.

**Enhanced is currently available as source.** There is no Enhanced binary release or separate
update channel yet. The original project's releases do not include this fork's changes. Existing
application names and identifiers remain Slashplayed, so this repository name does not create a
second game installation or discard saved layouts.

The fork's default branch is **`enhanced`**. Its **`main`** branch preserves upstream's fork-time
state; upstream changes can be reviewed and integrated separately. The original project's work,
history, and MIT attribution are retained.

> **Unofficial and at your own risk.** Slashplayed isn't affiliated with or endorsed by Blizzard
> Entertainment. It includes no Blizzard files: the game downloads from Blizzard, and you need your
> own Battle.net account and subscription. Blizzard doesn't support playing this way, and your
> account could be actioned. It's early, and a game patch can break it until Slashplayed catches up.

## Games and devices

Every World of Warcraft game Battle.net offers for the Mac: **Classic Era** (Hardcore and Season of
Discovery included: switch the game mode in game), **TBC Anniversary**, **Mists of Pandaria
Classic**, and **Retail**. They run on an **iPad** with M1 or later (or the iPad (A16) or the A17
Pro iPad mini), an **iPhone 13 Pro**, **iPhone 14**, or later, and **Apple Vision Pro**. The 6 GB
ones (the iPhone 13 Pro, 13 Pro Max, 14, 14 Plus, 14 Pro, 14 Pro Max, 15, and 15 Plus, and the iPad
(A16)) run the Classic games but not Retail, which needs more memory than they give one app.
In-game voice chat isn't supported on the device yet
([#12](https://github.com/paulstraw/slashplayed/issues/12)).

## Requirements

- An **Apple Silicon Mac** with macOS 15 or later and Xcode, or, for an iPad or iPhone, a **Windows or
  Linux** computer (see [On Windows or Linux](#on-windows-or-linux)). Vision Pro needs a Mac.
- An **Apple ID**, signed in to Xcode on a Mac. A free one works, and the app is signed again every 7
  days; a paid Apple Developer Program membership signs it for a year.
- Your device on **iPadOS 26, iOS 26, or visionOS 27**. Setup walks you through pairing it with the
  computer and turning on Developer Mode.
- A **Battle.net account** with an active World of Warcraft subscription. The game doesn't need to be
  installed on the Mac.
- On a Vision Pro, a **hardware keyboard** for typing in the game, which has no on-screen keyboard
  there (an iPad or iPhone has one). On an iPhone, a mouse needs AssistiveTouch on, with its Perform Touch
  Gestures off.
- **[LocalDevVPN](https://apps.apple.com/app/id6755608044)**, free on the App Store, turned on when
  the game starts.
- **Free space** on the device:

  | Game | Space |
  |---|---|
  | Classic Era | ~25 GB |
  | Classic Era + TBC Anniversary | ~37 GB |
  | Mists of Pandaria Classic | ~150 GB |
  | Retail | ~150 GB |

  A game grows toward these sizes as you play. Retail on an iPad or iPhone needs a 512 GB device
  with 8 GB of memory or more.

## Get started

1. Clone this fork and its `enhanced` branch:

   ```sh
   git clone --branch enhanced https://github.com/rollarz/slashplayed-enhanced.git
   cd slashplayed-enhanced
   ```

2. Follow [Building from source](CONTRIBUTING.md#setup) for the Xcode, Rust, and dependency setup.
   Build with `apps/companion/build.sh`, then open the companion in `build/companion/`.
3. Use the companion's setup assistant to pair your device and install the app. SPTouchBars is bundled
   for Forever. In game, open **Settings > AddOns > SPTouchBars** or type `/sptouch` to arrange the
   touch bars. Other addons, Bagnon included, install from each game's **Addons** page in Slashplayed's
   Settings.
4. Sign in using the normal Slashplayed flow, then play from the device. Type game text on a hardware
   keyboard or the on-screen keyboard (on the login and character screens, tap the box, then the
   keyboard button in the top right corner; in game, it comes up when you tap a text box). [The guide](docs/guide.md) covers setup and day-to-day use.

Until an Enhanced update channel exists, rebuild from this fork to receive its changes. The inherited
companion updater points to upstream Slashplayed; installing an upstream companion update replaces
Enhanced's companion build. When Blizzard patches a game, the device updates it itself, or the
companion's next Play copies the new version over.

### Playing

Leaving the game for more than about 30 seconds (closing its window, taking off the headset, or
switching apps) can disconnect it. Use **Exit** or **Log Out** first to keep that session's settings.

The [guide](docs/guide.md) covers the rest: playing from the Mac, copying game files over, addons,
and free and paid Apple IDs. Something wrong? See [troubleshooting](docs/troubleshooting.md), then
[report an issue](https://github.com/rollarz/slashplayed-enhanced/issues/new/choose) with the zip from the
companion's **Help > Export Diagnostics…**.

## How it works

The companion builds Slashplayed, signs it with your Apple ID, and installs it. The game itself is never
changed or signed: the companion downloads the Mac client from Blizzard and copies it to the device as it
is, or the device downloads it itself, and Slashplayed loads it with a loader of its own. On the device,
the shims stand in for AppKit, CoreAudio, and the other macOS frameworks, and a small helper prepares the
client's executable memory under TXM at each launch (that's what LocalDevVPN is for).
[How Slashplayed works](docs/architecture.md) is the overview, [the internals](docs/internals/README.md)
have each part in detail, and [research.md](docs/research.md) the experiments behind it.

## Contributing

Bug reports, patch reports, and pull requests are welcome: [CONTRIBUTING.md](CONTRIBUTING.md) covers
them and building from source. Report security issues privately, as [SECURITY.md](SECURITY.md)
explains.

## Credits and license

The native compatibility layer, companion, launcher, and original project are the work of
[Paul Straw / Straw Dynamics and upstream contributors](https://github.com/paulstraw/slashplayed).
Enhanced builds on that foundation with a focus on touch interaction and practical UI refinements.
Bagnon remains a separate third-party addon, downloaded from its publisher rather than redistributed
in this repository.

[MIT](LICENSE). Copyright (c) 2026 Straw Dynamics. The third-party licenses ship in the companion
(About Slashplayed Companion > Acknowledgements) and in the device app.

World of Warcraft and Battle.net are trademarks of Blizzard Entertainment, Inc. Apple Vision Pro,
iPad, iPhone, visionOS, iPadOS, iOS, macOS, and Xcode are trademarks of Apple Inc.
